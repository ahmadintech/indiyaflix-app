import 'package:material_ui/material_ui.dart';
import '../models/country_dial_code.dart';
import '../models/user_profile.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/storage_service.dart';

/// Manages standard user authentication lifecycle and profile updates.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this.authService,
    required this.storage,
  }) {
    _restoreSession();
  }

  final AuthService authService;
  final StorageService storage;

  UserProfile? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  UserProfile? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _restoreSession() {
    final hasPhone =
        storage.savedUserPhone != null && storage.savedUserPhone!.trim().isNotEmpty;
    final hasEmail =
        storage.savedUserEmail != null && storage.savedUserEmail!.trim().isNotEmpty;
    if (storage.isLoggedIn && (hasPhone || hasEmail)) {
      final key = hasPhone ? storage.savedUserPhone! : storage.savedUserEmail!;
      _currentUser = UserProfile(
        id: 'usr_${key.hashCode.abs()}',
        fullName: storage.savedUserName ?? 'INDIYAFLIX Member',
        phoneNumber: storage.savedUserPhone ?? '',
        email: storage.savedUserEmail ?? '',
        countryName: storage.savedUserCountry ?? 'Nigeria',
        countryFlag: storage.savedUserCountryFlag ?? '🇳🇬',
        bio: storage.savedUserBio ?? 'Indian-Hausa cinema enthusiast',
        memberSince: DateTime(2025, 3, 12),
      );
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> signIn({
    required String identifier,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final user = await authService.signIn(
        identifier: identifier,
        password: password,
      );
      _currentUser = user;
      await storage.saveSession(
        fullName: user.fullName,
        phone: user.phoneNumber,
        email: user.email,
        countryName: user.countryName,
        countryFlag: user.countryFlag,
        bio: user.bio,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = _parseExceptionMessage(e, fallback: 'Invalid credentials. Please check and try again.');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signUp({
    required String fullName,
    required CountryDialCode country,
    required String localPhone,
    String email = '',
    required String password,
  }) async {
    _setLoading(true);
    try {
      final user = await authService.signUp(
        fullName: fullName,
        country: country,
        localPhone: localPhone,
        email: email,
        password: password,
      );
      _currentUser = user;
      await storage.saveSession(
        fullName: user.fullName,
        phone: user.phoneNumber,
        email: user.email,
        countryName: user.countryName,
        countryFlag: user.countryFlag,
        bio: user.bio,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = _parseExceptionMessage(e, fallback: 'Could not create account. Please retry.');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> signInWithGoogle({
    required String idToken,
    String country = 'NG',
  }) async {
    _setLoading(true);
    try {
      final user = await authService.signInWithGoogle(
        idToken: idToken,
        country: country,
      );
      _currentUser = user;
      await storage.saveSession(
        fullName: user.fullName,
        phone: user.phoneNumber,
        email: user.email,
        countryName: user.countryName,
        countryFlag: user.countryFlag,
        bio: user.bio,
      );
      _setLoading(false);
      return true;
    } catch (e) {
      _errorMessage = _parseExceptionMessage(e, fallback: 'Google Authentication failed. Please try again.');
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required String phoneNumber,
    String email = '',
    required String bio,
  }) async {
    if (_currentUser == null) return false;
    _setLoading(true);
    try {
      final updated = await authService.updateProfile(
        _currentUser!.copyWith(
          fullName: fullName.trim(),
          email: email.trim(),
          phoneNumber: phoneNumber.trim(),
          bio: bio.trim(),
        ),
      );
      _currentUser = updated;
      await storage.saveSession(
        fullName: updated.fullName,
        phone: updated.phoneNumber,
        email: updated.email,
        countryName: updated.countryName,
        countryFlag: updated.countryFlag,
        bio: updated.bio,
      );
      _setLoading(false);
      return true;
    } catch (_) {
      _errorMessage = 'Could not save profile changes.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> checkEmailVerificationStatus() async {
    return await authService.checkEmailVerificationStatus();
  }

  Future<bool> resendVerificationEmail(String email) async {
    return await authService.resendVerificationEmail(email);
  }

  Future<void> logout() async {
    _currentUser = null;
    await storage.clearSession();
    notifyListeners();
  }

  String _parseExceptionMessage(Object error, {required String fallback}) {
    if (error is ApiException) {
      if (error.errors != null && error.errors!.isNotEmpty) {
        final firstKey = error.errors!.keys.first;
        final firstVal = error.errors![firstKey];
        if (firstVal is List && firstVal.isNotEmpty) {
          return '${firstVal.first}';
        } else if (firstVal is String) {
          return firstVal;
        }
      }
      if (error.message.isNotEmpty) return error.message;
    }
    return fallback;
  }

  void _setLoading(bool value) {
    _isLoading = value;
    if (value) _errorMessage = null;
    notifyListeners();
  }
}
