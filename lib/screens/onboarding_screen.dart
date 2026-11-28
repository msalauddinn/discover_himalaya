import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import 'player_dashboard.dart';

/// Three-page onboarding screen for Discover Himalaya.
/// Pages: EXPLORE → SOLVE → DISCOVER
/// Preserves full immersive display (no system UI).
class OnboardingScreen extends StatefulWidget {
  /// Called when the user taps BEGIN YOUR ADVENTURE on the final page.
  /// Pass a callback here to navigate to the first real screen.
  final VoidCallback? onComplete;

  const OnboardingScreen({super.key, this.onComplete});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  static const int _totalPages = 3;

  // Per-page content
  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      keyword: 'EXPLORE',
      headline: 'Venture into\nthe Mist',
      body:
          'Journey through mist-shrouded Himalayan trails, hidden tea gardens and ancient forest paths that few have ever walked.',
      iconPath: Icons.terrain,
      accentColor: AppColors.himalayanGreen,
    ),
    _OnboardingPageData(
      keyword: 'SOLVE',
      headline: 'Uncover\nthe Secrets',
      body:
          'Decode riddles carved into moss-covered stones, solve location-based puzzles and reveal the mysteries of the highlands.',
      iconPath: Icons.psychology_outlined,
      accentColor: AppColors.goldenSun,
    ),
    _OnboardingPageData(
      keyword: 'DISCOVER',
      headline: 'Claim\nYour Glory',
      body:
          'Earn XP, unlock achievements and discover the legendary landmarks of Darjeeling and North Bengal at your own pace.',
      iconPath: Icons.emoji_events_outlined,
      accentColor: AppColors.mistySage,
    ),
  ];

  // Animation controllers for page entrance
  late AnimationController _pageAnimController;
  late Animation<double> _pageFade;
  late Animation<Offset> _pageSlide;

  @override
  void initState() {
    super.initState();
    _setupPageAnimation();
    _playEntrance();
  }

  void _setupPageAnimation() {
    _pageAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pageFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pageAnimController, curve: Curves.easeOut),
    );
    _pageSlide = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _pageAnimController, curve: Curves.easeOut),
    );
  }

  void _playEntrance() {
    _pageAnimController.forward(from: 0);
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeInOut,
    );
  }

  void _onSkip() => _goToPage(_totalPages - 1);

  void _onNext() {
    if (_currentPage < _totalPages - 1) {
      _goToPage(_currentPage + 1);
    } else {
      _onBeginAdventure();
    }
  }

  void _onBeginAdventure() {
    if (widget.onComplete != null) {
      widget.onComplete!.call();
      return;
    }

    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (_, _, _) => const PlayerDashboard(),
        transitionsBuilder: (_, animation, _, child) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pageAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final page = _pages[_currentPage];

    return Scaffold(
      backgroundColor: AppColors.deepForest,
      body: Stack(
        children: [
          // ── Ambient background glow per page ──────────────────────────
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 0.9,
                colors: [
                  page.accentColor.withValues(alpha: 0.08),
                  AppColors.deepForest,
                ],
              ),
            ),
          ),

          // ── Full-screen PageView ───────────────────────────────────────
          PageView.builder(
            controller: _pageController,
            itemCount: _totalPages,
            onPageChanged: (index) {
              setState(() => _currentPage = index);
              _pageAnimController.forward(from: 0);
            },
            itemBuilder: (context, index) {
              return _OnboardingPage(
                data: _pages[index],
                screenSize: size,
                fade: _pageFade,
                slide: _pageSlide,
              );
            },
          ),

          // ── Bottom overlay: indicators + buttons ──────────────────────
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 28, 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Page indicators
                    _PageIndicator(
                      total: _totalPages,
                      current: _currentPage,
                    ),

                    const SizedBox(height: 32),

                    // Primary action button
                    _PrimaryButton(
                      label: _currentPage == _totalPages - 1
                          ? 'BEGIN YOUR ADVENTURE'
                          : 'NEXT',
                      onTap: _onNext,
                    ),

                    const SizedBox(height: 16),

                    // SKIP — only visible on pages 0 and 1
                    AnimatedOpacity(
                      opacity: _currentPage < _totalPages - 1 ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 300),
                      child: GestureDetector(
                        onTap: _currentPage < _totalPages - 1 ? _onSkip : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Text(
                            'SKIP',
                            style: TextStyle(
                              fontFamily: 'Plus Jakarta Sans',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color:
                                  AppColors.mountainMist.withValues(alpha: 0.7),
                              letterSpacing: 2.5,
                            ),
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
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// DATA
// ════════════════════════════════════════════════════════════════════════════

class _OnboardingPageData {
  final String keyword;
  final String headline;
  final String body;
  final IconData iconPath;
  final Color accentColor;

  const _OnboardingPageData({
    required this.keyword,
    required this.headline,
    required this.body,
    required this.iconPath,
    required this.accentColor,
  });
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE CONTENT
// ════════════════════════════════════════════════════════════════════════════

class _OnboardingPage extends StatelessWidget {
  final _OnboardingPageData data;
  final Size screenSize;
  final Animation<double> fade;
  final Animation<Offset> slide;

  const _OnboardingPage({
    required this.data,
    required this.screenSize,
    required this.fade,
    required this.slide,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: slide,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: screenSize.height * 0.08),

                // ── Keyword badge ────────────────────────────────────────
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: data.accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: data.accentColor.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    data.keyword,
                    style: TextStyle(
                      fontFamily: 'Plus Jakarta Sans',
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: data.accentColor,
                      letterSpacing: 3.0,
                    ),
                  ),
                ),

                SizedBox(height: screenSize.height * 0.04),

                // ── Headline ─────────────────────────────────────────────
                Text(
                  data.headline,
                  style: const TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: AppColors.fogWhite,
                    letterSpacing: -0.5,
                    height: 1.15,
                  ),
                ),

                SizedBox(height: screenSize.height * 0.04),

                // ── Illustration area ─────────────────────────────────────
                Center(
                  child: _IllustrationArea(
                    icon: data.iconPath,
                    accentColor: data.accentColor,
                    size: screenSize.width * 0.52,
                  ),
                ),

                SizedBox(height: screenSize.height * 0.045),

                // ── Thin divider line ─────────────────────────────────────
                Container(
                  width: 40,
                  height: 2,
                  decoration: BoxDecoration(
                    color: data.accentColor.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),

                SizedBox(height: screenSize.height * 0.025),

                // ── Body text ─────────────────────────────────────────────
                Text(
                  data.body,
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: AppColors.cloudGrey.withValues(alpha: 0.85),
                    height: 1.65,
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

// ════════════════════════════════════════════════════════════════════════════
// ILLUSTRATION AREA
// ════════════════════════════════════════════════════════════════════════════

class _IllustrationArea extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final double size;

  const _IllustrationArea({
    required this.icon,
    required this.accentColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glow ring
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: accentColor.withValues(alpha: 0.12),
                width: 1,
              ),
              gradient: RadialGradient(
                colors: [
                  accentColor.withValues(alpha: 0.08),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          // Inner circle
          Container(
            width: size * 0.65,
            height: size * 0.65,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mountainPine.withValues(alpha: 0.7),
              border: Border.all(
                color: accentColor.withValues(alpha: 0.25),
                width: 1.5,
              ),
            ),
          ),
          // Icon
          Icon(
            icon,
            size: size * 0.32,
            color: accentColor.withValues(alpha: 0.9),
          ),
        ],
      ),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PAGE INDICATOR
// ════════════════════════════════════════════════════════════════════════════

class _PageIndicator extends StatelessWidget {
  final int total;
  final int current;

  const _PageIndicator({required this.total, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final isActive = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 24 : 6,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.himalayanGreen
                : AppColors.mountainMist.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

// ════════════════════════════════════════════════════════════════════════════
// PRIMARY BUTTON
// ════════════════════════════════════════════════════════════════════════════

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.himalayanGreen,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.mistySage.withValues(alpha: 0.2),
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Plus Jakarta Sans',
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.fogWhite,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ),
    );
  }
}
