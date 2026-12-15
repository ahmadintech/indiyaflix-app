import 'api_client.dart';
import 'api_constants.dart';

/// Service authorizing and managing video stream sessions with Laravel 13 backend.
class StreamService {
  StreamService({required this.apiClient});

  final ApiClient apiClient;

  /// Authorizes movie stream access and returns signed playback URL and session UUID.
  Future<Map<String, dynamic>?> authorizeStream(String movieId) async {
    try {
      final response = await apiClient.post(
        ApiConstants.streamAuthorize(movieId),
      );
      return response['data'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  /// Syncs current watch progress (watched seconds, total duration) to server.
  Future<bool> syncWatchProgress({
    required String movieId,
    required int watchedSeconds,
    required int totalSeconds,
  }) async {
    try {
      final response = await apiClient.post(
        ApiConstants.streamProgress(movieId),
        body: {
          'watched_seconds': watchedSeconds,
          'total_seconds': totalSeconds,
        },
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
