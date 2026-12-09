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
    with SingleTickerProviderStateMixin {
  Timer? _navTimer;

  late final AnimationController _entranceController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;
  late final Animation<double> _taglineFade;
  late final Animation<double> _lineWidth;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _entranceController.forward();
    _navTimer = Timer(const Duration(seconds: 2), _navigateToOnboarding);
  }

  void _initAnimations() {
    // Synchronize the entire staggered entrance on a single 1.2s timeline so
    // the crest is visible on frame 1 and all text reaches 1.0 opacity cleanly
    // well before the 2-second transition to OnboardingScreen.
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _logoScale = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.50, curve: Curves.easeOutBack),
      ),
    );
    _logoFade = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
      ),
    );

    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.18, 0.62, curve: Curves.easeOut),
      ),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.20),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.18, 0.62, curve: Curves.easeOut),
      ),
    );

    _lineWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.40, 0.78, curve: Curves.easeOut),
      ),
    );

    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.48, 0.90, curve: Curves.easeOut),
      ),
    );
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
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final crestSize = (size.width * 0.36)
        .clamp(112.0, (size.height * 0.22).clamp(112.0, 168.0));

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
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                      minWidth: constraints.maxWidth,
                    ),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            const Spacer(flex: 3),

                            // Glowing mountain crest emblem
                            FadeTransition(
                              opacity: _logoFade,
                              child: ScaleTransition(
                                scale: _logoScale,
                                child: _QuestCrestEmblem(size: crestSize),
                              ),
                            ),

                            SizedBox(height: (size.height * 0.045).clamp(18.0, 40.0)),

                            // App name
                            FadeTransition(
                              opacity: _titleFade,
                              child: SlideTransition(
                                position: _titleSlide,
                                child: const _AppName(),
                              ),
                            ),

                            SizedBox(height: (size.height * 0.018).clamp(10.0, 20.0)),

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
                                        AppColors.himalayanGreen
                                            .withValues(alpha: 0.0),
                                        AppColors.mistySage,
                                        AppColors.goldenSun,
                                        AppColors.himalayanGreen
                                            .withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            SizedBox(height: (size.height * 0.02).clamp(12.0, 22.0)),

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
                                padding: const EdgeInsets.only(bottom: 28, top: 16),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.mountainPine
                                        .withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.mountainMist
                                          .withValues(alpha: 0.38),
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
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            'DARJEELING · NORTH BENGAL',
                                            maxLines: 1,
                                            softWrap: false,
                                            style: AppTypography.smallLabel
                                                .copyWith(
                                              fontSize: 11,
                                              color: AppColors.fogWhite
                                                  .withValues(alpha: 0.90),
                                              letterSpacing: 1.8,
                                            ),
                                          ),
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
                    ),
                  ),
                );
              },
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
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Column(
        children: [
          Text(
            'DISCOVER',
            maxLines: 1,
            softWrap: false,
            style: AppTypography.heroHeading.copyWith(
              fontSize: 30,
              letterSpacing: 7,
              height: 1.15,
              color: AppColors.fogWhite,
            ),
          ),
          Text(
            'HIMALAYA',
            maxLines: 1,
            softWrap: false,
            style: AppTypography.heroHeading.copyWith(
              fontSize: 30,
              letterSpacing: 7,
              height: 1.15,
              color: AppColors.himalayanGreen,
            ),
          ),
        ],
      ),
    );
  }
}

class _Tagline extends StatelessWidget {
  const _Tagline();

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        'EXPLORE  ·  SOLVE  ·  DISCOVER',
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        style: AppTypography.smallLabel.copyWith(
          fontSize: 11,
          color: AppColors.mistySage,
          letterSpacing: 2.6,
          height: 1.25,
        ),
      ),
    );
  }
}
