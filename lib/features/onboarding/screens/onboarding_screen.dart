import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/widgets/indiyaflix_logo.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../providers/app_state_provider.dart';

class _OnboardingSlide {
  const _OnboardingSlide({
    required this.badge,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.icon,
    required this.accentColors,
  });

  final String badge;
  final String title;
  final String description;
  final String imageUrl;
  final IconData icon;
  final List<Color> accentColors;
}

/// First-launch cinematic onboarding flow with three pages.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      badge: 'DISCOVER MOVIES',
      title: AppStrings.onboarding1Title,
      description: AppStrings.onboarding1Desc,
      imageUrl: 'assets/images/onboarding_1.jpeg',
      icon: Icons.movie_creation_outlined,
      accentColors: [Color(0xFF7F1D1D), Color(0xFF080B12)],
    ),
    _OnboardingSlide(
      badge: 'STREAM ANYWHERE',
      title: AppStrings.onboarding2Title,
      description: AppStrings.onboarding2Desc,
      imageUrl: 'assets/images/onboarding_2.jpeg',
      icon: Icons.devices_rounded,
      accentColors: [Color(0xFF1E3A8A), Color(0xFF080B12)],
    ),
    _OnboardingSlide(
      badge: 'GO PREMIUM',
      title: AppStrings.onboarding3Title,
      description: AppStrings.onboarding3Desc,
      imageUrl: 'assets/images/onboarding_3.jpeg',
      icon: Icons.workspace_premium_rounded,
      accentColors: [Color(0xFF92400E), Color(0xFF080B12)],
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _finishTo(String route) async {
    await context.read<AppStateProvider>().completeOnboarding();
    if (!mounted) return;
    context.go(route);
  }

  void _nextPage() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finishTo('/main');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: AppColors.primaryBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Full-bleed swipeable movie showcase
          PageView.builder(
            controller: _pageController,
            itemCount: _slides.length,
            onPageChanged: (index) => setState(() => _currentIndex = index),
            itemBuilder: (context, index) {
              final slide = _slides[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  MovieArtworkImage(
                    imageUrl: slide.imageUrl,
                    title: slide.title,
                    accentColors: slide.accentColors,
                  ),
                  // Deep cinematic overlay gradient
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xCC080B12),
                          Color(0x33080B12),
                          Color(0xE6080B12),
                          Color(0xFF080B12),
                        ],
                        stops: [0.0, 0.35, 0.68, 0.96],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),

          // Foreground Controls & Animated Copy
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Bar: Logo + Skip
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: IndiyaflixLogo(size: 22),
                        ),
                      ),
                      if (!isLast)
                        TextButton(
                          onPressed: () => _finishTo('/main'),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            backgroundColor: Colors.white.withValues(alpha: 0.08),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusFull),
                            ),
                          ),
                          child: const Text(
                            'Skip',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),

                  // Slide Content Card
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (child, animation) => FadeTransition(
                      opacity: animation,
                      child: SlideTransition(
                        position: Tween<Offset>(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(animation),
                        child: child,
                      ),
                    ),
                    child: Column(
                      key: ValueKey(_currentIndex),
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccentSoft,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusFull),
                            border: Border.all(
                              color: AppColors.primaryAccent.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                _slides[_currentIndex].icon,
                                size: 15,
                                color: AppColors.primaryAccent,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _slides[_currentIndex].badge,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          _slides[_currentIndex].title,
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _slides[_currentIndex].description,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: AppColors.secondaryText,
                              ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Page Indicators
                  Row(
                    children: List.generate(_slides.length, (idx) {
                      final active = idx == _currentIndex;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.only(right: 8),
                        width: active ? 30 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.primaryAccent
                              : Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      );
                    }),
                  ),

                  const SizedBox(height: 24),

                  // Primary CTA
                  PrimaryButton(
                    label: isLast ? 'Get Started' : 'Next',
                    icon: isLast
                        ? Icons.play_arrow_rounded
                        : Icons.arrow_forward_rounded,
                    onPressed: _nextPage,
                  ),

                  const SizedBox(height: 14),

                  // Optional Phone Sign-In shortcut (users can browse immediately without registering)
                  Center(
                    child: TextButton.icon(
                      onPressed: () => _finishTo('/login'),
                      icon: const Icon(
                        Icons.phone_android_rounded,
                        size: 16,
                        color: AppColors.secondaryAccent,
                      ),
                      label: const Text(
                        'Already have an account? Sign in with Phone',
                        style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w600,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
