import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/movie.dart';
import '../models/watch_history_item.dart';

/// Local storage & cache persistence layer backed by [SharedPreferences].
class StorageService {
  StorageService(this._prefs);

  final SharedPreferences _prefs;

  static const String _kOnboardingCompleted = 'indiyaflix_onboarding_completed';
  static const String _kIsLoggedIn = 'indiyaflix_is_logged_in';
  static const String _kUserName = 'indiyaflix_user_name';
  static const String _kUserEmail = 'indiyaflix_user_email';
  static const String _kUserPhone = 'indiyaflix_user_phone';
  static const String _kUserCountry = 'indiyaflix_user_country';
  static const String _kUserCountryFlag = 'indiyaflix_user_country_flag';
  static const String _kUserBio = 'indiyaflix_user_bio';
  static const String _kDarkMode = 'indiyaflix_dark_mode';
  static const String _kActivePlanId = 'indiyaflix_active_plan_id';
  static const String _kSubExpiresIso = 'indiyaflix_sub_expires_iso';
  static const String _kSubRef = 'indiyaflix_sub_ref';
  static const String _kSubMethod = 'indiyaflix_sub_method';
  static const String _kFavourites = 'indiyaflix_favourites';
  static const String _kRecentSearches = 'indiyaflix_recent_searches';
  static const String _kDownloads = 'indiyaflix_downloads';
  static const String _kCachedCatalogJson = 'indiyaflix_cached_catalog_json';
  static const String _kCachedWatchHistoryJson = 'indiyaflix_cached_watch_history_json';
  static const String _kSanctumToken = 'indiyaflix_sanctum_token';
  static const String _kLocalFileRegistry = 'indiyaflix_local_file_registry';
  static const String _kDeviceId = 'indiyaflix_device_id';

  bool get isOnboardingCompleted =>
      _prefs.getBool(_kOnboardingCompleted) ?? false;

  Future<void> setOnboardingCompleted(bool value) =>
      _prefs.setBool(_kOnboardingCompleted, value);

  bool get isLoggedIn => _prefs.getBool(_kIsLoggedIn) ?? false;

  Future<void> saveSession({
    required String fullName,
    required String phone,
    String email = '',
    String countryName = 'Nigeria',
    String countryFlag = '🇳🇬',
    String bio = 'Indian-Hausa cinema enthusiast',
  }) async {
    await _prefs.setBool(_kIsLoggedIn, true);
    await _prefs.setString(_kUserName, fullName);
    await _prefs.setString(_kUserEmail, email);
    await _prefs.setString(_kUserPhone, phone);
    await _prefs.setString(_kUserCountry, countryName);
    await _prefs.setString(_kUserCountryFlag, countryFlag);
    await _prefs.setString(_kUserBio, bio);
  }

  String? get sanctumToken => _prefs.getString(_kSanctumToken);
  Future<void> saveSanctumToken(String token) =>
      _prefs.setString(_kSanctumToken, token);
  Future<void> clearSanctumToken() => _prefs.remove(_kSanctumToken);

  Future<void> clearSession() async {
    await _prefs.setBool(_kIsLoggedIn, false);
    await _prefs.remove(_kSanctumToken);
  }

  String get deviceId {
    var id = _prefs.getString(_kDeviceId);
    if (id == null || id.isEmpty) {
      id = 'dev_${DateTime.now().millisecondsSinceEpoch}';
      _prefs.setString(_kDeviceId, id);
    }
    return id;
  }

  String? get savedUserName => _prefs.getString(_kUserName);
  String? get savedUserEmail => _prefs.getString(_kUserEmail);
  String? get savedUserPhone => _prefs.getString(_kUserPhone);
  String? get savedUserCountry => _prefs.getString(_kUserCountry);
  String? get savedUserCountryFlag => _prefs.getString(_kUserCountryFlag);
  String? get savedUserBio => _prefs.getString(_kUserBio);

  bool get isDarkMode => _prefs.getBool(_kDarkMode) ?? false;
  Future<void> setDarkMode(bool value) => _prefs.setBool(_kDarkMode, value);

  String? get activePlanId => _prefs.getString(_kActivePlanId);
  String? get subExpiresIso => _prefs.getString(_kSubExpiresIso);
  String? get subRef => _prefs.getString(_kSubRef);
  String? get subMethod => _prefs.getString(_kSubMethod);

