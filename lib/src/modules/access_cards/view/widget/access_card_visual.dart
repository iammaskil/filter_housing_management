import 'dart:ui';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/model/access_card_request.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';

class AccessCardVisual extends StatelessWidget {
  final AccessCardRequest? request;
  final String targetName;
  final String targetType;
  final String? imageUrl;
  final bool isBlocked;

  const AccessCardVisual({
    super.key,
    this.request,
    required this.targetName,
    required this.targetType,
    this.imageUrl,
    this.isBlocked = false,
  });

  @override
  Widget build(BuildContext context) {
    final status = request?.status;
    final isIssued = status == CardRequestStatus.issued;
    final isPendingPayment = status == CardRequestStatus.pendingPayment;
    final isPaid = status == CardRequestStatus.paid; // Awaiting Issue
    final isPendingApproval = status == CardRequestStatus.pendingApproval;

    // Overall active/inactive state
    final isInactive = isBlocked || (isIssued && !(request?.isActive ?? true));

    return Material(
      type: MaterialType.transparency,
      child: AspectRatio(
        aspectRatio: 1.586, // standard credit card ratio
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isInactive
                  ? [
                      const Color(0xFF475569),
                      const Color(0xFF1E293B)
                    ] // Greyed out for inactive
                  : [
                      const Color(0xFF0F172A),
                      const Color(0xFF1E293B),
                      const Color(0xFF334155)
                    ], // Deep navy/charcoal for active
            ),

          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Stack(
              children: [
                // Subtle background pattern/sheen
                Positioned(
                  top: -5.h,
                  right: -5.h,
                  child: Container(
                    width: 20.h,
                    height: 20.h,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          Colors.white.withValues(alpha: isInactive ? 0.02 : 0.05),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: -2.h,
                  left: -2.w,
                  child: CustomPaint(
                    size: Size(30.w, 15.h),
                    painter: _CircuitPainter(isInactive ? 0.05 : 0.15),
                  ),
                ),

                // Main content
                Padding(
                  padding: EdgeInsets.all(5.w),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top row: Avatar + Logo/Title
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Avatar
                          Container(
                            width: 8.h,
                            height: 8.h,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isInactive
                                    ? Colors.grey.withValues(alpha: 0.3)
                                    : Colors.white.withValues(alpha: 0.2),
                                width: 2,
                              ),
                              color: Colors.white10,
                              image: imageUrl != null && imageUrl!.isNotEmpty
                                  ? DecorationImage(
                                      image: NetworkImage(imageUrl!),
                                      fit: BoxFit.cover,
                                      colorFilter: isInactive
                                          ? const ColorFilter.mode(
                                              Colors.grey, BlendMode.saturation)
                                          : null,
                                    )
                                  : null,
                            ),
                            child: (imageUrl == null || imageUrl!.isEmpty)
                                ? Icon(Icons.person,
                                    color: Colors.white54, size: 4.h)
                                : null,
                          ),
                          // Top Right: NFC Icon + Estate Access Label
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Icon(Icons.nfc_rounded,
                                  color: isInactive
                                      ? Colors.white30
                                      : Colors.white70,
                                  size: 3.h),
                              SizedBox(height: 0.5.h),
                              Text(
                                'ESTATE ACCESS',
                                style: TextStyle(
                                  color: isInactive
                                      ? Colors.white30
                                      : Colors.white54,
                                  fontSize: 8.rf,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),

                      // Center/Bottom: Details
                      Text(
                        targetName.toUpperCase(),
                        style: TextStyle(
                          color: isInactive ? Colors.white60 : Colors.white,
                          fontSize: 14.rf,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2.0,
                          shadows: isInactive
                              ? []
                              : [
                                  Shadow(
                                      color: Colors.black.withValues(alpha: 0.5),
                                      blurRadius: 4,
                                      offset: const Offset(0, 2)),
                                ],
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: 0.5.h),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                targetType.toUpperCase(),
                                style: TextStyle(
                                  color: isInactive
                                      ? Colors.white30
                                      : AppColors.primaryLight.withValues(alpha: 0.8),
                                  fontSize: 9.rf,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1.2,
                                ),
                              ),
                            ],
                          ),

                          // Card UID / Number
                          Text(
                            isIssued && request?.nfcUid != null
                                ? _formatCardNumber(request!.nfcUid!)
                                : '---- ---- ---- ----',
                            style: TextStyle(
                              color: isInactive ? Colors.white30 : Colors.white60,
                              fontSize: 8.rf,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'monospace',
                              letterSpacing: 2.0,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Status Overlays
                if (isInactive)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Center(
                        child: Transform.rotate(
                          angle: -0.5,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 4.w, vertical: 1.h),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.red.withValues(alpha: 0.6), width: 3),
                              borderRadius: BorderRadius.circular(8),
                              color: Colors.red.withValues(alpha: 0.1),
                            ),
                            child: Text(
                              'BLOCKED',
                              style: TextStyle(
                                color: Colors.red.withValues(alpha: 0.8),
                                fontSize: 18.rf,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 4.0,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  )
                else if (request == null)
                  _buildStatusBanner('NOT REQUESTED', Colors.grey.shade600)
                else if (isPendingApproval)
                  _buildStatusBanner('PENDING APPROVAL', const Color(0xFFF59E0B))
                else if (isPendingPayment)
                  _buildStatusBanner('AWAITING PAYMENT', const Color(0xFFF59E0B))
                else if (isPaid)
                  _buildStatusBanner('PROCESSING', const Color(0xFF3B82F6))
                else if (isIssued)
                  // Small Active Indicator for issued physical card
                  Positioned(
                    top: 5.w,
                    right: 5.w,
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(0xFF10B981),

                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBanner(String text, Color color) {
    return Positioned.fill(
      child: Center(
        child: ClipRect(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
            child: Container(
              color: Colors.black.withValues(alpha: 0.3),
              width: double.infinity,
              padding: EdgeInsets.symmetric(vertical: 2.h),
              child: Center(
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 4.w, vertical: 0.8.h),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: color.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.info_outline, color: color, size: 14),
                      SizedBox(width: 2.w),
                      Text(
                        text,
                        style: TextStyle(
                          color: color,
                          fontSize: 10.rf,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _formatCardNumber(String uid) {
    // Format e.g. "04B0E322X" to "04B0 E322 X..."
    final clean = uid.replaceAll(':', '').replaceAll(' ', '').toUpperCase();
    if (clean.length < 4) return clean;
    final buffer = StringBuffer();
    for (int i = 0; i < clean.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(clean[i]);
    }
    return buffer.toString();
  }
}

class _CircuitPainter extends CustomPainter {
  final double opacity;
  _CircuitPainter(this.opacity);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: opacity)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, size.height * 0.5);
    path.lineTo(size.width * 0.3, size.height * 0.5);
    path.lineTo(size.width * 0.5, 0);
    path.lineTo(size.width * 0.8, 0);

    path.moveTo(size.width * 0.2, size.height);
    path.lineTo(size.width * 0.4, size.height * 0.7);
    path.lineTo(size.width * 0.9, size.height * 0.7);

    // Draw little circles at the ends
    canvas.drawPath(path, paint);
    canvas.drawCircle(
        Offset(size.width * 0.8, 0), 2, paint..style = PaintingStyle.fill);
    canvas.drawCircle(Offset(size.width * 0.9, size.height * 0.7), 2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
