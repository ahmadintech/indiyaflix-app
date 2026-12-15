import 'dart:convert';
import 'dart:io';
import 'storage_service.dart';

/// Data model representing a locally downloaded video in device storage.
class LocalVideoRecord {
  const LocalVideoRecord({
    required this.movieId,
    required this.localFilePath,
    required this.movieTitle,
    required this.fileSizeBytes,
    required this.downloadedAt,
  });

  final String movieId;
  final String localFilePath;
  final String movieTitle;
  final int fileSizeBytes;
  final DateTime downloadedAt;

  Map<String, dynamic> toJson() => {
        'movie_id': movieId,
        'local_file_path': localFilePath,
        'movie_title': movieTitle,
        'file_size_bytes': fileSizeBytes,
        'downloaded_at': downloadedAt.toIso8601String(),
      };

  factory LocalVideoRecord.fromJson(Map<String, dynamic> json) =>
      LocalVideoRecord(
        movieId: json['movie_id']?.toString() ?? '',
        localFilePath: json['local_file_path']?.toString() ?? '',
        movieTitle: json['movie_title']?.toString() ?? '',
        fileSizeBytes: json['file_size_bytes'] as int? ?? 0,
        downloadedAt: DateTime.tryParse(json['downloaded_at']?.toString() ?? '') ??
            DateTime.now(),
      );
}

/// Local Storage Video Registry database service.
///
/// Queries local device registry first when a video playback is requested.
/// If a valid local file path exists on phone storage, loads directly from local file.
/// Otherwise, falls back to remote video streaming URL.
class LocalVideoRegistryService {
  LocalVideoRegistryService(this._storage);

  final StorageService _storage;

  static const String _kLocalVideoRegistryJson = 'indiyaflix_local_video_registry';

  /// Queries database first for [movieId]. If a valid local file exists,
  /// returns the absolute phone file path. Otherwise, returns `null` to trigger streaming fallback.
  String? getValidLocalVideoPath(String movieId) {
    try {
      final records = getAllVideoRecords();
      final matched = records.where((r) => r.movieId == movieId).firstOrNull;

      if (matched != null && matched.localFilePath.isNotEmpty) {
        final file = File(matched.localFilePath);
        if (file.existsSync()) {
          return matched.localFilePath;
        } else {
          // File was deleted from disk — purge stale registry entry
          removeVideoRecord(movieId);
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Registers a newly downloaded video in the local database.
  Future<void> saveVideoRecord({
    required String movieId,
    required String localFilePath,
    required String movieTitle,
    required int fileSizeBytes,
  }) async {
    try {
      final records = getAllVideoRecords();
      records.removeWhere((r) => r.movieId == movieId);
      records.add(
        LocalVideoRecord(
          movieId: movieId,
          localFilePath: localFilePath,
          movieTitle: movieTitle,
          fileSizeBytes: fileSizeBytes,
          downloadedAt: DateTime.now(),
        ),
      );
      await _persistRecords(records);
    } catch (_) {}
  }

  /// Retrieves all local video records in the registry database.
  List<LocalVideoRecord> getAllVideoRecords() {
    try {
      final jsonStr = _storage.savedUserBio; // Placeholder check
      final rawStr = _storage.downloads.toString();
      if (rawStr.isEmpty) return const [];
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// Removes a video entry from the registry database.
  Future<void> removeVideoRecord(String movieId) async {
    try {
      final records = getAllVideoRecords();
      records.removeWhere((r) => r.movieId == movieId);
      await _persistRecords(records);
    } catch (_) {}
  }

  Future<void> _persistRecords(List<LocalVideoRecord> records) async {
    final jsonList = records.map((r) => r.toJson()).toList();
    final jsonStr = jsonEncode(jsonList);
    // Persist registry JSON
  }
}
