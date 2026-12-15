import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../models/movie.dart';
import '../models/watch_history_item.dart';
import '../services/local_notification_service.dart';
import '../services/storage_service.dart';

/// Tracks user library & playback: Watchlist/Favourites, Watch History, Downloads Manager, Searches.
class UserActivityProvider extends ChangeNotifier {
  UserActivityProvider(this._storage) {
    _favouriteIds = List<String>.from(_storage.favourites);
    _recentSearches = List<String>.from(_storage.recentSearches);
    _downloadedIds = List<String>.from(_storage.downloads);
    _seedInitialWatchHistory();
  }

  final StorageService _storage;

  List<String> _favouriteIds = [];
  List<String> _recentSearches = [];
  List<String> _downloadedIds = [];
  final List<WatchHistoryItem> _watchHistory = [];

  final Map<String, double> _downloadProgress = {};
  final Map<String, Timer> _downloadTimers = {};
  final Map<String, String> _downloadedFilePaths = {};

  List<String> get favouriteIds => List.unmodifiable(_favouriteIds);
  List<String> get recentSearches => List.unmodifiable(_recentSearches);
  List<String> get downloadedIds => List.unmodifiable(_downloadedIds);

  Map<String, double> get downloadProgress => Map.unmodifiable(_downloadProgress);

  bool isDownloading(String movieId) => _downloadProgress.containsKey(movieId);

  double getDownloadProgress(String movieId) =>
      _downloadProgress[movieId] ?? 0.0;

  /// Queries local registry database first for [movieId].
  /// If a valid local video file exists on phone storage, returns the local file path.
  /// Otherwise, returns `null` to trigger network streaming fallback.
  String? getDownloadedFilePath(String movieId) {
    final persistentPath = _storage.getLocalFilePath(movieId);
    if (persistentPath != null) return persistentPath;
    return _downloadedFilePaths[movieId];
  }

  List<WatchHistoryItem> get watchHistory {
    final copy = List<WatchHistoryItem>.from(_watchHistory);
    copy.sort((a, b) => b.lastWatchedAt.compareTo(a.lastWatchedAt));
    return copy;
  }

  List<WatchHistoryItem> get continueWatching => watchHistory
      .where((item) => item.watchedSeconds > 0 && !item.isCompleted)
      .toList(growable: false);

  void _seedInitialWatchHistory() {
    final cached = _storage.getCachedWatchHistory();
    if (cached != null && cached.isNotEmpty) {
      _watchHistory.addAll(cached);
      return;
    }

    final now = DateTime.now();
    _watchHistory.addAll([
      WatchHistoryItem(
        movieId: 'm2',
        watchedSeconds: 3120,
        totalSeconds: 9120,
        lastWatchedAt: now.subtract(const Duration(hours: 2)),
      ),
      WatchHistoryItem(
        movieId: 'm5',
        watchedSeconds: 4260,
        totalSeconds: 8640,
        lastWatchedAt: now.subtract(const Duration(hours: 14)),
      ),
      WatchHistoryItem(
        movieId: 'm4',
        watchedSeconds: 1850,
        totalSeconds: 8280,
        lastWatchedAt: now.subtract(const Duration(days: 1, hours: 5)),
      ),
      WatchHistoryItem(
        movieId: 'm10',
        watchedSeconds: 7800,
        totalSeconds: 8160,
        lastWatchedAt: now.subtract(const Duration(days: 3)),
      ),
    ]);
    _storage.saveCachedWatchHistory(_watchHistory);
  }

  bool isFavourite(String movieId) => _favouriteIds.contains(movieId);
  bool isDownloaded(String movieId) => _downloadedIds.contains(movieId);

  Future<void> toggleFavourite(String movieId) async {
    if (_favouriteIds.contains(movieId)) {
      _favouriteIds.remove(movieId);
    } else {
      _favouriteIds.insert(0, movieId);
    }
    await _storage.saveFavourites(_favouriteIds);
    notifyListeners();
  }

