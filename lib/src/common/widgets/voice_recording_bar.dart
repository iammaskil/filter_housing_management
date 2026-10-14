import 'dart:async';
import 'dart:io';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import '../colors.dart';

class VoiceRecordingBar extends StatefulWidget {
  final Future<void> Function(File audioFile, int durationSeconds) onSend;
  final VoidCallback onCancel;
  final VoidCallback? onRecordingStopped;
  final Color primaryColor;

  const VoiceRecordingBar({
    super.key,
    required this.onSend,
    required this.onCancel,
    this.onRecordingStopped,
    this.primaryColor = const Color(0xFF1976D2),
  });

  @override
  State<VoiceRecordingBar> createState() => _VoiceRecordingBarState();
}

class _VoiceRecordingBarState extends State<VoiceRecordingBar>
    with SingleTickerProviderStateMixin {
  late final AudioRecorder _audioRecorder;
  AudioPlayer? _audioPlayer;

  // Recording state
  bool _isPreviewMode = false;
  bool _isUploading = false;
  int _recordDuration = 0;
  Timer? _timer;
  late AnimationController _pulseController;

  // Preview state
  File? _recordedFile;
  int _recordedDuration = 0;
  PlayerState _playerState = PlayerState.stopped;
  Duration _playbackPosition = Duration.zero;
  bool _isDraggingScrubber = false;

  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<void>? _completeSub;

  @override
  void initState() {
    super.initState();
    _audioRecorder = AudioRecorder();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..repeat(reverse: true);
    _startRecording();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _completeSub?.cancel();
    _audioPlayer?.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await _audioRecorder.hasPermission()) {
        final tempDir = await getTemporaryDirectory();
        final path =
            '${tempDir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';

        await _audioRecorder.start(
          const RecordConfig(encoder: AudioEncoder.aacLc),
          path: path,
        );

        if (mounted) {
          setState(() {
            _recordDuration = 0;
            _isPreviewMode = false;
          });
        }

        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (mounted) {
            setState(() => _recordDuration++);
          }
        });
      } else {
        widget.onCancel();
      }
    } catch (e) {
      debugPrint('Error starting recording: $e');
      widget.onCancel();
    }
  }

  Future<void> _stopAndPreview() async {
    try {
      _timer?.cancel();
      final path = await _audioRecorder.stop();
      final duration = _recordDuration;

      if (path != null && duration > 0) {
        final file = File(path);
        if (await file.exists()) {
          widget.onRecordingStopped?.call();
          _recordedFile = file;
          _recordedDuration = duration;
          _playbackPosition = Duration.zero;
          _playerState = PlayerState.stopped;
          _initAudioPlayer();
          if (mounted) {
            setState(() {
              _isPreviewMode = true;
            });
          }
          return;
        }
      }
      _cancelRecording();
    } catch (e) {
      debugPrint('Error stopping recording for preview: $e');
      _cancelRecording();
    }
  }

  void _initAudioPlayer() {
    _playerStateSub?.cancel();
    _positionSub?.cancel();
    _completeSub?.cancel();
    _audioPlayer?.dispose();

    _audioPlayer = AudioPlayer();
    _audioPlayer!.setReleaseMode(ReleaseMode.stop);

    _playerStateSub = _audioPlayer!.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() => _playerState = state);
    });

    _positionSub = _audioPlayer!.onPositionChanged.listen((pos) {
      if (!mounted || _isDraggingScrubber) return;
      setState(() => _playbackPosition = pos);
    });

    _completeSub = _audioPlayer!.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playerState = PlayerState.completed;
        _playbackPosition = Duration.zero;
      });
    });
  }

  Future<void> _togglePreviewPlayback() async {
    if (_recordedFile == null || _audioPlayer == null) return;
    try {
      if (_playerState == PlayerState.playing) {
        await _audioPlayer!.pause();
      } else {
        if (_playerState == PlayerState.completed ||
            _playbackPosition.inSeconds >= _recordedDuration) {
          await _audioPlayer!.seek(Duration.zero);
        }
        await _audioPlayer!.play(DeviceFileSource(_recordedFile!.path));
      }
    } catch (e) {
      debugPrint('Error toggling preview playback: $e');
    }
  }

  Future<void> _seekPreview(Duration target) async {
    if (_audioPlayer == null) return;
    try {
      await _audioPlayer!.seek(target);
      if (mounted) {
        setState(() => _playbackPosition = target);
      }
    } catch (e) {
      debugPrint('Error seeking preview: $e');
    }
  }

  Future<void> _sendPreview() async {
    if (_recordedFile == null) return;
    try {
      if (_playerState == PlayerState.playing) {
        await _audioPlayer?.stop();
      }
      if (mounted) {
        setState(() => _isUploading = true);
      }
      await widget.onSend(_recordedFile!, _recordedDuration);
    } catch (e) {
      debugPrint('Error sending preview voice note: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _cancelPreview() async {
    try {
      await _audioPlayer?.stop();
      if (_recordedFile != null && await _recordedFile!.exists()) {
        await _recordedFile!.delete();
      }
    } catch (e) {
      debugPrint('Error deleting preview file: $e');
    } finally {
      widget.onCancel();
    }
  }

  Future<void> _stopAndSendDirect() async {
    try {
      _timer?.cancel();
      final path = await _audioRecorder.stop();
      final duration = _recordDuration;

      if (mounted) {
        setState(() => _isUploading = true);
      }

      if (path != null && duration > 0) {
        final file = File(path);
        if (await file.exists()) {
          await widget.onSend(file, duration);
        }
      }
    } catch (e) {
      debugPrint('Error stopping and sending directly: $e');
    } finally {
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _cancelRecording() async {
    try {
      _timer?.cancel();
      final path = await _audioRecorder.stop();
      if (path != null) {
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint('Error cancelling recording: $e');
    } finally {
      widget.onCancel();
    }
  }

  String _formatTimer(int seconds) {
    final m = (seconds ~/ 60).toString().padLeft(2, '0');
    final s = (seconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: AppColors.border.withValues(alpha: 0.7),
        ),
      ),
      child: _isPreviewMode
          ? _buildPreviewContent(context)
          : _buildRecordingContent(context),
    );
  }

  Widget _buildRecordingContent(BuildContext context) {
    return Row(
      children: [
        // Trash / Cancel Button
        IconButton(
          icon: Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          onPressed: _cancelRecording,
          tooltip: 'Cancel',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        ),

        // Small Pulsing Dot
        FadeTransition(
          opacity: _pulseController,
          child: Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
          ),
        ),
        const SizedBox(width: 6),

        // Recording Timer
        Text(
          _formatTimer(_recordDuration),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 8),

        // Dynamic Waveform Visualizer
        Expanded(
          child: Center(
            child: _RecordingWaveform(
              animation: _pulseController,
              color: widget.primaryColor.withValues(alpha: 0.35),
            ),
          ),
        ),

        const SizedBox(width: 6),

        // Stop & Preview Button (Clean circle, no borders, no shadow)
        IconButton(
          onPressed: _stopAndPreview,
          tooltip: 'Preview recording',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          icon: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: widget.primaryColor.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.pause_rounded,
              color: widget.primaryColor,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 4),

        // Direct Send Button (Flat circle, no shadow, no gradient)
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: widget.primaryColor,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: _isUploading
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
            onPressed: _isUploading ? null : _stopAndSendDirect,
            tooltip: 'Send',
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewContent(BuildContext context) {
    final isPlaying = _playerState == PlayerState.playing;
    final currentSeconds = _playbackPosition.inSeconds;
    final totalSeconds = _recordedDuration > 0 ? _recordedDuration : 1;
    final sliderValue =
        currentSeconds.toDouble().clamp(0.0, totalSeconds.toDouble());

    return Row(
      children: [
        // Trash / Discard Button
        IconButton(
          icon: Icon(
            Icons.delete_outline_rounded,
            color: AppColors.error,
            size: 20,
          ),
          onPressed: _isUploading ? null : _cancelPreview,
          tooltip: 'Discard',
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        ),

        // Play / Pause Button (Flat circle)
        GestureDetector(
          onTap: _isUploading ? null : _togglePreviewPlayback,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: widget.primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              color: widget.primaryColor,
              size: 18,
            ),
          ),
        ),
        const SizedBox(width: 2),

        // Scrubber Slider
        Expanded(
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 2.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 4.5),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 8.0),
              activeTrackColor: widget.primaryColor,
              inactiveTrackColor: AppColors.border,
              thumbColor: widget.primaryColor,
            ),
            child: Slider(
              min: 0.0,
              max: totalSeconds.toDouble(),
              value: sliderValue,
              onChangeStart: (_) => _isDraggingScrubber = true,
              onChangeEnd: (val) {
                _isDraggingScrubber = false;
                _seekPreview(Duration(seconds: val.toInt()));
              },
              onChanged: (val) {
                setState(
                    () => _playbackPosition = Duration(seconds: val.toInt()));
              },
            ),
          ),
        ),

        // Duration indicator (current / total)
        Text(
          '${_formatTimer(currentSeconds)} / ${_formatTimer(totalSeconds)}',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(width: 6),

        // Send Button (Flat circle, no shadow, no gradient)
        Container(
          height: 38,
          width: 38,
          decoration: BoxDecoration(
            color: widget.primaryColor,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            padding: EdgeInsets.zero,
            icon: _isUploading
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  )
                : const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
            onPressed: _isUploading ? null : _sendPreview,
            tooltip: 'Send',
          ),
        ),
      ],
    );
  }
}

class _RecordingWaveform extends StatelessWidget {
  final Animation<double> animation;
  final Color color;

  const _RecordingWaveform({
    required this.animation,
    required this.color,
  });

  static const _barHeights = [
    5.0, 9.0, 15.0, 7.0, 13.0, 19.0, 11.0, 17.0, 7.0, 14.0, 8.0, 5.0
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final t = animation.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: List.generate(_barHeights.length, (i) {
            final phase = (i % 2 == 0) ? t : (1.0 - t);
            final h = (_barHeights[i] * (0.35 + 0.65 * phase)).clamp(3.0, 20.0);
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 1.5),
              width: 2.2,
              height: h,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(1.5),
              ),
            );
          }),
        );
      },
    );
  }
}
