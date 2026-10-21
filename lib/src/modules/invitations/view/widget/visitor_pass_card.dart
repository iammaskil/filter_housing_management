import 'dart:io';
import 'dart:ui' as ui;
import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/model/estate_user.dart';
import 'package:filter_housing_management_app/src/common/model/invite.dart';
import 'package:filter_housing_management_app/src/common/model/invite_code.dart';
import 'package:filter_housing_management_app/src/utils/app_snackbar.dart';
import 'package:filter_housing_management_app/src/utils/extentions.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Pixel-perfect Visitor Access Card matching the Filter Smart Access Pass design.
/// Can be rendered directly on screen and captured as a high-resolution PNG image
/// to share via WhatsApp, Telegram, or any platform.
class VisitorPassCard extends StatelessWidget {
  final Invite invite;
  final InviteCode inviteCode;
  final EstateUser userData;
  final double? width;

  const VisitorPassCard({
    super.key,
    required this.invite,
    required this.inviteCode,
    required this.userData,
    this.width,
  });

  /// Captures the pass widget via [boundaryKey] and shares it as a PNG file.
  static Future<bool> shareAsImage({
    required BuildContext context,
    required GlobalKey boundaryKey,
    required Invite invite,
    required InviteCode inviteCode,
  }) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        showErrorSnack(
          context: context,
          errorMessage: 'Unable to capture pass image. Please try again.',
        );
        return false;
      }

      // Generate crisp 3x image
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        if (context.mounted) {
          showErrorSnack(
            context: context,
            errorMessage: 'Failed to encode pass image.',
          );
        }
        return false;
      }

      final pngBytes = byteData.buffer.asUint8List();
      final tempDir = await getTemporaryDirectory();
      final sanitizedCode = inviteCode.code.replaceAll(RegExp(r'\D'), '');
      final file = File('${tempDir.path}/filter_pass_$sanitizedCode.png');
      await file.writeAsBytes(pngBytes);

      final shareText =
          'Visitor Access Pass for ${invite.guestName.isNotEmpty ? invite.guestName : 'Guest'}\n'
          'Code: ${_formatCode(inviteCode.code)}\n'
          'Show this pass at the gate for entry.';

      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: shareText,
        subject: 'Filter Visitor Pass',
      );
      return true;
    } catch (e) {
      if (context.mounted) {
        showErrorSnack(
          context: context,
          errorMessage: 'Error sharing pass image: $e',
        );
      }
      return false;
    }
  }

  /// Formats clean plain-text message ideal for SMS / button-phone visitors.
  static String buildSmsMessage({
    required Invite invite,
    required InviteCode inviteCode,
    required EstateUser userData,
  }) {
    final codeFormatted = _formatCode(inviteCode.code);
    final dateStr = DateFormat('dd MMMM yyyy').format(invite.startDateTime);
    final startTime = invite.startDateTime.getTimeInAmAndPm();
    final endTime = invite.endDateTime.getTimeInAmAndPm();
    final host = userData.name.trim();
    final location = userData.address.isNotEmpty ? userData.address : 'Estate Unit';

    return '*FILTER VISITOR ACCESS CODE*\n'
        'Code: $codeFormatted\n'
        'Date: $dateStr\n'
        'Valid: $startTime – $endTime\n'
        'Host: $host\n'
        'Location: $location\n\n'
        'Provide this 6-digit code to the gate security guard to gain entry.\n'
        'Powered by FILTER Smart Access';
  }

  /// Shares the invitation as clean text/SMS.
  static Future<void> shareAsText({
    required Invite invite,
    required InviteCode inviteCode,
    required EstateUser userData,
  }) async {
    final text = buildSmsMessage(
      invite: invite,
      inviteCode: inviteCode,
      userData: userData,
    );
    await Share.share(text, subject: 'Filter Visitor Access Code');
  }

  /// Copies the raw or formatted code to the system clipboard.
  static Future<void> copyCode({
    required BuildContext context,
    required String code,
    bool formatted = false,
  }) async {
    final textToCopy = formatted ? _formatCode(code) : code;
    await Clipboard.setData(ClipboardData(text: textToCopy));
    if (context.mounted) {
      showSuccessSnack(context: context, message: 'Access code copied to clipboard');
    }
  }

  /// Copies full plain-text message so user can paste it into an SMS for visitors.
  static Future<void> copyPlainTextMessage({
    required BuildContext context,
    required Invite invite,
    required InviteCode inviteCode,
    required EstateUser userData,
  }) async {
    final text = buildSmsMessage(
      invite: invite,
      inviteCode: inviteCode,
      userData: userData,
    );
    await Clipboard.setData(ClipboardData(text: text));
    if (context.mounted) {
      showSuccessSnack(
        context: context,
        message: 'Pass details copied to clipboard (ready to paste in SMS)',
      );
    }
  }

  static String _formatCode(String raw) {
    if (raw.length == 6) {
      return '${raw.substring(0, 3)} • ${raw.substring(3)}';
    }
    return raw;
  }

  @override
  Widget build(BuildContext context) {
    final code = inviteCode.code;
    final displayCode = _formatCode(code);
    final formattedDate =
        DateFormat('dd MMMM yyyy').format(invite.startDateTime);
    final startTime = invite.startDateTime.getTimeInAmAndPm();
    final endTime = invite.endDateTime.getTimeInAmAndPm();
    final hostName = userData.name.isNotEmpty ? userData.name : 'Resident';
    final location =
        userData.address.isNotEmpty ? userData.address : 'Estate Unit';
    final screenW = MediaQuery.of(context).size.width;
    final cardW = width ?? (screenW - 40).clamp(280.0, 360.0);

    return Container(
      width: cardW,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFCBD5E1), width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Top Header (Solid Brand Teal, App Logo, NO Gradients, NO Shadows) ──
            Container(
              padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 20),
              color: const Color(0xFF0D9488),
              child: Column(
                children: [
                  // App Logo at the top
                  Container(
                    width: 52,
                    height: 52,
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Image.asset(
                      AppAssets.appLogo,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                        Icons.shield_rounded,
                        color: Color(0xFF0D9488),
                        size: 30,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Filter',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 22,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Secure Access, Simplified',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w500,
                      fontSize: 11.5,
                      letterSpacing: 0.3,
                    ),
                  ),
                ],
              ),
            ),

            // ── Card Body (Clean, NO ACTIVE Pill, NO Shadows) ─────────────
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                children: [
                  // Access Code Header
                  const Text(
                    'VISITOR ACCESS CODE',
                    style: TextStyle(
                      color: Color(0xFF0D9488),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Big Code
                  Text(
                    displayCode,
                    style: const TextStyle(
                      fontSize: 38,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                      letterSpacing: 1.5,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Gate Prompt
                  const Text(
                    'Provide this code at the gate to gain entry',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 18),

                  // ── Details Box ──────────────────────────────────────────
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border:
                          Border.all(color: const Color(0xFFE2E8F0), width: 1),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 14),
                    child: Column(
                      children: [
                        // Row 1: Valid From / Expires
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.access_time_rounded,
                              size: 18,
                              color: Color(0xFF0D9488),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '$startTime – $endTime',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: const [
                                      Text(
                                        'Valid From',
                                        style: TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        'Expires',
                                        style: TextStyle(
                                          color: Color(0xFF94A3B8),
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Divider(
                            height: 22,
                            thickness: 1,
                            color: Color(0xFFF1F5F9)),

                        // Row 2: Date
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.calendar_today_rounded,
                              size: 17,
                              color: Color(0xFF0D9488),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formattedDate,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                      color: Color(0xFF1E293B),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  const Text(
                                    'Date',
                                    style: TextStyle(
                                      color: Color(0xFF94A3B8),
                                      fontSize: 10,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Divider(
                            height: 22,
                            thickness: 1,
                            color: Color(0xFFF1F5F9)),

                        // Row 3: Host & Location
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              // Host
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.person_outline_rounded,
                                      size: 18,
                                      color: Color(0xFF0D9488),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            hostName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Host',
                                            style: TextStyle(
                                              color: Color(0xFF94A3B8),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              const VerticalDivider(
                                width: 20,
                                thickness: 1,
                                color: Color(0xFFF1F5F9),
                              ),

                              // Location
                              Expanded(
                                child: Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_outlined,
                                      size: 18,
                                      color: Color(0xFF0D9488),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            location,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 12.5,
                                              color: Color(0xFF1E293B),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          const Text(
                                            'Location',
                                            style: TextStyle(
                                              color: Color(0xFF94A3B8),
                                              fontSize: 10,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Guard Instruction Banner
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFCCFBF1)),
                    ),
                    child: Row(
                      children: const [
                        CircleAvatar(
                          radius: 8,
                          backgroundColor: Color(0xFF0D9488),
                          child: Icon(Icons.check, size: 11, color: Colors.white),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Show this code to the security guard for access',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF0F766E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Footer
                  RichText(
                    text: const TextSpan(
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                      ),
                      children: [
                        TextSpan(text: 'Powered by '),
                        TextSpan(
                          text: 'FILTER',
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            color: Color(0xFF0D9488),
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Smart Access Control',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF94A3B8),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: const [
                      _FeatureChip(label: 'Access Control'),
                      _FeatureChip(label: 'Visitor Management'),
                      _FeatureChip(label: 'Offline Ready'),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final String label;
  const _FeatureChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFF0D9488),
        ),
      ),
    );
  }
}

/// Helper to display the Visitor Pass bottom sheet modal.
Future<void> showVisitorPassBottomSheet({
  required BuildContext context,
  required Invite invite,
  required InviteCode inviteCode,
  required EstateUser userData,
  VoidCallback? onDismiss,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => VisitorPassBottomSheet(
      invite: invite,
      inviteCode: inviteCode,
      userData: userData,
    ),
  ).then((_) => onDismiss?.call());
}

/// Interactive Bottom Sheet that renders the Visitor Pass and provides:
/// 1. Priority Option: Share High-Res Pass Image (WhatsApp, Telegram, etc.)
/// 2. Alternative Option: Send via SMS / Text (for non-smartphones / button phones)
/// 3. Quick Copy Code option
class VisitorPassBottomSheet extends StatefulWidget {
  final Invite invite;
  final InviteCode inviteCode;
  final EstateUser userData;

  const VisitorPassBottomSheet({
    super.key,
    required this.invite,
    required this.inviteCode,
    required this.userData,
  });

  @override
  State<VisitorPassBottomSheet> createState() => _VisitorPassBottomSheetState();
}

class _VisitorPassBottomSheetState extends State<VisitorPassBottomSheet> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _isSharingImage = false;

  Future<void> _shareImage() async {
    if (_isSharingImage) return;
    setState(() => _isSharingImage = true);

    try {
      await VisitorPassCard.shareAsImage(
        context: context,
        boundaryKey: _boundaryKey,
        invite: widget.invite,
        inviteCode: widget.inviteCode,
      );
    } finally {
      if (mounted) {
        setState(() => _isSharingImage = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height * 0.92;

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight, maxWidth: 540),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
            // Top Drag Handle
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Scrollable Content
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top header row with status pill and close button
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF5),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFFA7F3D0)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: const [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 14,
                                color: Color(0xFF059669),
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Pass Created',
                                style: TextStyle(
                                  color: Color(0xFF059669),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        InkWell(
                          onTap: () => Navigator.of(context).pop(),
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFFF1F5F9),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Title & Description
                    const Text(
                      'Visitor Access Pass',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Share this pass with your visitor so they can present it at the estate gate.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Card Preview (RepaintBoundary) ─────────────────────
                    Center(
                      child: RepaintBoundary(
                        key: _boundaryKey,
                        child: VisitorPassCard(
                          invite: widget.invite,
                          inviteCode: widget.inviteCode,
                          userData: widget.userData,
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),

                    // ── OPTION 1: Primary Action (Share Image) ────────────
                    Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0D9488),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _isSharingImage ? null : _shareImage,
                          child: Center(
                            child: _isSharingImage
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                                  Colors.white),
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Generating Image...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  )
                                : Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: const [
                                      Icon(
                                        Icons.share_rounded,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Share Pass Image',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Center(
                      child: Text(
                        'Priority • Best for WhatsApp, Telegram, iMessage & Socials',
                        style: TextStyle(
                          color: Color(0xFF0D9488),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),

                    // ── Divider with text ───────────────────────────────────
                    Row(
                      children: const [
                        Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                        Padding(
                          padding: EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            'FOR BUTTON PHONES / PLAIN TEXT',
                            style: TextStyle(
                              color: Color(0xFF94A3B8),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ),
                        Expanded(child: Divider(color: Color(0xFFE2E8F0))),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // ── OPTION 2: Copy Code & Plain Text Actions ────────────
                    Row(
                      children: [
                        // Copy 6-Digit Code
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 13, horizontal: 10),
                              side: const BorderSide(
                                  color: Color(0xFF0D9488), width: 1.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              backgroundColor: const Color(0xFFF0FDFA),
                            ),
                            onPressed: () => VisitorPassCard.copyCode(
                              context: context,
                              code: widget.inviteCode.code,
                              formatted: true,
                            ),
                            icon: const Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: Color(0xFF0D9488),
                            ),
                            label: const Text(
                              'Copy Code',
                              style: TextStyle(
                                color: Color(0xFF0D9488),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),

                        // Copy Full Plain Text for SMS
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 13, horizontal: 10),
                              side: const BorderSide(
                                  color: Color(0xFFCBD5E1), width: 1.2),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              backgroundColor: const Color(0xFFF8FAFC),
                            ),
                            onPressed: () =>
                                VisitorPassCard.copyPlainTextMessage(
                              context: context,
                              invite: widget.invite,
                              inviteCode: widget.inviteCode,
                              userData: widget.userData,
                            ),
                            icon: const Icon(
                              Icons.text_snippet_outlined,
                              size: 16,
                              color: Color(0xFF1E293B),
                            ),
                            label: const Text(
                              'Copy Plain Text',
                              style: TextStyle(
                                color: Color(0xFF1E293B),
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Optional plain text share link
                    Center(
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: () => VisitorPassCard.shareAsText(
                          invite: widget.invite,
                          inviteCode: widget.inviteCode,
                          userData: widget.userData,
                        ),
                        icon: const Icon(Icons.share_outlined,
                            size: 14, color: Color(0xFF64748B)),
                        label: const Text(
                          'Share plain text directly',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Done / Dismiss button
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text(
                          'Done',
                          style: TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);
  }
}