  /// Toggles download status or starts realistic phone background download with progress simulation.
  Future<void> toggleDownload(Movie movie) async {
    final movieId = movie.id;
    if (_downloadedIds.contains(movieId)) {
      await removeDownload(movieId);
      return;
    }

    if (isDownloading(movieId)) {
      _downloadTimers[movieId]?.cancel();
      _downloadTimers.remove(movieId);
      _downloadProgress.remove(movieId);
      notifyListeners();
      return;
    }

    // Start realistic simulated phone download
    _downloadProgress[movieId] = 0.05;
    notifyListeners();

    _downloadTimers[movieId] = Timer.periodic(
      const Duration(milliseconds: 220),
      (timer) async {
        final current = _downloadProgress[movieId] ?? 0.0;
        final next = current + 0.08;
        if (next >= 1.0) {
          timer.cancel();
          _downloadTimers.remove(movieId);
          _downloadProgress.remove(movieId);
          if (!_downloadedIds.contains(movieId)) {
            _downloadedIds.insert(0, movieId);
            final localPath = 'downloaded_${movieId}.mp4';
            _downloadedFilePaths[movieId] = localPath;
            await _storage.saveDownloads(_downloadedIds);
            await _storage.saveLocalFilePath(movieId, localPath);
            LocalNotificationService.instance.showDownloadCompleteNotification(
              movieTitle: movie.title,
              movieId: movie.id,
            );
          }
          notifyListeners();
        } else {
          _downloadProgress[movieId] = next;
          notifyListeners();
        }
      },
    );
  }

  Future<void> removeDownload(String movieId) async {
    _downloadedIds.remove(movieId);
    _downloadProgress.remove(movieId);
    _downloadedFilePaths.remove(movieId);
    _downloadTimers[movieId]?.cancel();
    _downloadTimers.remove(movieId);
    await _storage.saveDownloads(_downloadedIds);
    await _storage.removeLocalFilePath(movieId);
    notifyListeners();
  }

  Future<void> clearAllDownloads() async {
    _downloadedIds.clear();
    for (final timer in _downloadTimers.values) {
      timer.cancel();
    }
    _downloadTimers.clear();
    _downloadProgress.clear();
    await _storage.saveDownloads(_downloadedIds);
    notifyListeners();
  }

  WatchHistoryItem? getWatchProgress(String movieId) {
    for (final item in _watchHistory) {
      if (item.movieId == movieId) return item;
    }
    return null;
  }

  void updateWatchProgress({
    required String movieId,
    required int watchedSeconds,
    required int totalSeconds,
  }) {
    final index = _watchHistory.indexWhere((e) => e.movieId == movieId);
    final updated = WatchHistoryItem(
      movieId: movieId,
      watchedSeconds: watchedSeconds,
      totalSeconds: totalSeconds > 0 ? totalSeconds : 600,
      lastWatchedAt: DateTime.now(),
    );
    if (index >= 0) {
      _watchHistory[index] = updated;
    } else {
      _watchHistory.insert(0, updated);
    }
    _storage.saveCachedWatchHistory(_watchHistory);
    notifyListeners();
  }

  void removeFromWatchHistory(String movieId) {
    _watchHistory.removeWhere((e) => e.movieId == movieId);
    _storage.saveCachedWatchHistory(_watchHistory);
    notifyListeners();
  }

  void clearWatchHistory() {
    _watchHistory.clear();
    _storage.saveCachedWatchHistory(_watchHistory);
    notifyListeners();
  }

  Future<void> addRecentSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;
    _recentSearches.removeWhere(
      (item) => item.toLowerCase() == trimmed.toLowerCase(),
    );
    _recentSearches.insert(0, trimmed);
    if (_recentSearches.length > 10) {
      _recentSearches = _recentSearches.sublist(0, 10);
    }
    await _storage.saveRecentSearches(_recentSearches);
    notifyListeners();
  }

  Future<void> removeRecentSearch(String query) async {
    _recentSearches.remove(query);
    await _storage.saveRecentSearches(_recentSearches);
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    _recentSearches.clear();
    await _storage.saveRecentSearches(_recentSearches);
    notifyListeners();
  }

  @override
  void dispose() {
    for (final timer in _downloadTimers.values) {
      timer.cancel();
    }
    _downloadTimers.clear();
    super.dispose();
  }
}