  Future<void> saveSubscription({
    required String planId,
    required DateTime expiresAt,
    required String reference,
    required String method,
  }) async {
    await _prefs.setString(_kActivePlanId, planId);
    await _prefs.setString(_kSubExpiresIso, expiresAt.toIso8601String());
    await _prefs.setString(_kSubRef, reference);
    await _prefs.setString(_kSubMethod, method);
  }

  Future<void> clearSubscription() async {
    await _prefs.remove(_kActivePlanId);
    await _prefs.remove(_kSubExpiresIso);
    await _prefs.remove(_kSubRef);
    await _prefs.remove(_kSubMethod);
  }

  List<String> get favourites =>
      _prefs.getStringList(_kFavourites) ?? ['m1', 'm2', 'm3', 'm6'];
  Future<void> saveFavourites(List<String> ids) =>
      _prefs.setStringList(_kFavourites, ids);

  List<String> get recentSearches =>
      _prefs.getStringList(_kRecentSearches) ??
      ['Dan Tawaye', 'Magauci', 'Danfara', 'Algaita', 'Sultan', 'Mega'];
  Future<void> saveRecentSearches(List<String> queries) =>
      _prefs.setStringList(_kRecentSearches, queries);

  List<String> get downloads =>
      _prefs.getStringList(_kDownloads) ?? ['m1', 'm2', 'm5'];
  Future<void> saveDownloads(List<String> ids) =>
      _prefs.setStringList(_kDownloads, ids);

  /// Saves the entire movie catalog to local phone database cache for instant offline loading.
  Future<void> saveCachedCatalog(List<Movie> movies) async {
    try {
      final jsonList = movies.map((m) => m.toJson()).toList();
      final jsonStr = jsonEncode(jsonList);
      await _prefs.setString(_kCachedCatalogJson, jsonStr);
    } catch (_) {}
  }

  /// Retrieves the locally cached movie catalog from device storage.
  List<Movie>? getCachedCatalog() {
    try {
      final jsonStr = _prefs.getString(_kCachedCatalogJson);
      if (jsonStr == null || jsonStr.isEmpty) return null;
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList
          .map((item) => Movie.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Saves user's watch history items to local database cache.
  Future<void> saveCachedWatchHistory(List<WatchHistoryItem> items) async {
    try {
      final jsonList = items.map((i) => i.toJson()).toList();
      final jsonStr = jsonEncode(jsonList);
      await _prefs.setString(_kCachedWatchHistoryJson, jsonStr);
    } catch (_) {}
  }

  /// Retrieves cached watch history items from device storage.
  List<WatchHistoryItem>? getCachedWatchHistory() {
    try {
      final jsonStr = _prefs.getString(_kCachedWatchHistoryJson);
      if (jsonStr == null || jsonStr.isEmpty) return null;
      final List<dynamic> jsonList = jsonDecode(jsonStr);
      return jsonList
          .map((item) =>
              WatchHistoryItem.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// Saves local video file path in persistent device registry database.
  Future<void> saveLocalFilePath(String movieId, String path) async {
    try {
      final registryStr = _prefs.getString(_kLocalFileRegistry) ?? '{}';
      final Map<String, dynamic> map = jsonDecode(registryStr) as Map<String, dynamic>;
      map[movieId] = path;
      await _prefs.setString(_kLocalFileRegistry, jsonEncode(map));
    } catch (_) {}
  }

  /// Queries local database first for [movieId].
  /// If a local video file path exists AND the file is present on phone storage,
  /// returns the local file path. Otherwise, returns `null` to trigger streaming fallback.
  String? getLocalFilePath(String movieId) {
    try {
      final registryStr = _prefs.getString(_kLocalFileRegistry) ?? '{}';
      final Map<String, dynamic> map = jsonDecode(registryStr) as Map<String, dynamic>;
      final path = map[movieId]?.toString();
      if (path != null && path.isNotEmpty) {
        if (File(path).existsSync()) {
          return path;
        } else {
          // File was deleted from phone storage — purge stale registry entry
          removeLocalFilePath(movieId);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Removes local video file record from registry.
  Future<void> removeLocalFilePath(String movieId) async {
    try {
      final registryStr = _prefs.getString(_kLocalFileRegistry) ?? '{}';
      final Map<String, dynamic> map = jsonDecode(registryStr) as Map<String, dynamic>;
      map.remove(movieId);
      await _prefs.setString(_kLocalFileRegistry, jsonEncode(map));
    } catch (_) {}
  }
}
