import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:flutter/material.dart';

/// The app-wide dropdown — change it here and every dropdown follows.
///
/// Full-width filled field (rounded 12, grey stroke, teal when open) with a
/// rotating chevron, and a custom overlay menu: rounded white card with a
/// soft shadow, the selected row tinted with [accentColor] and a check mark.
/// The menu opens below the field, or above it when there is not enough room.
///
/// Works inside a [Form]: [validator] errors show under the field.
/// [value] is kept in sync with the field when it changes.
class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;

  /// Null disables the dropdown.
  final ValueChanged<T?>? onChanged;
  final String? label;
  final String? hint;
  final IconData? prefixIcon;
  final FormFieldValidator<T>? validator;

  /// Optional custom widgets for the closed field, one per item
  /// (same contract as [DropdownButton.selectedItemBuilder]).
  final DropdownButtonBuilder? selectedItemBuilder;
  final double? menuMaxHeight;
  final AutovalidateMode? autovalidateMode;

  /// Tint and check colour of the selected row. Defaults to teal.
  final Color? accentColor;

  const AppDropdown({
    super.key,
    required this.items,
    required this.onChanged,
    this.value,
    this.label,
    this.hint,
    this.prefixIcon,
    this.validator,
    this.selectedItemBuilder,
    this.menuMaxHeight = 280,
    this.autovalidateMode,
    this.accentColor,
  });

  /// The shared field decoration (also usable by other inputs).
  static InputDecoration decoration({String? hint, IconData? prefixIcon}) {
    OutlineInputBorder outline(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: width),
        );
    return InputDecoration(
      hintText: hint,
      hintStyle:
          AppTextStyles.subtitleRegular.copyWith(color: AppColors.textMuted),
      prefixIcon: prefixIcon != null
          ? Icon(prefixIcon, color: AppColors.textMuted, size: 20)
          : null,
      filled: true,
      fillColor: AppColors.border.withValues(alpha: 0.6),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: outline(AppColors.greyStroke),
      enabledBorder: outline(AppColors.greyStroke),
      disabledBorder: outline(AppColors.greyStroke),
      focusedBorder: outline(AppColors.teal, 1.5),
      errorBorder: outline(AppColors.error),
      focusedErrorBorder: outline(AppColors.error, 1.5),
    );
  }

  @override
  Widget build(BuildContext context) {
    final field = _AppDropdownFormField<T>(
      initialValue: value,
      validator: validator,
      autovalidateMode: autovalidateMode,
      enabled: onChanged != null,
      builder: (state) => _AppDropdownField<T>(
        state: state as _AppDropdownFormFieldState<T>,
        dropdown: this,
      ),
    );

    if (label == null || label!.trim().isEmpty) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label!,
          style: AppTextStyles.titleRegular.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        field,
      ],
    );
  }
}

// ── Form plumbing ────────────────────────────────────────────────────────────

class _AppDropdownFormField<T> extends FormField<T> {
  const _AppDropdownFormField({
    super.initialValue,
    super.validator,
    super.autovalidateMode,
    super.enabled,
    required super.builder,
  });

  @override
  FormFieldState<T> createState() => _AppDropdownFormFieldState<T>();
}

class _AppDropdownFormFieldState<T> extends FormFieldState<T> {
  @override
  void didUpdateWidget(_AppDropdownFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Keep the field in sync when the parent changes the value.
    if (oldWidget.initialValue != widget.initialValue) {
      setValue(widget.initialValue);
    }
  }

  void select(T? newValue) => didChange(newValue);
}

// ── Field + overlay menu ─────────────────────────────────────────────────────

class _AppDropdownField<T> extends StatefulWidget {
  final _AppDropdownFormFieldState<T> state;
  final AppDropdown<T> dropdown;

  const _AppDropdownField({required this.state, required this.dropdown});

  @override
  State<_AppDropdownField<T>> createState() => _AppDropdownFieldState<T>();
}

