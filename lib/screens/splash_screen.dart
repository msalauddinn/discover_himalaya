import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import 'onboarding_screen.dart';

/// Splash screen for Discover Himalaya — Misty Highlands theme.
///
/// Displays for exactly 2 seconds then pushes [OnboardingScreen]
/// using a fade-through transition. Cannot be navigated back to.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  // ── 2-second navigation timer ─────────────────────────────────────────────
  Timer? _navTimer;

  // ── Logo emblem ───────────────────────────────────────────────────────────
  late final AnimationController _logoController;
  late final Animation<double> _logoScale;
  late final Animation<double> _logoFade;

  // ── App name ──────────────────────────────────────────────────────────────
  late final AnimationController _titleController;
  late final Animation<double> _titleFade;
  late final Animation<Offset> _titleSlide;

  // ── Tagline ───────────────────────────────────────────────────────────────
  late final AnimationController _taglineController;
  late final Animation<double> _taglineFade;

  // ── Decorative line ───────────────────────────────────────────────────────
  late final AnimationController _lineController;
  late final Animation<double> _lineWidth;

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _runAnimations();
    // Navigate after exactly 2 seconds regardless of animation state.
    _navTimer = Timer(const Duration(seconds: 2), _navigateToOnboarding);
  }

  void _initAnimations() {
    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _logoScale = Tween<double>(begin: 0.60, end: 1.0).animate(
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
      duration: const Duration(milliseconds: 700),
    );
    _titleFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeOut),
    );
    _titleSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _titleController, curve: Curves.easeOut),
    );

    _taglineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _taglineFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _taglineController, curve: Curves.easeIn),
    );

    _lineController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _lineWidth = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _lineController, curve: Curves.easeOut),
    );
  }

  Future<void> _runAnimations() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    if (!mounted) return;
    await _logoController.forward();
    if (!mounted) return;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;
    await _titleController.forward();
    if (!mounted) return;
    _lineController.forward();
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    await _taglineController.forward();
  }

  void _navigateToOnboarding() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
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
          // ── Subtle radial glow ──────────────────────────────────────────
          Positioned.fill(
            child: Center(
              child: Container(
                width: size.width * 0.75,
                height: size.width * 0.75,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.himalayanGreen.withValues(alpha: 0.14),
                      AppColors.deepForest.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 1.0],
                  ),
                ),
              ),
            ),
          ),

          // ── Main content ────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                const Spacer(flex: 3),

                // Logo emblem
                FadeTransition(
                  opacity: _logoFade,
                  child: ScaleTransition(
                    scale: _logoScale,
                    child: _MistEmblem(size: size.width * 0.38),
                  ),
                ),

                SizedBox(height: size.height * 0.048),

                // App name
                FadeTransition(
                  opacity: _titleFade,
                  child: SlideTransition(
                    position: _titleSlide,
                    child: const _AppName(),
                  ),
                ),

                SizedBox(height: size.height * 0.016),

                // Decorative expanding line
                AnimatedBuilder(
                  animation: _lineWidth,
                  builder: (_, _) => Center(
                    child: Container(
                      width: size.width * 0.28 * _lineWidth.value,
                      height: 1.5,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.himalayanGreen.withValues(alpha: 0.0),
                            AppColors.mistySage,
                            AppColors.himalayanGreen.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: size.height * 0.018),

                // Tagline
                FadeTransition(
                  opacity: _taglineFade,
                  child: const _Tagline(),
                ),

                const Spacer(flex: 4),

                // Bottom branding strip
                FadeTransition(
                  opacity: _taglineFade,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 32),
                    child: Text(
                      'DARJEELING · NORTH BENGAL',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.mountainMist.withValues(alpha: 0.55),
                        letterSpacing: 2.5,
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

// ════════════════════════════════════════════════════════════════════════════
// SUB-WIDGETS
// ════════════════════════════════════════════════════════════════════════════

class _MistEmblem extends StatelessWidget {
  final double size;
  const _MistEmblem({required this.size});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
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

    final circlePaint = Paint()
      ..color = AppColors.himalayanGreen.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(cx, h / 2), w / 2 - 2, circlePaint);

    final bgPaint = Paint()
      ..color = AppColors.mountainPine.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, h / 2), w / 2 - 2, bgPaint);

    final backMtnPaint = Paint()
      ..color = AppColors.himalayanGreen.withValues(alpha: 0.30)
      ..style = PaintingStyle.fill;
    final backPath = Path()
      ..moveTo(cx * 0.10, h * 0.72)
      ..lineTo(cx * 0.60, h * 0.28)
      ..lineTo(cx * 1.10, h * 0.50)
      ..lineTo(w * 0.95, h * 0.72)
      ..close();
    canvas.drawPath(backPath, backMtnPaint);

    final frontMtnPaint = Paint()
      ..color = AppColors.himalayanGreen.withValues(alpha: 0.80)
      ..style = PaintingStyle.fill;
    final frontPath = Path()
      ..moveTo(cx * 0.30, h * 0.72)
      ..lineTo(cx, h * 0.24)
      ..lineTo(cx * 1.70, h * 0.72)
      ..close();
    canvas.drawPath(frontPath, frontMtnPaint);

    final snowPaint = Paint()
      ..color = AppColors.fogWhite.withValues(alpha: 0.88)
      ..style = PaintingStyle.fill;
    final snowPath = Path()
      ..moveTo(cx, h * 0.24)
      ..lineTo(cx * 0.82, h * 0.40)
      ..lineTo(cx * 1.18, h * 0.40)
      ..close();
    canvas.drawPath(snowPath, snowPaint);

    final mistPaint = Paint()
      ..color = AppColors.mistySage.withValues(alpha: 0.45)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(cx * 0.25, h * 0.72),
      Offset(w * 0.75, h * 0.72),
      mistPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AppName extends StatelessWidget {
  const _AppName();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Text(
          'DISCOVER',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: AppColors.fogWhite,
            letterSpacing: 7,
            height: 1.1,
          ),
        ),
        Text(
          'HIMALAYA',
          style: TextStyle(
            fontFamily: 'Plus Jakarta Sans',
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: AppColors.himalayanGreen,
            letterSpacing: 7,
            height: 1.1,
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
      style: TextStyle(
        fontFamily: 'Plus Jakarta Sans',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.mistySage.withValues(alpha: 0.80),
        letterSpacing: 3.0,
      ),
    );
  }
}
