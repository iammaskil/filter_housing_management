import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../common/widgets/app_button.dart';
import '../../../common/widgets/app_text_form_field.dart';
import '../../../common/colors.dart';
import '../../../common/theme/text_style.dart';
import '../../../common/widgets/loading_widget.dart';
import '../../../utils/utils.dart';
import '../controller/auth_controller.dart';
import '../state/auth_state.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  final TextEditingController _phoneNumberController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final _formkey = GlobalKey<FormState>();
  late final AnimationController _hubPulseController;

  @override
  void initState() {
    super.initState();
    _hubPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _phoneNumberController.dispose();
    _passwordController.dispose();
    _hubPulseController.dispose();
    super.dispose();
  }

  void _submitLogin() {
    closeKeyboard(context);
    if (_formkey.currentState!.validate()) {
      ref.read(authControllerProvider.notifier).authenticate(
            context: context,
            phoneNumber: _phoneNumberController.text,
            password: _passwordController.text,
            ref: ref,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Stack(
          children: [
            // Seamless overscroll backing: teal on top, white below
            Positioned.fill(
              child: Column(
                children: [
                  Expanded(
                    child: Container(color: const Color(0xFF177E78)),
                  ),
                  Expanded(child: Container(color: Colors.white)),
                ],
              ),
            ),
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeroHeader(context),
                          Expanded(
                            child: Container(
                              color: Colors.white,
                              child: Center(
                                child: ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 480),
                                  child: Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 4, 24, 28),
                                    child: Form(
                                      key: _formkey,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            'Welcome !',
                                            style: AppTextStyles.titleRegular
                                                .copyWith(
                                              fontSize: 22.rf,
                                              height: 1.2,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Sign in to access your residence, bills, and estate services',
                                            style: AppTextStyles.subtitleRegular
                                                .copyWith(
                                              fontSize: 12.rf,
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          AppTextFormField(
                                            title: 'Phone number',
                                            hint: 'Enter your phone number',
                                            controller: _phoneNumberController,
                                            keyboardType: TextInputType.number,
                                            textInputAction:
                                                TextInputAction.next,
                                            prefixIcon: Icon(
                                              Icons.phone_outlined,
                                              size: 19.rf,
                                              color: AppColors.textSecondary,
                                            ),
                                            inputFormatters: [
                                              FilteringTextInputFormatter
                                                  .digitsOnly,
                                            ],
                                            validator: (value) {
                                              if (value == null ||
                                                  value.length < 10) {
                                                return 'Enter a valid number';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 16),
                                          AppTextFormField(
                                            title: 'Password',
                                            hint: 'Enter your password',
                                            controller: _passwordController,
                                            obscureText: true,
                                            textInputAction:
                                                TextInputAction.done,
                                            onFieldSubmitted: (_) =>
                                                _submitLogin(),
                                            prefixIcon: Icon(
                                              Icons.lock_outline_rounded,
                                              size: 19.rf,
                                              color: AppColors.textSecondary,
                                            ),
                                            validator: (value) {
                                              if (value == null ||
                                                  value.isEmpty) {
                                                return 'Password can not be empty';
                                              }
                                              return null;
                                            },
                                          ),
                                          const SizedBox(height: 14),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: InkWell(
                                              onTap: () {
                                                context.push('/forgetPassword');
                                              },
                                              child: Text(
                                                'Forgot password?',
                                                style: AppTextStyles
                                                    .subtitleRegular
                                                    .copyWith(
                                                  color: AppColors.primary,
                                                  decoration:
                                                      TextDecoration.underline,
                                                  decorationColor:
                                                      AppColors.primary,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 28),
                                          AppButton.solid(
                                            text: 'Login',
                                            borderRadius: 14,
                                            isLoading: authState.loadingState ==
                                                AuthLoadingState.loading,
                                            onPressed: _submitLogin,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            if (authState.loadingState == AuthLoadingState.loading)
              const LoadingWidget(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroHeader(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFF177E78),
            AppColors.primary,
            const Color(0xFF7CD9D3),
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
      ),
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final centerX = constraints.maxWidth / 2;
                final baseY = constraints.maxHeight - 14;
                final p1 = Offset(centerX - 111, baseY - 84);
                final p2 = Offset(centerX + 2, baseY - 110);
                final p3 = Offset(centerX + 115, baseY - 72);

                return Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _HousingSkylinePainter(
                          p1: p1,
                          p2: p2,
                          p3: p3,
                        ),
                      ),
                    ),
                    _buildDropPointIcon(p1, 22, phaseOffset: 0.0),
                    _buildDropPointIcon(p2, 26, phaseOffset: 0.35),
                    _buildDropPointIcon(p3, 20, phaseOffset: 0.7),
                  ],
                );
              },
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Padding(
                padding: EdgeInsets.fromLTRB(24, topPadding + 22, 24, 168),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'FilterOS for Residents.\nSmart living in one place.',
                    style: AppTextStyles.titleRegular.copyWith(
                      color: Colors.white,
                      fontSize: 22.5.rf,
                      fontWeight: FontWeight.w700,
                      height: 1.18,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 28,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A3D3A).withValues(alpha: 0.14),
                    blurRadius: 20,
                    offset: const Offset(0, -6),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropPointIcon(
    Offset center,
    double iconSize, {
    double phaseOffset = 0.0,
  }) {
    return Positioned(
      left: center.dx - iconSize / 2,
      top: center.dy - iconSize / 2,
      width: iconSize,
      height: iconSize,
      child: AnimatedBuilder(
        animation: _hubPulseController,
        builder: (context, child) {
          final wave = math.sin(
            (_hubPulseController.value + phaseOffset) * math.pi,
          );
          final scale = 0.92 + (0.14 * wave.abs());
          return Transform.scale(scale: scale, child: child);
        },
        child: Image.asset(
          'assets/images/app_logo_transparent.png',
          width: iconSize,
          height: iconSize,
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}

class _HousingSkylinePainter extends CustomPainter {
  final Offset p1;
  final Offset p2;
  final Offset p3;

  const _HousingSkylinePainter({
    required this.p1,
    required this.p2,
    required this.p3,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final baseY = size.height - 14;

    // Subtle upper-right radial sky glow
    final skyGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, -0.55),
        radius: 0.85,
        colors: [
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, skyGlow);

    // Background silhouette skyline with taller towers and subtle windows
    final silhouettePaint = Paint()
      ..color = const Color(0xFF156661).withValues(alpha: 0.34);
    final silhouetteWindowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.15);

    final backBuildings = [
      (dx: -214.0, w: 54.0, h: 92.0, cols: 2, rows: 3),
      (dx: -170.0, w: 66.0, h: 118.0, cols: 2, rows: 4),
      (dx: -84.0, w: 62.0, h: 126.0, cols: 2, rows: 4),
      (dx: 26.0, w: 68.0, h: 120.0, cols: 2, rows: 4),
      (dx: 102.0, w: 60.0, h: 104.0, cols: 2, rows: 3),
      (dx: 158.0, w: 58.0, h: 86.0, cols: 2, rows: 3),
    ];

    for (final b in backBuildings) {
      final left = centerX + b.dx;
      final top = baseY - b.h;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(left, top, b.w, b.h),
          topLeft: const Radius.circular(7),
          topRight: const Radius.circular(7),
        ),
        silhouettePaint,
      );

      const winSize = 7.0;
      final colGap = (b.w - (b.cols * winSize)) / (b.cols + 1);
      for (int r = 0; r < b.rows; r++) {
        final wy = top + 14 + (r * 16);
        if (wy + winSize > baseY - 12) break;
        for (int c = 0; c < b.cols; c++) {
          final wx = left + colGap + (c * (winSize + colGap));
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(wx, wy, winSize, winSize),
              const Radius.circular(1.8),
            ),
            silhouetteWindowPaint,
          );
        }
      }
    }

    final leftColor = Paint()..color = const Color(0xFF1E7E78);
    final centerColor = Paint()..color = const Color(0xFF115551);
    final rightColor = Paint()..color = const Color(0xFF238A83);
    final windowPaint = Paint()..color = Colors.white.withValues(alpha: 0.52);

    // Three stylized estate buildings matching the skyline
    final leftRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(centerX - 154, baseY - 64, 86, 64),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );
    final centerRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(centerX - 52, baseY - 88, 108, 88),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );
    final rightRect = RRect.fromRectAndCorners(
      Rect.fromLTWH(centerX + 74, baseY - 52, 82, 52),
      topLeft: const Radius.circular(8),
      topRight: const Radius.circular(8),
    );

    canvas.drawRRect(leftRect, leftColor);
    canvas.drawRRect(centerRect, centerColor);
    canvas.drawRRect(rightRect, rightColor);

    // Windows on left building
    _drawWindow(canvas, centerX - 134, baseY - 48, windowPaint);
    _drawWindow(canvas, centerX - 102, baseY - 48, windowPaint);
    _drawWindow(canvas, centerX - 134, baseY - 28, windowPaint);

    // Windows on center building (3 cols x 2 rows)
    for (final dx in [-33.0, -5.0, 23.0]) {
      _drawWindow(canvas, centerX + dx, baseY - 70, windowPaint);
      _drawWindow(canvas, centerX + dx, baseY - 48, windowPaint);
    }

    // Windows on right building
    _drawWindow(canvas, centerX + 94, baseY - 36, windowPaint);
    _drawWindow(canvas, centerX + 124, baseY - 36, windowPaint);

    // Dotted connecting arcs between the Filter icon drop points
    _drawDottedArc(canvas, p1, p2, 26);
    _drawDottedArc(canvas, p2, p3, 22);
  }

  void _drawWindow(Canvas canvas, double x, double y, Paint paint) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, 10, 10),
        const Radius.circular(2.5),
      ),
      paint,
    );
  }

  void _drawDottedArc(Canvas canvas, Offset start, Offset end, double lift) {
    final control = Offset(
      (start.dx + end.dx) / 2,
      math.min(start.dy, end.dy) - lift,
    );
    final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.48);
    const steps = 14;
    for (int i = 1; i < steps; i++) {
      final t = i / steps;
      final inv = 1 - t;
      final x = inv * inv * start.dx +
          2 * inv * t * control.dx +
          t * t * end.dx;
      final y = inv * inv * start.dy +
          2 * inv * t * control.dy +
          t * t * end.dy;
      final pt = Offset(x, y);
      if ((pt - start).distance < 18 || (pt - end).distance < 18) {
        continue;
      }
      canvas.drawCircle(pt, 1.6, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HousingSkylinePainter oldDelegate) =>
      oldDelegate.p1 != p1 || oldDelegate.p2 != p2 || oldDelegate.p3 != p3;
}
