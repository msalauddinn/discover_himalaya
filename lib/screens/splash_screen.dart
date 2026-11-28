import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'onboarding_screen.dart';

/// Splash screen for Discover Himalaya.
///
/// Displays for 2 seconds with a modern gamified expedition entrance,
/// then smoothly fades into [OnboardingScreen].
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  Timer? _navTimer;

  late final AnimationController _logoController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;

  late final AnimationController _titleController;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  late final AnimationController _taglineController;
  late final Animation<double> _taglineFade;

  late final AnimationController _lineController;
  late final Animation<double> _lineWidth;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _runAnimations();
    _navTimer = Timer(const Duration(seconds: 2), _navigateToOnboarding);
  }

  void _initAnimations() {
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _logoScale = Tween<double>(begin: 0.65, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack),
    );
    _logoFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _logoController,
        curve: const Interval(0.0, 0.7, curve: Curves.easeIn),
      ),
    );

    _titleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.22),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeOut),
    );

    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 550),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _taglineController, curve: Curves.easeIn),
    );

    _lineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _lineWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _lineController, curve: Curves.easeOut),
    );
  }

  Future<void> _runAnimations() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    await _logoController.forward();
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!mounted) return;
    await _titleController.forward();
    if (!mounted) return;
    _lineController.forward();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!mounted) return;
    await _taglineController.forward();
  }

  void _navigateToOnboarding() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 550),
        pageBuilder: (_, _, _) => const OnboardingScreen(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeIn,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _navTimer?.cancel();
    _logoController.dispose();
    _titleController.dispose();
    _taglineController.dispose();
    _lineController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);

    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: Stack(
        children: [
          // Top-center emerald & cyan atmospheric aura
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.25),
                  radius: 0.95,
                  colors: [
                    AppColors.himalayanGreen.withValues(alpha: 0.16),
                    AppColors.arcaneViolet.withValues(alpha: 0.05),
                    AppColors.deepForest,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),

                // Glowing mountain crest emblem
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: _QuestCrestEmblem(
                      size: (size.width * 0.36).clamp(124.0, 168.0),
                    ),
                  ),
                ),

                SizedBox(height: size.height * 0.045),

                // App name
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: const _AppName(),
                  ),
                ),

                SizedBox(height: size.height * 0.018),

                // Glowing divider bar
                AnimatedBuilder(
                  animation: _lineWidth,
                  builder: (_, _) => Center(
                    child: Container(
                      width: size.width * 0.32 * _lineWidth.value,
                      height: 2,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        gradient: LinearGradient(
                          colors: [
                            AppColors.himalayanGreen.withValues(alpha: 0.0),
                            AppColors.mistySage,
                            AppColors.goldenSun,
                            AppColors.himalayanGreen.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: size.height * 0.02),

                // Tagline
                FadeTransition(
                  opacity: _taglineFade,
                  child: const _Tagline(),
                ),

                const Spacer(flex: 4),

                // Subtle HUD quest boot footer
                FadeTransition(
                  opacity: _taglineFade,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.mountainPine.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.mountainMist.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: AppColors.himalayanGreen,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'DARJEELING · NORTH BENGAL',
                            style: AppTypography.smallLabel.copyWith(
                              fontSize: 10,
                              color: AppColors.cloudGrey,
                              letterSpacing: 2.0,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestCrestEmblem extends StatelessWidget {
  final double size;

  const _QuestCrestEmblem({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.28),
            blurRadius: 34,
            spreadRadius: 2,
          ),
        ],
      ),
      child: CustomPaint(painter: _EmblemPainter()),
    );
  }
}

class _EmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h / 2;

    // Dark elevated core circle
    final bgPaint = Paint()
      ..color = AppColors.mountainPine
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), w / 2 - 4, bgPaint);

    // Outer quest ring
    final ringPaint = Paint()
      ..color = AppColors.himalayanGreen.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(Offset(cx, cy), w / 2 - 4, ringPaint);

    // Inner subtle HUD ring
    final innerRing = Paint()
      ..color = AppColors.mistySage.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(Offset(cx, cy), w / 2 - 12, innerRing);

    // Back ridge
    final backMtnPaint = Paint()
      ..color = AppColors.mistySage.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(cx * 0.20, h * 0.72)
      ..lineTo(cx * 0.65, h * 0.34)
      ..lineTo(cx * 1.12, h * 0.54)
      ..lineTo(w * 0.86, h * 0.72)
      ..close();
    canvas.drawPath(backPath, backMtnPaint);

    // Primary Himalayan summit
    final frontMtnPaint = Paint()
      ..color = AppColors.himalayanGreen
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(cx * 0.32, h * 0.72)
      ..lineTo(cx, h * 0.24)
      ..lineTo(cx * 1.68, h * 0.72)
      ..close();
    canvas.drawPath(frontPath, frontMtnPaint);

    // Snow cap
    final snowPaint = Paint()
      ..color = AppColors.fogWhite
      ..style = PaintingStyle.fill;
    final snowPath = Path()
      ..moveTo(cx, h * 0.24)
      ..lineTo(cx * 0.81, h * 0.41)
      ..lineTo(cx, h * 0.37)
      ..lineTo(cx * 1.19, h * 0.41)
      ..close();
    canvas.drawPath(snowPath, snowPaint);

    // Golden North Star accent above summit
    final starPaint = Paint()
      ..color = AppColors.goldenSun
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, h * 0.16), 3.0, starPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AppName extends StatelessWidget {
  const _AppName();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          'DISCOVER',
          style: AppTypography.heroHeading.copyWith(
            fontSize: 30,
            letterSpacing: 7,
            height: 1.15,
            color: AppColors.fogWhite,
          ),
        ),
        Text(
          'HIMALAYA',
          style: AppTypography.heroHeading.copyWith(
            fontSize: 30,
            letterSpacing: 7,
            height: 1.15,
            color: AppColors.himalayanGreen,
          ),
        ),
      ],
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) {
    return Text(
      'EXPLORE  ·  SOLVE  ·  DISCOVER',
      style: AppTypography.smallLabel.copyWith(
        fontSize: 11,
        color: AppColors.mistySage,
        letterSpacing: 3.0,
      ),
    );
  }
}
