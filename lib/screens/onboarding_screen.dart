import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'player_dashboard.dart';

/// Three-page onboarding screen for Discover Himalaya.
/// Pages: EXPLORE → SOLVE → DISCOVER
class OnboardingScreen extends StatefulWidget {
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

  static const List<_OnboardingPageData> _pages = [
    _OnboardingPageData(
      stepLabel: '01',
      keyword: 'EXPLORE',
      headline: 'Venture into\nthe Mist',
      body:
          'Journey through mist-shrouded Himalayan trails, hidden tea gardens and ancient forest paths that few have ever walked.',
      iconPath: Icons.terrain_rounded,
      accentColor: AppColors.himalayanGreen,
    ),
    _OnboardingPageData(
      stepLabel: '02',
      keyword: 'SOLVE',
      headline: 'Uncover\nthe Secrets',
      body:
          'Decode riddles carved into moss-covered stones, solve location-based puzzles and reveal the mysteries of the highlands.',
      iconPath: Icons.psychology_outlined,
      accentColor: AppColors.goldenSun,
    ),
    _OnboardingPageData(
      stepLabel: '03',
      keyword: 'DISCOVER',
      headline: 'Claim\nYour Glory',
      body:
          'Earn XP, unlock achievements and discover the legendary landmarks of Darjeeling and North Bengal at your own pace.',
      iconPath: Icons.emoji_events_outlined,
      accentColor: AppColors.mistySage,
    ),
  ];

  late AnimationController _pageAnimController;
  late Animation<double> _pageFade;
  late Animation<Offset> _pageSlide;

  @override
  void initState() {
    super.initState();
    _setupPageAnimation();
    _pageAnimController.forward(from: 0);
  }

  void _setupPageAnimation() {
    _pageAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _pageFade = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pageAnimController, curve: Curves.easeOut),
    );
    _pageSlide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _pageAnimController, curve: Curves.easeOut),
    );
  }

  void _goToPage(int page) {
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 400),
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
        transitionDuration: const Duration(milliseconds: 480),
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
          // Dynamic glowing aura matching the active stage
          AnimatedContainer(
            duration: const Duration(milliseconds: 450),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.3),
                radius: 0.95,
                colors: [
                  page.accentColor.withValues(alpha: 0.14),
                  AppColors.deepForest,
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                // Top step header with SKIP action
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 20, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STAGE ${page.stepLabel} / 0$_totalPages',
                        style: AppTypography.smallLabel.copyWith(
                          color: AppColors.mountainMist,
                          letterSpacing: 1.6,
                        ),
                      ),
                      AnimatedOpacity(
                        opacity: _currentPage < _totalPages - 1 ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 250),
                        child: TextButton(
                          onPressed:
                              _currentPage < _totalPages - 1 ? _onSkip : null,
                          child: Text(
                            'SKIP',
                            style: AppTypography.smallLabel.copyWith(
                              color: AppColors.cloudGrey,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Main PageView
                Expanded(
                  child: PageView.builder(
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
                ),

                // Bottom indicators + primary button
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _PageIndicator(
                        total: _totalPages,
                        current: _currentPage,
                        activeColor: page.accentColor,
                      ),
                      const SizedBox(height: 24),
                      _PrimaryButton(
                        label: _currentPage == _totalPages - 1
                            ? 'BEGIN YOUR ADVENTURE'
                            : 'NEXT',
                        onTap: _onNext,
                      ),
                    ],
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

class _OnboardingPageData {
  final String stepLabel;
  final String keyword;
  final String headline;
  final String body;
  final IconData iconPath;
  final Color accentColor;

  const _OnboardingPageData({
    required this.stepLabel,
    required this.keyword,
    required this.headline,
    required this.body,
    required this.iconPath,
    required this.accentColor,
  });
}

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
    final illustrationSize = (screenSize.width * 0.46).clamp(150.0, 210.0);

    return FadeTransition(
      opacity: fade,
      child: SlideTransition(
        position: slide,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Keyword pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: data.accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: data.accentColor.withValues(alpha: 0.5),
                    width: 1,
                  ),
                ),
                child: Text(
                  data.keyword,
                  style: AppTypography.smallLabel.copyWith(
                    color: data.accentColor,
                    letterSpacing: 2.8,
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Headline
              Text(
                data.headline,
                style: AppTypography.heroHeading.copyWith(
                  fontSize: 34,
                  height: 1.15,
                  color: AppColors.fogWhite,
                ),
              ),

              SizedBox(height: screenSize.height * 0.035),

              // Central glowing quest emblem
              Center(
                child: _IllustrationArea(
                  icon: data.iconPath,
                  accentColor: data.accentColor,
                  size: illustrationSize,
                ),
              ),

              SizedBox(height: screenSize.height * 0.035),

              // Clean card for description
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.mountainPine,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: data.accentColor.withValues(alpha: 0.28),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 36,
                      height: 3,
                      decoration: BoxDecoration(
                        color: data.accentColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      data.body,
                      style: AppTypography.bodyText.copyWith(
                        fontSize: 14.5,
                        color: AppColors.cloudGrey,
                        height: 1.6,
                      ),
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
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: accentColor.withValues(alpha: 0.18),
            blurRadius: 32,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: accentColor.withValues(alpha: 0.2),
                width: 1.2,
              ),
              gradient: RadialGradient(
                colors: [
                  accentColor.withValues(alpha: 0.14),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Container(
            width: size * 0.68,
            height: size * 0.68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.mountainPine,
              border: Border.all(
                color: accentColor.withValues(alpha: 0.55),
                width: 2,
              ),
            ),
          ),
          Icon(
            icon,
            size: size * 0.32,
            color: accentColor,
          ),
        ],
      ),
    );
  }
}

class _PageIndicator extends StatelessWidget {
  final int total;
  final int current;
  final Color activeColor;

  const _PageIndicator({
    required this.total,
    required this.current,
    required this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(total, (i) {
        final isActive = i == current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          width: isActive ? 28 : 8,
          height: 6,
          decoration: BoxDecoration(
            color: isActive
                ? activeColor
                : AppColors.mountainMist.withValues(alpha: 0.38),
            borderRadius: BorderRadius.circular(3),
          ),
        );
      }),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PrimaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppColors.himalayanGreen, AppColors.emeraldDeep],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.himalayanGreen.withValues(alpha: 0.3),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: AppTypography.buttonText.copyWith(
                    fontSize: 14,
                    color: AppColors.fogWhite,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 18,
                  color: AppColors.fogWhite,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
