import 'dart:io';
import '../models/country_dial_code.dart';
import '../models/user_profile.dart';
import 'api_client.dart';
import 'api_constants.dart';
import 'storage_service.dart';

/// Standard authentication service contract supporting email/phone sign-in,
/// country-aware sign-up (Nigeria requires email verification; other countries allow phone-only),
/// Sanctum token management, and profile updates.
abstract class AuthService {
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  });

  Future<UserProfile> signUp({
    required String fullName,
    required CountryDialCode country,
    required String localPhone,
    String email = '',
    required String password,
  });

  Future<UserProfile> signInWithGoogle({
    required String idToken,
    String country = 'NG',
  });

  Future<UserProfile> updateProfile(UserProfile updated);

  Future<UserProfile?> getMe();

  Future<bool> checkEmailVerificationStatus();

  Future<bool> resendVerificationEmail(String email);

  Future<void> logout();

  Future<String?> uploadAvatar(File imageFile);
}

/// Production Laravel 13 REST API Authentication Service.
class ApiAuthService implements AuthService {
  ApiAuthService({
    required this.apiClient,
    required this.storage,
  });

  final ApiClient apiClient;
  final StorageService storage;

  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  }) async {
    final trimmed = identifier.trim();
    final isEmail = trimmed.contains('@');

    final body = isEmail
        ? {'email': trimmed.toLowerCase(), 'password': password}
        : {'phone_number': trimmed, 'password': password};

    final response = await apiClient.post(ApiConstants.login, body: body);
    final data = response['data'] as Map<String, dynamic>;

    final token = data['token']?.toString() ?? data['access_token']?.toString() ?? '';
    if (token.isNotEmpty) {
      await storage.saveSanctumToken(token);
    }

    final userData = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;

    final user = UserProfile.fromJson(userData);
    return user;
  }

  @override
  Future<UserProfile> signInWithGoogle({
    required String idToken,
    String country = 'NG',
  }) async {
    final response = await apiClient.post(
      ApiConstants.googleAuth,
      body: {'id_token': idToken, 'country': country},
    );
    final data = response['data'] as Map<String, dynamic>;

    final token = data['token']?.toString() ?? data['access_token']?.toString() ?? '';
    if (token.isNotEmpty) {
      await storage.saveSanctumToken(token);
    }

    final userData = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;

    return UserProfile.fromJson(userData);
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required CountryDialCode country,
    required String localPhone,
    String email = '',
    required String password,
  }) async {
    var cleanLocal = localPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final dialDigits = country.dialCode.replaceAll(RegExp(r'[^0-9]'), ''); // e.g. "234"

    if (cleanLocal.startsWith(dialDigits)) {
      cleanLocal = cleanLocal.substring(dialDigits.length);
    } else if (cleanLocal.startsWith('2334')) {
      cleanLocal = cleanLocal.substring(4);
    } else if (cleanLocal.startsWith('234')) {
      cleanLocal = cleanLocal.substring(3);
    }

    if (cleanLocal.startsWith('0') && cleanLocal.length > 8) {
      cleanLocal = cleanLocal.substring(1);
    }

    final fullPhone = cleanLocal.isNotEmpty ? '${country.dialCode}$cleanLocal' : '';
    final cleanEmail = email.trim().toLowerCase();
    final isoCountry = country.isoCode.toUpperCase(); // e.g. "NG", "GH", "US"

    final body = <String, dynamic>{
      'full_name': fullName.trim(),
      'country': isoCountry,
      'password': password,
      'password_confirmation': password,
    };

    if (isoCountry == 'NG') {
      body['email'] = cleanEmail;
      if (fullPhone.trim().isNotEmpty) body['phone_number'] = fullPhone;
    } else {
      body['phone_number'] = fullPhone;
      if (cleanEmail.isNotEmpty) body['email'] = cleanEmail;
    }

    final response = await apiClient.post(ApiConstants.register, body: body);
    final data = response['data'] as Map<String, dynamic>;

    final token = data['token']?.toString() ?? data['access_token']?.toString() ?? '';
    if (token.isNotEmpty) {
      await storage.saveSanctumToken(token);
    }

    final userData = data['user'] is Map
        ? Map<String, dynamic>.from(data['user'] as Map)
        : data;

    return UserProfile.fromJson(userData);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile updated) async {
    final body = {
      'full_name': updated.fullName,
      'email': updated.email,
      'country_name': updated.countryName,
      'country_flag': updated.countryFlag,
      'bio': updated.bio,
    };

    final response = await apiClient.put(ApiConstants.userProfile, body: body);
    final data = Map<String, dynamic>.from(response['data'] as Map);
    return UserProfile.fromJson(data);
  }

  @override
  Future<UserProfile?> getMe() async {
    try {
      final response = await apiClient.get(ApiConstants.me);
      final data = Map<String, dynamic>.from(response['data'] as Map);
      return UserProfile.fromJson(data);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> checkEmailVerificationStatus() async {
    try {
      final response = await apiClient.get(ApiConstants.emailStatus);
      final data = response['data'] as Map<String, dynamic>?;
      return data?['email_verified'] == true || data?['verified'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> resendVerificationEmail(String email) async {
    try {
      final response = await apiClient.post(
        ApiConstants.emailResend,
        body: {'email': email},
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> logout() async {
    try {
      await apiClient.post(ApiConstants.logout);
    } catch (_) {}
    await storage.clearSession();
  }

  @override
  Future<String?> uploadAvatar(File imageFile) async {
    final response = await apiClient.uploadMultipart(
      ApiConstants.userAvatar,
      fileKey: 'avatar',
      file: imageFile,
    );
    final data = response['data'] as Map<String, dynamic>?;
    return data?['avatar_url']?.toString();
  }
}

/// Fallback mock authentication service for testing environments.
class MockAuthService implements AuthService {
  @override
  Future<UserProfile> signIn({
    required String identifier,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    final trimmed = identifier.trim();
    final isEmail = trimmed.contains('@');

    return UserProfile(
      id: 'usr_${trimmed.toLowerCase().hashCode.abs()}',
      fullName: isEmail ? trimmed.split('@').first : 'INDIYAFLIX Member',
      phoneNumber: isEmail ? '+234 803 456 7890' : trimmed,
      email: isEmail ? trimmed.toLowerCase() : '',
      countryName: 'Nigeria',
      countryFlag: '🇳🇬',
      memberSince: DateTime.now(),
    );
  }

  @override
  Future<UserProfile> signUp({
    required String fullName,
    required CountryDialCode country,
    required String localPhone,
    String email = '',
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final fullPhone = '${country.dialCode} ${localPhone.trim()}';

    return UserProfile(
      id: 'usr_${fullPhone.hashCode.abs()}',
      fullName: fullName.trim(),
      phoneNumber: fullPhone,
      email: email.trim().toLowerCase(),
      countryName: country.name,
      countryFlag: country.flag,
      memberSince: DateTime.now(),
    );
  }

  @override
  Future<UserProfile> signInWithGoogle({
    required String idToken,
    String country = 'NG',
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return UserProfile(
      id: 'usr_google_user',
      fullName: 'Google User',
      phoneNumber: '+2348030000000',
      email: 'googleuser@example.com',
      countryName: 'Nigeria',
      countryFlag: '🇳🇬',
      memberSince: DateTime.now(),
    );
  }

  @override
  Future<UserProfile> updateProfile(UserProfile updated) async {
    return updated;
  }

  @override
  Future<UserProfile?> getMe() async => null;

  @override
  Future<bool> checkEmailVerificationStatus() async => true;

  @override
  Future<bool> resendVerificationEmail(String email) async => true;

  @override
  Future<void> logout() async {}

  @override
  Future<String?> uploadAvatar(File imageFile) async => null;
}
