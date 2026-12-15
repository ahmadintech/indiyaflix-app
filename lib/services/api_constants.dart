/// Configurable base URL and API endpoints for Laravel 13 REST API backend.
class ApiConstants {
  ApiConstants._();

  /// Base URL configured for physical phone & emulator network connectivity.
  /// (Use http://192.168.176.137:8000/api/v1 for physical Samsung Galaxy phone,
  /// or your production server domain e.g. https://api.indiyaflix.com/api/v1)
  static String baseUrl = 'http://192.168.176.137:8000/api/v1';

  /// Standard Headers
  static const Map<String, String> defaultHeaders = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  // Auth & Account Endpoints
  static const String register = '/auth/register';
  static const String login = '/auth/login';
  static const String googleAuth = '/auth/google';
  static const String logout = '/auth/logout';
  static const String me = '/auth/me';
  static const String emailStatus = '/auth/email/status';
  static const String emailResend = '/auth/email/resend';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';

  // Catalog & Home Endpoints
  static const String homeCategories = '/home/categories';
  static const String homeMovies = '/movies/home';
  static const String movies = '/movies';
  static const String search = '/search';
  static const String searchSuggestions = '/search/suggestions';
  static const String searchTrending = '/search/trending';
  static const String categories = '/categories';
  static const String genres = '/genres';
  static const String translators = '/translators';
  static const String series = '/series';
  static const String episodes = '/episodes';

  // Stream Authorization Endpoints
  static String streamAuthorize(String movieId) => '/stream/$movieId/authorize';
  static String streamProgress(String movieId) => '/stream/$movieId/progress';

  // Ads & Subscriptions Endpoints
  static const String onboardingSlides = '/onboarding/slides';
  static const String adsConfig = '/ads/config';
  static const String subscriptionPlans = '/subscriptions/plans';
  static const String subscriptionStatus = '/subscriptions/status';
  static const String paymentsInitialize = '/payments/initialize';
  static String paymentsVerify(String ref) => '/payments/verify/$ref';

  // Profile & User Endpoints
  static const String userProfile = '/user/profile';
  static const String userAvatar = '/user/avatar';
  static const String userAccount = '/user/account';
  static const String watchlist = '/watchlist';
  static const String watchlistToggle = '/watchlist/toggle';
  static const String watchHistory = '/watch-history';

  // FCM & Push Notifications Endpoints
  static const String fcmToken = '/fcm/token';
  static const String notifications = '/notifications';
  static String notificationRead(String id) => '/notifications/$id/read';
  static const String notificationsReadAll = '/notifications/read-all';

  // Health Endpoint
  static const String health = '/health';
}
