import 'package:google_sign_in/google_sign_in.dart';

/// Configured Google Sign-In helper linking the Flutter app to the Laravel 13 server.
class GoogleAuthService {
  GoogleAuthService._();

  static const String serverClientId =
      '880957950588-gjvq66r2vbavvlt8nlqleml4absladcg.apps.googleusercontent.com';

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: serverClientId,
    scopes: ['email', 'profile'],
  );

  /// Performs native Google Sign-In and returns the Google ID token to send to Laravel backend.
  static Future<String?> getGoogleIdToken() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return null; // User cancelled prompt
      final auth = await account.authentication;
      return auth.idToken;
    } catch (_) {
      return null;
    }
  }

  static Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}
