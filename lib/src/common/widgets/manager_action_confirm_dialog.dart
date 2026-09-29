import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/widgets/app_button.dart';

class ManagerActionConfirmDialog extends StatefulWidget {
  final String title;
  final String subtitle;
  final String? description;
  final Widget? content;
  final String confirmText;
  final String cancelText;
  final bool isDelete;
  final dynamic Function()? onConfirm;
  final Color? headerBgColor;
  final Color? iconBoxColor;
  final Color? iconColor;
  final IconData? iconData;
  final Color? confirmBtnColor;

  const ManagerActionConfirmDialog({
    super.key,
    required this.title,
    required this.subtitle,
    this.description,
    this.content,
    required this.confirmText,
    required this.cancelText,
    this.isDelete = false,
    this.onConfirm,
    this.headerBgColor,
    this.iconBoxColor,
    this.iconColor,
    this.iconData,
    this.confirmBtnColor,
  });

  @override
  State<ManagerActionConfirmDialog> createState() =>
      _ManagerActionConfirmDialogState();
}

class _ManagerActionConfirmDialogState
    extends State<ManagerActionConfirmDialog> {
  final bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final defaultHeaderBgColor =
        widget.isDelete ? const Color(0xFFFFF5F5) : AppColors.primaryLight;
    final defaultIconBoxColor =
        widget.isDelete ? Colors.red.shade100 : Colors.teal.shade100;
    final defaultIconColor =
        widget.isDelete ? Colors.red.shade700 : AppColors.primary;
    final defaultIconData = widget.isDelete
        ? Icons.delete_forever_rounded
        : Icons.warning_amber_rounded;
    final defaultConfirmBtnColor =
        widget.isDelete ? Colors.red.shade700 : AppColors.primary;

    final resolvedHeaderBgColor = widget.headerBgColor ?? defaultHeaderBgColor;
    final resolvedIconBoxColor = widget.iconBoxColor ?? defaultIconBoxColor;
    final resolvedIconColor = widget.iconColor ?? defaultIconColor;
    final resolvedIconData = widget.iconData ?? defaultIconData;
    final resolvedConfirmBtnColor =
        widget.confirmBtnColor ?? defaultConfirmBtnColor;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 4.h),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ────────────────────────────────────────────────
              Container(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
                decoration: BoxDecoration(
                  color: resolvedHeaderBgColor,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: resolvedIconBoxColor,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(resolvedIconData,
                          color: resolvedIconColor, size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.rf,
                              color: const Color(0xFF1A1A2E),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.subtitle,
                            style: TextStyle(
                              fontSize: 10.5.rf,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: _isLoading ? null : () => Navigator.pop(context, false),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.close_rounded,
                            size: 16, color: Colors.grey.shade600),
                      ),
                    ),
                  ],
                ),
              ),

              // ── Body ──────────────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.content != null)
                      widget.content!
                    else if (widget.description != null)
                      Text(
                        widget.description!,
                        style: TextStyle(
                          fontSize: 12.5.rf,
                          color: const Color(0xFF1A1A2E),
                          height: 1.5,
                        ),
                      ),
                    const SizedBox(height: 24),

                    // ── Actions ─────────────────────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: AppButton.outline(
                            text: widget.cancelText,
                            textColor: Colors.grey.shade700,
                            borderColor: Colors.grey.shade300,
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.pop(context, false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: AppButton.solid(
                            text: widget.confirmText,
                            backgroundColor: resolvedConfirmBtnColor,
                            onPressed: () {
                              Navigator.pop(context, true);
                              if (widget.onConfirm != null) {
                                widget.onConfirm!();
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
