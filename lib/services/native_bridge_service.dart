import 'package:flutter/services.dart';

/// Client bridge communicating with native Kotlin implementation in Android [MainActivity].
class NativeBridgeService {
  NativeBridgeService._();

  static final NativeBridgeService instance = NativeBridgeService._();

  static const MethodChannel _channel =
      MethodChannel('com.indiyaflix.indiyaflix/native_channel');

  /// Downloads a movie video stream file to native Android device storage via Kotlin.
  Future<String?> downloadVideoFile({
    required String url,
    required String fileName,
  }) async {
    try {
      final String? result = await _channel.invokeMethod<String>(
        'downloadVideoFile',
        {'url': url, 'fileName': fileName},
      );
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Launches native Android video player activity via Kotlin.
  Future<void> playNativeVideo(String url) async {
    try {
      await _channel.invokeMethod('playNativeVideo', {'url': url});
    } catch (_) {}
  }

  /// Fetches native Android battery percentage from Kotlin.
  Future<int?> getBatteryLevel() async {
    try {
      final int? result = await _channel.invokeMethod<int>('getBatteryLevel');
      return result;
    } catch (_) {
      return null;
    }
  }

  /// Fetches native phone storage details (total/available GB) from Kotlin.
  Future<Map<String, dynamic>?> getStorageInfo() async {
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMapMethod<dynamic, dynamic>('getStorageInfo');
      if (result == null) return null;
      return Map<String, dynamic>.from(result);
    } catch (_) {
      return null;
    }
  }

  /// Checks if current connection is native Wi-Fi or Cellular Data from Kotlin.
  Future<Map<String, dynamic>?> getNetworkStatus() async {
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMapMethod<dynamic, dynamic>('getNetworkStatus');
      if (result == null) return null;
      return Map<String, dynamic>.from(result);
    } catch (_) {
      return null;
    }
  }

  /// Fetches native device hardware brand, model, and Android OS version from Kotlin.
  Future<Map<String, dynamic>?> getDeviceInfo() async {
    try {
      final Map<dynamic, dynamic>? result =
          await _channel.invokeMapMethod<dynamic, dynamic>('getDeviceInfo');
      if (result == null) return null;
      return Map<String, dynamic>.from(result);
    } catch (_) {
      return null;
    }
  }

  /// Triggers native Android system haptic feedback vibration via Kotlin.
  Future<void> triggerHaptic({String type = 'click'}) async {
    try {
      await _channel.invokeMethod('triggerHaptic', {'type': type});
    } catch (_) {}
  }

  /// Displays native Android Toast message via Kotlin.
  Future<void> showToast(String message) async {
    try {
      await _channel.invokeMethod('showToast', {'message': message});
    } catch (_) {}
  }
}
