/// Tracks a user's viewing progress for a specific movie.
class WatchHistoryItem {
  const WatchHistoryItem({
    required this.movieId,
    required this.watchedSeconds,
    required this.totalSeconds,
    required this.lastWatchedAt,
  });

  final String movieId;
  final int watchedSeconds;
  final int totalSeconds;
  final DateTime lastWatchedAt;

  double get progress {
    if (totalSeconds <= 0) return 0;
    return (watchedSeconds / totalSeconds).clamp(0.0, 1.0);
  }

  int get remainingSeconds => (totalSeconds - watchedSeconds).clamp(0, totalSeconds);

  bool get isCompleted => progress >= 0.95;

  WatchHistoryItem copyWith({
    int? watchedSeconds,
    int? totalSeconds,
    DateTime? lastWatchedAt,
  }) {
    return WatchHistoryItem(
      movieId: movieId,
      watchedSeconds: watchedSeconds ?? this.watchedSeconds,
      totalSeconds: totalSeconds ?? this.totalSeconds,
      lastWatchedAt: lastWatchedAt ?? this.lastWatchedAt,
    );
  }

  factory WatchHistoryItem.fromJson(Map<String, dynamic> json) {
    return WatchHistoryItem(
      movieId: json['movie_id']?.toString() ?? json['movieId']?.toString() ?? '',
      watchedSeconds: json['watched_seconds'] ?? json['watchedSeconds'] ?? 0,
      totalSeconds: json['total_seconds'] ?? json['totalSeconds'] ?? 0,
      lastWatchedAt: json['last_watched_at'] != null
          ? DateTime.parse(json['last_watched_at'].toString())
          : (json['lastWatchedAt'] != null
              ? DateTime.parse(json['lastWatchedAt'].toString())
              : DateTime.now()),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'movie_id': movieId,
      'watched_seconds': watchedSeconds,
      'total_seconds': totalSeconds,
      'last_watched_at': lastWatchedAt.toIso8601String(),
    };
  }
}
