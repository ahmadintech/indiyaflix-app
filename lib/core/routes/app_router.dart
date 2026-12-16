import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../features/authentication/screens/email_verification_screen.dart';
import '../../features/authentication/screens/login_screen.dart';
import '../../features/authentication/screens/register_screen.dart';
import '../../features/authentication/screens/welcome_screen.dart';
import '../../features/favourites/screens/favourites_screen.dart';
import '../../features/movies/screens/category_movies_screen.dart';
import '../../features/movies/screens/movie_details_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/onboarding/screens/onboarding_screen.dart';
import '../../features/player/screens/video_player_screen.dart';
import '../../features/premium/screens/payment_confirmation_screen.dart';
import '../../features/premium/screens/payment_selection_screen.dart';
import '../../features/profile/screens/downloads_screen.dart';
import '../../features/profile/screens/edit_profile_screen.dart';
import '../../features/profile/screens/info_page_screen.dart';
import '../../features/profile/screens/my_subscription_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../features/search/screens/search_screen.dart';
import '../../features/watch_history/screens/watch_history_screen.dart';
import '../../models/subscription_plan.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/auth_provider.dart';
import '../../shared/widgets/main_shell.dart';

/// Centralized GoRouter configuration allowing guest exploration straight after onboarding.
class AppRouter {
  AppRouter({
    required AppStateProvider appState,
    required AuthProvider authProvider,
  }) : router = GoRouter(
          // Straight to Home (/main) after onboarding without requiring registration.
          initialLocation:
              !appState.onboardingCompleted ? '/onboarding' : '/main',
          routes: [
            GoRoute(
              path: '/onboarding',
              pageBuilder: (ctx, state) => _fadePage(
                state,
                const OnboardingScreen(),
              ),
            ),
            GoRoute(
              path: '/welcome',
              pageBuilder: (ctx, state) => _fadePage(
                state,
                const WelcomeScreen(),
              ),
            ),
            GoRoute(
              path: '/login',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                LoginScreen(reason: state.extra as String?),
              ),
            ),
            GoRoute(
              path: '/register',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                RegisterScreen(reason: state.extra as String?),
              ),
            ),
            GoRoute(
              path: '/verify-email',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                EmailVerificationScreen(userEmail: state.extra as String?),
              ),
            ),
            GoRoute(
              path: '/main',
              pageBuilder: (ctx, state) => _fadePage(
                state,
                const MainShell(),
              ),
            ),
            GoRoute(
              path: '/movie/:id',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                MovieDetailsScreen(movieId: state.pathParameters['id']!),
              ),
            ),
            GoRoute(
              path: '/player/:id',
              pageBuilder: (ctx, state) => _fadePage(
                state,
                VideoPlayerScreen(movieId: state.pathParameters['id']!),
              ),
            ),
            GoRoute(
              path: '/category/:title',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                CategoryMoviesScreen(
                  title: Uri.decodeComponent(state.pathParameters['title']!),
                ),
              ),
            ),
            GoRoute(
              path: '/search',
              pageBuilder: (ctx, state) => _fadePage(
                state,
                const SearchScreen(),
              ),
            ),
            GoRoute(
              path: '/notifications',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const NotificationsScreen(),
              ),
            ),
            GoRoute(
              path: '/favourites',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const FavouritesScreen(),
              ),
            ),
            GoRoute(
              path: '/watch-history',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const WatchHistoryScreen(),
              ),
            ),
            GoRoute(
              path: '/my-subscription',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const MySubscriptionScreen(),
              ),
            ),
            GoRoute(
              path: '/downloads',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const DownloadsScreen(),
              ),
            ),
            GoRoute(
              path: '/edit-profile',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const EditProfileScreen(),
              ),
            ),
            GoRoute(
              path: '/settings',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                const SettingsScreen(),
              ),
            ),
            GoRoute(
              path: '/info/:type',
              pageBuilder: (ctx, state) => _slidePage(
                state,
                InfoPageScreen(pageType: state.pathParameters['type'] ?? 'help'),
              ),
            ),
            GoRoute(
              path: '/payment-selection',
              pageBuilder: (ctx, state) {
                final plan = state.extra as SubscriptionPlan;
                return _slidePage(
                  state,
                  PaymentSelectionScreen(plan: plan),
                );
              },
            ),
            GoRoute(
              path: '/payment-confirmation',
              pageBuilder: (ctx, state) {
                final receipt = state.extra as PaymentReceipt;
                return _fadePage(
                  state,
                  PaymentConfirmationScreen(receipt: receipt),
                );
              },
            ),
          ],
        );

  final GoRouter router;

  static CustomTransitionPage<void> _fadePage(
    GoRouterState state,
    Widget child,
  ) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 240),
      transitionsBuilder: (ctx, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
    );
  }

  static CustomTransitionPage<void> _slidePage(
    GoRouterState state,
    Widget child,
  ) {
    return CustomTransitionPage<void>(
      key: state.pageKey,
      child: child,
      transitionDuration: const Duration(milliseconds: 260),
      transitionsBuilder: (ctx, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0.06, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
    );
  }
}
