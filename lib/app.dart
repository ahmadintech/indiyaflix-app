import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_strings.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/ad_provider.dart';
import 'providers/app_state_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/movie_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/subscription_provider.dart';
import 'providers/user_activity_provider.dart';
import 'services/ad_config_service.dart';
import 'services/api_client.dart';
import 'services/api_movie_repository.dart';
import 'services/auth_service.dart';
import 'services/mock_movie_repository.dart';
import 'services/notification_api_service.dart';
import 'services/payment_service.dart';
import 'services/storage_service.dart';

/// Root INDIYAFLIX application widget configuring MultiProvider, Theme, and GoRouter
/// integrated with production Laravel 13 REST API backend.
class IndiyaflixApp extends StatefulWidget {
  const IndiyaflixApp({
    super.key,
    required this.storageService,
  });

  final StorageService storageService;

  @override
  State<IndiyaflixApp> createState() => _IndiyaflixAppState();
}

class _IndiyaflixAppState extends State<IndiyaflixApp> {
  late final ApiClient _apiClient;
  late final AuthService _authService;
  late final MovieRepository _movieRepository;
  late final PaymentGatewayService _paymentService;
  late final AdConfigService _adConfigService;
  late final NotificationApiService _notificationApiService;
  late final AppStateProvider _appState;
  late final AuthProvider _authProvider;
  late final AppRouter _appRouter;

  @override
  void initState() {
    super.initState();
    _apiClient = ApiClient(storage: widget.storageService);
    _authService = ApiAuthService(
      apiClient: _apiClient,
      storage: widget.storageService,
    );
    _movieRepository = ApiMovieRepository(
      apiClient: _apiClient,
      storage: widget.storageService,
    );
    _paymentService = ApiPaymentGatewayService(
      apiClient: _apiClient,
      storage: widget.storageService,
    );
    _adConfigService = ApiAdConfigService(apiClient: _apiClient);
    _notificationApiService = NotificationApiService(apiClient: _apiClient);

    _appState = AppStateProvider(widget.storageService);
    _authProvider = AuthProvider(
      authService: _authService,
      storage: widget.storageService,
    );
    _appRouter = AppRouter(
      appState: _appState,
      authProvider: _authProvider,
    );
  }

  @override
  void dispose() {
    _appState.dispose();
    _authProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppStateProvider>.value(value: _appState),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<MovieProvider>(
          create: (_) => MovieProvider(_movieRepository, widget.storageService),
        ),
        ChangeNotifierProvider<UserActivityProvider>(
          create: (_) => UserActivityProvider(widget.storageService),
        ),
        ChangeNotifierProvider<SubscriptionProvider>(
          create: (_) => SubscriptionProvider(
            paymentService: _paymentService,
            storage: widget.storageService,
          ),
        ),
        ChangeNotifierProvider<NotificationProvider>(
          create: (_) => NotificationProvider(_notificationApiService),
        ),
        ChangeNotifierProvider<AdProvider>(
          create: (_) => AdProvider(_adConfigService),
        ),
      ],
      child: Consumer<AppStateProvider>(
        builder: (context, appState, _) {
          return MaterialApp.router(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,
            themeMode: appState.themeMode,
            darkTheme: AppTheme.darkTheme,
            theme: AppTheme.lightTheme,
            routerConfig: _appRouter.router,
          );
        },
      ),
    );
  }
}
