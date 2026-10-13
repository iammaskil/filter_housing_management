import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Compact single-row voice note player:
/// [play icon] [speed pill] [seekable waveform] [time]
/// Only one voice note plays at a time.
class VoiceNotePlayer extends StatefulWidget {
  final String audioUrl;
  final int? durationSeconds;
  final Color primaryColor;
  final Color? buttonColor;
  final Color? iconColor;
  final Color trackColor;
  final Color textColor;

  const VoiceNotePlayer({
    super.key,
    required this.audioUrl,
    this.durationSeconds,
    this.primaryColor = const Color(0xFF1976D2),
    this.buttonColor,
    this.iconColor,
    this.trackColor = const Color(0xFFD1D5DB),
    this.textColor = const Color(0xFF4B5563),
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  /// The player currently producing sound, so a new one can pause it.
  static _VoiceNotePlayerState? _active;

  static const _opTimeout = Duration(seconds: 12);

  late final AudioPlayer _player;
  final GlobalKey _waveKey = GlobalKey();

  PlayerState _playerState = PlayerState.stopped;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  double _playbackRate = 1.0;

  bool _isDragging = false;
  bool _loading = false;
  bool _error = false;
  bool _sourceReady = false;
  int _opId = 0; // invalidates stale async work after URL change / dispose

  late List<double> _waveformBars;

  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<Duration>? _durSub;
  StreamSubscription<void>? _compSub;

  @override
  void initState() {
    super.initState();
    _player = AudioPlayer();
    // Keep the source loaded after completion so replay works reliably.
    _player.setReleaseMode(ReleaseMode.stop);

    _waveformBars = _generateWaveform(widget.audioUrl, 64);
    _applyInitialDuration();

    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      setState(() {
        _playerState = state;
        if (state == PlayerState.playing ||
            state == PlayerState.completed ||
            state == PlayerState.paused) {
          _loading = false;
        }
      });
    });

    _posSub = _player.onPositionChanged.listen((pos) {
      if (mounted && !_isDragging) setState(() => _position = pos);
    });

    _durSub = _player.onDurationChanged.listen((dur) {
      if (mounted && dur.inMilliseconds > 0) setState(() => _duration = dur);
    });

    _compSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playerState = PlayerState.completed;
        _position = Duration.zero;
        _loading = false;
      });
    });
  }

  void _applyInitialDuration() {
    final s = widget.durationSeconds;
    _duration = (s != null && s > 0) ? Duration(seconds: s) : Duration.zero;
  }

  @override
  void didUpdateWidget(covariant VoiceNotePlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.audioUrl != widget.audioUrl) {
      _opId++;
      _player.stop().catchError((_) {});
      _waveformBars = _generateWaveform(widget.audioUrl, 64);
      _sourceReady = false;
      _error = false;
      _loading = false;
      _position = Duration.zero;
      _applyInitialDuration();
    }
  }

  @override
  void dispose() {
    _opId++;
    if (identical(_active, this)) _active = null;
    _stateSub?.cancel();
    _posSub?.cancel();
    _durSub?.cancel();
    _compSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  List<double> _generateWaveform(String url, int count) {
    final hash = url.hashCode;
    return List.generate(count, (i) {
      final v1 = ((hash + i * 37) % 100).abs() / 100.0;
      final v2 = (sin((i / count) * pi * 3 + (hash % 10)) + 1.0) / 2.0;
      return (0.22 + (v1 * 0.45 + v2 * 0.33)).clamp(0.20, 1.0);
    });
  }

  bool get _isPlaying => _playerState == PlayerState.playing;

  Future<void> _pauseExternal() async {
    try {
      await _player.pause();
    } catch (_) {}
  }

  Future<T> _t<T>(Future<T> f) => f.timeout(_opTimeout);

  /// Loads the source from scratch and plays from [start].
  Future<void> _playFresh(Duration start) async {
    try {
      await _t(_player.stop());
    } catch (_) {}
    final Source source = widget.audioUrl.startsWith('http')
        ? UrlSource(widget.audioUrl)
        : DeviceFileSource(widget.audioUrl);
    await _t(_player.play(source));
    _sourceReady = true;
    if (start > Duration.zero) {
      try {
        await _t(_player.seek(start));
      } catch (_) {}
    }
  }

  Future<void> _togglePlay() async {
    HapticFeedback.selectionClick();

    // Pausing is always allowed, even if a previous start is still loading.
    if (_isPlaying) {
      try {
        await _player.pause();
      } catch (e) {
        debugPrint('Voice note pause failed: $e');
      }
      return;
    }

    final myOp = ++_opId;

    final other = _active;
    if (other != null && !identical(other, this)) other._pauseExternal();
    _active = this;

    setState(() {
      _loading = true;
      _error = false;
    });

    try {
      final atEnd = _playerState == PlayerState.completed ||
          _playerState == PlayerState.stopped;

      if (!_sourceReady) {
        await _playFresh(_position);
      } else if (atEnd) {
        // Replay: rewind and resume; fall back to a fresh load if the
        // platform released the source.
        try {
          await _t(_player.seek(Duration.zero));
          await _t(_player.resume());
        } catch (_) {
          await _playFresh(Duration.zero);
        }
      } else {
        // Paused mid-way: resume, falling back to a fresh load at the same spot.
        try {
          await _t(_player.resume());
        } catch (_) {
          await _playFresh(_position);
        }
      }

      if (myOp != _opId || !mounted) return;

      try {
        await _t(_player.setPlaybackRate(_playbackRate));
      } catch (_) {}
    } catch (e) {
      debugPrint('Voice note play failed: $e');
      _sourceReady = false;
      if (mounted && myOp == _opId) {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    } finally {
      // Safety timeout: if player hasn't started playing within 8 seconds, clear loading spinner
      Future.delayed(const Duration(seconds: 8), () {
        if (mounted && myOp == _opId && _loading && !_isPlaying) {
          setState(() => _loading = false);
        }
      });
    }
  }

  Future<void> _cyclePlaybackRate() async {
    HapticFeedback.selectionClick();
    final next =
        _playbackRate == 1.0 ? 1.5 : (_playbackRate == 1.5 ? 2.0 : 1.0);
    setState(() => _playbackRate = next);
    if (_isPlaying) {
      try {
        await _player.setPlaybackRate(next);
      } catch (_) {}
    }
  }

  // ── Seeking ───────────────────────────────────────────────────────────────

  double? _fractionFor(Offset local) {
    final box = _waveKey.currentContext?.findRenderObject() as RenderBox?;
    final w = box?.size.width ?? 0;
    if (w <= 0) return null;
    return (local.dx / w).clamp(0.0, 1.0);
  }

  Duration? _targetFor(double? fraction) {
    if (fraction == null || _duration.inMilliseconds <= 0) return null;
    return Duration(
        milliseconds: (fraction * _duration.inMilliseconds).round());
  }

  Future<void> _commitSeek(Duration target) async {
    // Before the first play it's applied as the start position instead.
    if (!_sourceReady) return;
    try {
      await _t(_player.seek(target));
    } catch (_) {}
  }

  void _previewSeek(Offset local) {
    final t = _targetFor(_fractionFor(local));
    if (t != null) setState(() => _position = t);
  }

  String _format(Duration d) {
    final m = d.inMinutes.toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = _duration.inMilliseconds;
    final posMs = _position.inMilliseconds.clamp(0, totalMs > 0 ? totalMs : 0);
    final progress = totalMs > 0 ? (posMs / totalMs).clamp(0.0, 1.0) : 0.0;

    final iconColor =
        widget.iconColor ?? widget.buttonColor ?? widget.primaryColor;

    final isSpeedActive = _playbackRate > 1.0;
    final isParentDark = widget.textColor.computeLuminance() > 0.6;
    final speedBg = isSpeedActive
        ? (isParentDark ? Colors.white : widget.primaryColor)
        : widget.textColor.withValues(alpha: 0.12);
    final speedFg = isSpeedActive
        ? (isParentDark
            ? (widget.iconColor ?? const Color(0xFF1E293B))
            : Colors.white)
        : widget.textColor;

    final showElapsed = _isPlaying || posMs > 0;
    final timeLabel =
        _error ? 'Retry' : _format(showElapsed ? _position : _duration);

    return Container(
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 250),
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        children: [
           // ── Speed pill (right after the play icon) ──
          Semantics(
            button: true,
            label: 'Playback speed',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _cyclePlaybackRate,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 6),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  constraints: const BoxConstraints(minWidth: 30),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: speedBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${_playbackRate.toStringAsFixed(1).replaceAll('.0', '')}X',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: speedFg,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ── Play / pause (no circle) ──
          Semantics(
            button: true,
            label: _isPlaying ? 'Pause voice note' : 'Play voice note',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _togglePlay,
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: _loading
                        ? SizedBox(
                            key: const ValueKey('loading'),
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              color: iconColor,
                            ),
                          )
                        : Icon(
                            _error
                                ? Icons.refresh_rounded
                                : (_isPlaying
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded),
                            key: ValueKey(_error
                                ? 'error'
                                : (_isPlaying ? 'pause' : 'play')),
                            color: iconColor,
                            size: 36,
                          ),
                  ),
                ),
              ),
            ),
          ),

         
          const SizedBox(width: 8),

          // ── Waveform ──
          Expanded(
            child: Semantics(
              slider: true,
              label: 'Voice note position',
              value: '${_format(_position)} of ${_format(_duration)}',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  final t = _targetFor(_fractionFor(d.localPosition));
                  if (t == null) return;
                  setState(() => _position = t);
                  _commitSeek(t);
                },
                onHorizontalDragStart: (d) {
                  setState(() => _isDragging = true);
                  _previewSeek(d.localPosition);
                },
                onHorizontalDragUpdate: (d) => _previewSeek(d.localPosition),
                onHorizontalDragEnd: (_) {
                  setState(() => _isDragging = false);
                  _commitSeek(_position);
                },
                onHorizontalDragCancel: () {
                  if (_isDragging) {
                    setState(() => _isDragging = false);
                    _commitSeek(_position);
                  }
                },
                child: RepaintBoundary(
                  child: SizedBox(
                    key: _waveKey,
                    height: 30,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _WaveformPainter(
                        bars: _waveformBars,
                        progress: progress,
                        activeColor: widget.primaryColor,
                        inactiveColor: widget.trackColor,
                        dragging: _isDragging,
                        showThumb: progress > 0 || _isPlaying,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // ── Time ──
          SizedBox(
            width: 34,
            child: Text(
              timeLabel,
              textAlign: TextAlign.right,
              maxLines: 1,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: widget.textColor,
                letterSpacing: 0.2,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
    );
  }
}

/// Rounded waveform bars (count adapts to width) with a scrubber thumb.
class _WaveformPainter extends CustomPainter {
  final List<double> bars;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final bool dragging;
  final bool showThumb;

  _WaveformPainter({
    required this.bars,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    required this.dragging,
    required this.showThumb,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (bars.isEmpty || size.width <= 0 || size.height <= 0) return;

    const barWidth = 2.4;
    const minGap = 2.0;

    final count = ((size.width + minGap) / (barWidth + minGap))
        .floor()
        .clamp(8, bars.length);
    final step = (size.width - barWidth) / (count - 1);

    final active = Paint()..color = activeColor;
    final inactive = Paint()..color = inactiveColor;

    for (var i = 0; i < count; i++) {
      final src = (i * (bars.length - 1) / (count - 1)).round();
      final h = (bars[src] * size.height).clamp(4.0, size.height);
      final x = i * step;
      final centerFraction = (x + barWidth / 2) / size.width;

      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, (size.height - h) / 2, barWidth, h),
          const Radius.circular(1.5),
        ),
        centerFraction <= progress ? active : inactive,
      );
    }

    if (showThumb) {
      final r = dragging ? 6.5 : 4.5;
      final cx = (progress * size.width).clamp(r, size.width - r);
      final c = Offset(cx, size.height / 2);

      canvas.drawCircle(
          c, r + 2, Paint()..color = activeColor.withValues(alpha: 0.22));
      canvas.drawCircle(c, r, Paint()..color = activeColor);
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter old) =>
      old.progress != progress ||
      old.activeColor != activeColor ||
      old.inactiveColor != inactiveColor ||
      old.dragging != dragging ||
      old.showThumb != showThumb ||
      !identical(old.bars, bars);
}