class _AppDropdownFieldState<T> extends State<_AppDropdownField<T>>
    with SingleTickerProviderStateMixin {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _fieldKey = GlobalKey();
  late final AnimationController _arrowController = AnimationController(
    duration: const Duration(milliseconds: 200),
    vsync: this,
  );
  late final Animation<double> _arrowTurns = Tween<double>(begin: 0, end: 0.5)
      .animate(
          CurvedAnimation(parent: _arrowController, curve: Curves.easeInOut));
  OverlayEntry? _overlayEntry;

  AppDropdown<T> get _dropdown => widget.dropdown;
  bool get _isOpen => _overlayEntry != null;
  bool get _enabled => _dropdown.onChanged != null;
  Color get _accent => _dropdown.accentColor ?? AppColors.teal;

  @override
  void didUpdateWidget(_AppDropdownField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isOpen) return;
    // Refresh (or close) an open menu after this frame — the overlay can't be
    // marked dirty while the field itself is being rebuilt.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_isOpen) return;
      if (_enabled) {
        _overlayEntry!.markNeedsBuild();
      } else {
        _close();
      }
    });
  }

  @override
  void dispose() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    _arrowController.dispose();
    super.dispose();
  }

  void _toggle() => _isOpen ? _close() : _open();

  void _open() {
    if (!_enabled || _dropdown.items.isEmpty) return;
    FocusScope.of(context).unfocus();
    _overlayEntry = OverlayEntry(builder: _buildMenu);
    Overlay.of(context).insert(_overlayEntry!);
    _arrowController.forward();
    setState(() {});
  }

  void _close() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) {
      _arrowController.reverse();
      setState(() {});
    }
  }

  void _select(T? value) {
    _close();
    widget.state.select(value);
    _dropdown.onChanged?.call(value);
  }

  int get _selectedIndex {
    final current = widget.state.value;
    return _dropdown.items.indexWhere((item) => item.value == current);
  }

  Widget _buildMenu(BuildContext overlayContext) {
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached) return const SizedBox.shrink();

    final size = box.size;
    final origin = box.localToGlobal(Offset.zero);
    final media = MediaQuery.of(overlayContext);
    final screenHeight = media.size.height;
    const gap = 4.0;
    final spaceBelow = screenHeight -
        media.viewInsets.bottom -
        media.padding.bottom -
        (origin.dy + size.height) -
        gap -
        8;
    final spaceAbove = origin.dy - media.padding.top - gap - 8;

    const itemHeight = 46.0;
    final desired = (_dropdown.items.length * itemHeight + 8)
        .clamp(0.0, _dropdown.menuMaxHeight ?? 280.0);
    final openUp = spaceBelow < desired && spaceAbove > spaceBelow;
    final maxHeight =
        (openUp ? spaceAbove : spaceBelow).clamp(itemHeight, desired);

    final selectedIndex = _selectedIndex;

    return Stack(
      children: [
        // Barrier: tapping outside only closes the menu.
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _close,
          ),
        ),
        Positioned(
          width: size.width,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            targetAnchor: openUp ? Alignment.topLeft : Alignment.bottomLeft,
            followerAnchor: openUp ? Alignment.bottomLeft : Alignment.topLeft,
            offset: Offset(0, openUp ? -gap : gap),
            child: Material(
              color: Colors.transparent,
              child: Container(
                constraints: BoxConstraints(maxHeight: maxHeight),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    shrinkWrap: true,
                    itemCount: _dropdown.items.length,
                    itemBuilder: (context, index) {
                      final item = _dropdown.items[index];
                      final isSelected = index == selectedIndex;
                      final itemEnabled = item.enabled;
                      return InkWell(
                        onTap: itemEnabled
                            ? () {
                                item.onTap?.call();
                                _select(item.value);
                              }
                            : null,
                        child: Container(
                          constraints:
                              const BoxConstraints(minHeight: itemHeight),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 10),
                          color: isSelected
                              ? _accent.withValues(alpha: 0.1)
                              : Colors.transparent,
                          child: Row(
                            children: [
                              Expanded(
                                child: Opacity(
                                  opacity: itemEnabled ? 1 : 0.45,
                                  child: DefaultTextStyle.merge(
                                    style: AppTextStyles.titleRegular,
                                    overflow: TextOverflow.ellipsis,
                                    child: Align(
                                      alignment: AlignmentDirectional
                                          .centerStart,
                                      child: item.child,
                                    ),
                                  ),
                                ),
                              ),
                              if (isSelected) ...[
                                const SizedBox(width: 8),
                                Icon(Icons.check_circle,
                                    color: _accent, size: 18),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = _selectedIndex;
    final hasSelection = selectedIndex >= 0;

    Widget? selectedChild;
    if (hasSelection) {
      selectedChild = _dropdown.selectedItemBuilder != null
          ? _dropdown.selectedItemBuilder!(context)[selectedIndex]
          : _dropdown.items[selectedIndex].child;
    }

    final decoration = AppDropdown.decoration(
      hint: _dropdown.hint,
      prefixIcon: _dropdown.prefixIcon,
    ).copyWith(
      errorText: widget.state.errorText,
      enabled: _enabled,
      suffixIcon: RotationTransition(
        turns: _arrowTurns,
        child: Icon(
          Icons.expand_more_rounded,
          color: _isOpen ? AppColors.teal : AppColors.textMuted,
          size: 22,
        ),
      ),
    );

    return CompositedTransformTarget(
      link: _layerLink,
      child: GestureDetector(
        key: _fieldKey,
        behavior: HitTestBehavior.opaque,
        onTap: _enabled ? _toggle : null,
        child: InputDecorator(
          decoration: decoration,
          isFocused: _isOpen,
          isEmpty: !hasSelection,
          child: hasSelection
              ? Opacity(
                  opacity: _enabled ? 1 : 0.6,
                  child: DefaultTextStyle.merge(
                    style: AppTextStyles.titleRegular,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: selectedChild!,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
