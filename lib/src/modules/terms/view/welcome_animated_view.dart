import 'package:filter_housing_management_app/src/common/assets.dart';
import 'package:filter_housing_management_app/src/common/colors.dart';
import 'package:filter_housing_management_app/src/common/theme/text_style.dart';
import 'package:filter_housing_management_app/src/common/utils/responsive_font.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Premium responsive welcome experience for FILTER.
class WelcomeAnimatedView extends StatefulWidget {
  final VoidCallback onContinue;
  final String userName;

  const WelcomeAnimatedView({
    super.key,
    required this.onContinue,
    required this.userName,
  });

  @override
  State<WelcomeAnimatedView> createState() => _WelcomeAnimatedViewState();
}

class _WelcomeAnimatedViewState extends State<WelcomeAnimatedView>
    with TickerProviderStateMixin {
  // ── Main entrance timeline ───────────────────────────────────────────
  late final AnimationController _main;

  // ── Looping ambient animations ───────────────────────────────────────
  late final AnimationController _glow; // slow pulse on background rings
  late final AnimationController _float; // icon gentle float

  // ── Entrance curves ──────────────────────────────────────────────────
  late final Animation<double> _ringExpand;
  late final Animation<double> _ringFade;

  late final Animation<double> _iconScale;
  late final Animation<double> _iconSlide;

  late final Animation<double> _chip0;
  late final Animation<double> _chip1;
  late final Animation<double> _chip2;

  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _subtitleFade;
  late final Animation<Offset> _subtitleSlide;

  late final Animation<double> _dividerWidth;

  late final Animation<double> _btnScale;
  late final Animation<double> _btnFade;

  late final Animation<double> _hintFade;

  // ── Ambient curves ───────────────────────────────────────────────────
  late final Animation<double> _glowPulse;
  late final Animation<double> _floatOffset;

  @override
  void initState() {
    super.initState();

    // ── Controllers ────────────────────────────────────────────────────
    _main = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _glow = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    _float = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);

    // ── Phase 1: Rings ────────────────────────────────────────────────
    _ringExpand = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.0, 0.45, curve: Curves.easeOutCubic),
    );
    _ringFade = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _main,
        curve: const Interval(0.25, 0.55, curve: Curves.easeIn),
      ),
    );

    // ── Phase 2: Icon ─────────────────────────────────────────────────
    _iconScale = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.10, 0.50, curve: Curves.elasticOut),
    );
    _iconSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _main,
        curve: const Interval(0.10, 0.45, curve: Curves.easeOutCubic),
      ),
    );

    // ── Phase 3: Feature chips ────────────────────────────────────────
    _chip0 = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.35, 0.55, curve: Curves.easeOutBack),
    );
    _chip1 = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.40, 0.60, curve: Curves.easeOutBack),
    );
    _chip2 = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.45, 0.65, curve: Curves.easeOutBack),
    );

    // ── Phase 4: Title & subtitle ─────────────────────────────────────
    _titleFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.50, 0.70, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(_titleFade);

    _subtitleFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.58, 0.78, curve: Curves.easeOut),
    );
    _subtitleSlide = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(_subtitleFade);

    // ── Phase 5: Divider & button ─────────────────────────────────────
    _dividerWidth = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.70, 0.85, curve: Curves.easeOutCubic),
    );

    _btnScale = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.75, 0.92, curve: Curves.easeOutBack),
    );
    _btnFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.75, 0.90, curve: Curves.easeOut),
    );

    // ── Phase 6: Hint ─────────────────────────────────────────────────
    _hintFade = CurvedAnimation(
      parent: _main,
      curve: const Interval(0.88, 1.0, curve: Curves.easeOut),
    );

    // ── Ambient ───────────────────────────────────────────────────────
    _glowPulse = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _glow, curve: Curves.easeInOut),
    );
    _floatOffset = Tween<double>(begin: -4.0, end: 4.0).animate(
      CurvedAnimation(parent: _float, curve: Curves.easeInOut),
    );

    _main.forward();
  }

  @override
  void dispose() {
    _main.dispose();
    _glow.dispose();
    _float.dispose();
    super.dispose();
  }

  // ── Feature chip data ──────────────────────────────────────────────
  static const _features = [
    (icon: Icons.shield_outlined, label: 'Smart Access'),
    (icon: Icons.bolt_rounded, label: 'Instant Alerts'),
    (icon: Icons.domain_rounded, label: 'Estate Hub'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bgBase,
      body: AnimatedBuilder(
        animation: Listenable.merge([_main, _glow, _float]),
        builder: (context, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      maxWidth: 540,
                    ),
                    child: IntrinsicHeight(
                      child: SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                children: [
                                  const SizedBox(height: 24),

                                  // ── Ripple rings + logo ──────────────────────────
                                  _buildLogoSection(),

                                  const SizedBox(height: 20),

                                  // ── Feature chips ────────────────────────────────
                                  _buildFeatureChips(),

                                  const SizedBox(height: 24),

                                  // ── Title ────────────────────────────────────────
                                  SlideTransition(
                                    position: _titleSlide,
                                    child: FadeTransition(
                                      opacity: _titleFade,
                                      child: Text(
                                        widget.userName.isNotEmpty
                                            ? 'Welcome, ${widget.userName}!'
                                            : 'Welcome to FILTER',
                                        style: AppTextStyles.onboardingTitle.copyWith(
                                          fontSize: 24.rf,
                                          color: AppColors.navy,
                                          fontWeight: FontWeight.w800,
                                          height: 1.2,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  // ── Subtitle ─────────────────────────────────────
                                  SlideTransition(
                                    position: _subtitleSlide,
                                    child: FadeTransition(
                                      opacity: _subtitleFade,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(
                                          'Experience intelligent access control, instant emergency alerts, and unified estate management — all in one seamless place.',
                                          style: AppTextStyles.estateInfoCardText.copyWith(
                                            fontSize: 13.rf,
                                            color: AppColors.textSecondary,
                                            height: 1.45,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const Spacer(),

                              Column(
                                children: [
                                  const SizedBox(height: 16),

                                  // ── Animated divider ─────────────────────────────
                                  Align(
                                    alignment: Alignment.center,
                                    child: Container(
                                      height: 1,
                                      width: (constraints.maxWidth.clamp(280.0, 500.0) - 48) *
                                          _dividerWidth.value,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            AppColors.border.withValues(alpha: 0.0),
                                            AppColors.border,
                                            AppColors.border.withValues(alpha: 0.0),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 20),

                                  // ── CTA Button ───────────────────────────────────
                                  FadeTransition(
                                    opacity: _btnFade,
                                    child: ScaleTransition(
                                      scale: _btnScale,
                                      child: SizedBox(
                                        width: double.infinity,
                                        height: 54,
                                        child: ElevatedButton(
                                          onPressed: _main.value >= 0.75
                                              ? widget.onContinue
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.primary,
                                            foregroundColor: Colors.white,
                                            elevation: 0,
                                            shadowColor: Colors.transparent,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                'Get Started',
                                                style: GoogleFonts.poppins(
                                                  fontSize: 15.rf,
                                                  fontWeight: FontWeight.w700,
                                                  color: Colors.white,
                                                  letterSpacing: 0.3,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Container(
                                                padding: const EdgeInsets.all(5),
                                                decoration: BoxDecoration(
                                                  color: Colors.white.withValues(alpha: 0.22),
                                                  borderRadius: BorderRadius.circular(8),
                                                ),
                                                child: const Icon(
                                                  Icons.arrow_forward_rounded,
                                                  color: Colors.white,
                                                  size: 16,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 12),

                                  // ── Terms hint ────────────────────────────────────
                                  FadeTransition(
                                    opacity: _hintFade,
                                    child: Text(
                                      'A quick review of our Terms & Privacy Policy is next',
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 11.rf,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 20),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Logo section: concentric ripple rings + floating app icon
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildLogoSection() {
    const logoSize = 100.0;
    const ringArea = 200.0;

    return SizedBox(
      width: ringArea,
      height: ringArea,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ── Three concentric ripple rings ─────────────────────────
          for (int i = 0; i < 3; i++) _buildRippleRing(ringArea, i),

          // ── Floating logo ────────────────────────────────────────
          Transform.translate(
            offset: Offset(0, _floatOffset.value + _iconSlide.value),
            child: Transform.scale(
              scale: _iconScale.value.clamp(0.0, 1.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Image.asset(
                  AppAssets.appLogo,
                  width: logoSize,
                  height: logoSize,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: logoSize,
                    height: logoSize,
                    color: AppColors.primary,
                    child: Icon(
                      Icons.shield_rounded,
                      size: logoSize * 0.5,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRippleRing(double area, int index) {
    final delay = index * 0.08;
    final progress = (_ringExpand.value - delay).clamp(0.0, 1.0);
    final baseSize = area * (0.45 + index * 0.18);
    final currentSize = baseSize + (progress * area * 0.12);
    final opacity = (_ringFade.value * (1.0 - index * 0.25)).clamp(0.0, 1.0);

    return Opacity(
      opacity: opacity * _glowPulse.value,
      child: Container(
        width: currentSize,
        height: currentSize,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: index == 0
                ? AppColors.primary
                : AppColors.primary.withValues(alpha: 0.4 - index * 0.12),
            width: 1.5 - index * 0.3,
          ),
        ),
      ),
    );
  }

  // ══════════════════════════════════════════════════════════════════════
  //  Feature chips row
  // ══════════════════════════════════════════════════════════════════════
  Widget _buildFeatureChips() {
    final chips = [_chip0, _chip1, _chip2];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: List.generate(_features.length, (i) {
        final f = _features[i];
        final anim = chips[i];
        return Transform.translate(
          offset: Offset(0, 20 * (1 - anim.value)),
          child: Opacity(
            opacity: anim.value.clamp(0.0, 1.0),
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(f.icon, size: 14, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Text(
                    f.label,
                    style: GoogleFonts.poppins(
                      fontSize: 10.5.rf,
                      fontWeight: FontWeight.w600,
                      color: AppColors.navy,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }
}
