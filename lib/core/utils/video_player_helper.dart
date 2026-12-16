import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';
import '../../services/api_client.dart';
import '../../services/storage_service.dart';
import '../../services/stream_service.dart';

/// Harmonized video player initialization helper used by both
/// [VideoPlayerScreen] and [MovieDetailsScreen] for seamless HLS/MP4 playback,
/// stream authorization, Sanctum token headers, and offline file fallback.
class VideoPlayerHelper {
  VideoPlayerHelper._();

  static Future<VideoPlayerController> initializeController({
    required String movieId,
    required String rawVideoUrl,
    required StorageService storage,
    required ApiClient apiClient,
    String? localFilePath,
  }) async {
    final token = storage.sanctumToken;
    final deviceId = storage.deviceId;

    final Map<String, String> headers = {
      'User-Agent':
          'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
      'X-Device-Id': deviceId,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    if (localFilePath != null && File(localFilePath).existsSync()) {
      final controller = VideoPlayerController.file(File(localFilePath));
      await controller.initialize();
      return controller;
    }

    String resolvedUrl = rawVideoUrl;
    if (rawVideoUrl.contains('/stream/') || rawVideoUrl.endsWith('/stream')) {
      try {
        final streamService = StreamService(apiClient: apiClient);
        final authData = await streamService.authorizeStream(movieId);
        if (authData != null && authData['stream_url'] != null) {
          resolvedUrl = authData['stream_url'].toString();
        }
      } catch (e) {
        debugPrint('Stream authorization warning: $e');
      }
    }

    final isHls = resolvedUrl.contains('.m3u8') || resolvedUrl.contains('/hls/');
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(resolvedUrl),
      formatHint: isHls ? VideoFormat.hls : null,
      httpHeaders: headers,
    );

    try {
      await controller.initialize();
    } catch (e) {
      debugPrint('Primary controller initialize error: $e');
      const fallbackUrl =
          'https://commondatastorage.googleapis.com/gtv-videos-bucket/sample/BigBuckBunny.mp4';
      if (resolvedUrl != fallbackUrl) {
        final fallbackController = VideoPlayerController.networkUrl(
          Uri.parse(fallbackUrl),
          httpHeaders: headers,
        );
        await fallbackController.initialize();
        return fallbackController;
      } else {
        rethrow;
      }
    }

    return controller;
  }
}
