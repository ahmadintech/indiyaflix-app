import 'package:material_ui/material_ui.dart';

/// Represents a single episode within a TV Series playlist.
class Episode {
  const Episode({
    required this.id,
    required this.episodeNumber,
    required this.seasonNumber,
    required this.title,
    required this.description,
    required this.durationMinutes,
    required this.videoUrl,
    this.thumbnailUrl,
  });

  final String id;
  final int episodeNumber;
  final int seasonNumber;
  final String title;
  final String description;
  final int durationMinutes;
  final String videoUrl;
  final String? thumbnailUrl;

  String get durationLabel => '$durationMinutes min';
  String get episodeCode => 'S${seasonNumber}E${episodeNumber}';

  String? get youtubeVideoId {
    final uri = Uri.tryParse(videoUrl.trim());
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      return (id != null && id.isNotEmpty) ? id : null;
    }
    if (host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments.first == 'embed' ||
              uri.pathSegments.first == 'shorts' ||
              uri.pathSegments.first == 'live')) {
        return uri.pathSegments[1];
      }
    }
    return null;
  }

  bool get isYouTubeUrl => youtubeVideoId != null;

  factory Episode.fromJson(Map<String, dynamic> json) {
    return Episode(
      id: json['id']?.toString() ?? '',
      episodeNumber: json['episode_number'] ?? json['episodeNumber'] ?? 1,
      seasonNumber: json['season_number'] ?? json['seasonNumber'] ?? 1,
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      durationMinutes: json['duration_minutes'] ?? json['durationMinutes'] ?? 0,
      videoUrl: json['video_url'] ?? json['videoUrl'] ?? '',
      thumbnailUrl: json['thumbnail_url'] ?? json['thumbnailUrl'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'episode_number': episodeNumber,
      'season_number': seasonNumber,
      'title': title,
      'description': description,
      'duration_minutes': durationMinutes,
      'video_url': videoUrl,
      'thumbnail_url': thumbnailUrl,
    };
  }
}

/// Core domain model representing a streamable Indian-Hausa movie or series on INDIYAFLIX.
class Movie {
  const Movie({
    required this.id,
    required this.title,
    required this.description,
    required this.posterUrl,
    required this.backdropUrl,
    required this.videoUrl,
    required this.releaseYear,
    required this.durationMinutes,
    required this.genres,
    required this.categories,
    required this.translator,
    required this.isPremium,
    required this.language,
    required this.subtitles,
    required this.maturityRating,
    required this.qualityOptions,
    required this.accentColors,
    this.episodes,
    this.originalTitle = 'Indian Cinema • Fassarar Hausa',
    this.fileSizeLabel = '1.1 GB',
    this.viewsCount = 0,
    this.isFeatured = false,
    this.isTrending = false,
    this.isPopular = false,
    this.isRecentlyAdded = false,
    this.isRecommended = false,
    this.isNewRelease = false,
    this.trailerDurationSeconds = 120,
  });

  final String id;
  final String title;
  final String description;
  final String posterUrl;
  final String backdropUrl;
  final String videoUrl;
  final int releaseYear;
  final int durationMinutes;
  final List<String> genres;
  final List<String> categories;

  /// Hausa dubbing/translation studio (e.g., Algaita, Sultan, Mega, Yusuf Zamani, Fikira).
  final String translator;
  final String originalTitle;
  final bool isPremium;
  final String language;
  final List<String> subtitles;
  final String maturityRating;
  final List<String> qualityOptions;
  final List<Color> accentColors;
  final String fileSizeLabel;
  final int viewsCount;
  final bool isFeatured;
  final bool isTrending;
  final bool isPopular;
  final bool isRecentlyAdded;
  final bool isRecommended;
  final bool isNewRelease;
  final int trailerDurationSeconds;

  /// List of episodes when this content is a TV Series.
  final List<Episode>? episodes;

  bool get isSeries => episodes != null && episodes!.isNotEmpty;
  int get totalEpisodes => episodes?.length ?? 0;

  bool get isFree => !isPremium;

  String get primaryGenre => genres.isNotEmpty ? genres.first : 'Action';
  String get genreLabel => genres.take(3).join(' • ');
  String get translatorBadge => translator.toUpperCase();
  String get fassararLabel => 'Fassarar $translator';

  /// Extracts a YouTube 11-character video ID when [videoUrl] points to YouTube.
  String? get youtubeVideoId {
    final uri = Uri.tryParse(videoUrl.trim());
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (host.contains('youtu.be')) {
      final id = uri.pathSegments.isNotEmpty ? uri.pathSegments.first : null;
      return (id != null && id.isNotEmpty) ? id : null;
    }
    if (host.contains('youtube.com')) {
      final v = uri.queryParameters['v'];
      if (v != null && v.isNotEmpty) return v;
      if (uri.pathSegments.length >= 2 &&
          (uri.pathSegments.first == 'embed' ||
              uri.pathSegments.first == 'shorts' ||
              uri.pathSegments.first == 'live')) {
        return uri.pathSegments[1];
      }
    }
    return null;
  }

  bool get isYouTubeUrl => youtubeVideoId != null;

  String? get youtubeEmbedUrl {
    final id = youtubeVideoId;
    if (id == null) return null;
    return 'https://www.youtube.com/embed/$id?autoplay=1&playsinline=1&rel=0&modestbranding=1&fs=1';
  }

  factory Movie.fromJson(Map<String, dynamic> json) {
    final rawAccent = json['accent_colors'] as List<dynamic>? ??
        json['accentColors'] as List<dynamic>?;
    final colorsList = rawAccent != null
        ? rawAccent
            .map((c) => c is int
                ? Color(c)
                : (c is String
                    ? Color(int.parse(c.replaceFirst('#', '0xFF')))
                    : const Color(0xFF991B1B)))
            .toList()
        : const [Color(0xFF991B1B), Color(0xFF1E1B4B)];

    final rawEpisodes = json['episodes'] as List<dynamic>?;
    final parsedEpisodes = rawEpisodes != null
        ? rawEpisodes
            .map((e) => Episode.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList()
        : null;

    final rawGenres = json['genres'] as List<dynamic>? ??
        json['genre_names'] as List<dynamic>?;
    final List<String> parsedGenres = [];
    if (rawGenres != null) {
      for (final g in rawGenres) {
        if (g is String && g.isNotEmpty) {
          parsedGenres.add(g);
        } else if (g is Map && g['name'] != null) {
          parsedGenres.add(g['name'].toString());
        }
      }
    }

    final rawCategories = json['categories'] as List<dynamic>?;
    final List<String> parsedCategories = [];
    if (rawCategories != null) {
      for (final c in rawCategories) {
        if (c is String && c.isNotEmpty) {
          parsedCategories.add(c);
        } else if (c is Map && c['label'] != null) {
          parsedCategories.add(c['label'].toString());
        } else if (c is Map && c['name'] != null) {
          parsedCategories.add(c['name'].toString());
        }
      }
    }

    final String parsedTranslator;
    final rawTranslator = json['translator'];
    if (rawTranslator is Map && rawTranslator['name'] != null) {
      parsedTranslator = rawTranslator['name'].toString();
    } else if (json['translator_name'] != null) {
      parsedTranslator = json['translator_name'].toString();
    } else if (rawTranslator is String && rawTranslator.isNotEmpty) {
      parsedTranslator = rawTranslator;
    } else {
      parsedTranslator = 'Algaita';
    }

    const fallbackImg = 'https://i.ytimg.com/vi/-3mNBIBAack/hqdefault.jpg';
    final rawPoster = (json['poster_url'] ?? json['posterUrl'])?.toString();
    final rawBackdrop = (json['backdrop_url'] ?? json['backdropUrl'])?.toString();
    final rawVideo = (json['video_url'] ?? json['videoUrl'])?.toString() ?? '';

    final posterUrl = (rawPoster != null && rawPoster.trim().isNotEmpty && rawPoster != 'null') ? rawPoster.trim() : fallbackImg;
    final backdropUrl = (rawBackdrop != null && rawBackdrop.trim().isNotEmpty && rawBackdrop != 'null') ? rawBackdrop.trim() : posterUrl;
    final videoUrl = (rawVideo.trim().isNotEmpty && rawVideo != 'null')
        ? rawVideo.trim()
        : 'https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4';

    return Movie(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'INDIYAFLIX Film',
      description: json['description']?.toString() ?? 'Indian-Hausa cinema release.',
      posterUrl: posterUrl,
      backdropUrl: backdropUrl,
      videoUrl: videoUrl,
      releaseYear: (json['release_year'] is int)
          ? json['release_year'] as int
          : (int.tryParse(json['release_year']?.toString() ?? '') ?? 2026),
      durationMinutes: (json['duration_minutes'] is int)
          ? json['duration_minutes'] as int
          : (int.tryParse(json['duration_minutes']?.toString() ?? '') ?? 90),
      genres: parsedGenres,
      categories: parsedCategories,
      translator: parsedTranslator,
      originalTitle: json['original_title']?.toString() ??
          json['originalTitle']?.toString() ??
          'Indian Cinema • Fassarar Hausa',
      isPremium: json['is_premium'] == true || json['subscribe_type'] == 'premium',
      language: json['language']?.toString() ?? 'Hausa Dubbed (Indian)',
      subtitles: json['subtitles'] is List
          ? List<String>.from(json['subtitles'])
          : const ['Hausa', 'English'],
      maturityRating:
          json['maturity_rating']?.toString() ?? json['maturityRating']?.toString() ?? '16+',
      qualityOptions: json['quality_options'] is List
          ? List<String>.from(json['quality_options'])
          : const ['360p', '720p HD', '1080p Full HD'],
      accentColors: colorsList,
      fileSizeLabel:
          json['file_size_label']?.toString() ?? json['fileSizeLabel']?.toString() ?? '1.1 GB',
      viewsCount: (json['views_count'] is int)
          ? json['views_count'] as int
          : (int.tryParse(json['views_count']?.toString() ?? '') ?? 0),
      isFeatured: json['is_featured'] == true,
      isTrending: json['is_trending'] == true,
      isPopular: json['is_popular'] == true,
      isRecentlyAdded: json['is_recently_added'] == true,
      isRecommended: json['is_recommended'] == true,
      isNewRelease: json['is_new_release'] == true,
      trailerDurationSeconds: (json['trailer_duration_seconds'] is int)
          ? json['trailer_duration_seconds'] as int
          : 120,
      episodes: parsedEpisodes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'poster_url': posterUrl,
      'backdrop_url': backdropUrl,
      'video_url': videoUrl,
      'release_year': releaseYear,
      'duration_minutes': durationMinutes,
      'genres': genres,
      'categories': categories,
      'translator': translator,
      'original_title': originalTitle,
      'is_premium': isPremium,
      'language': language,
      'subtitles': subtitles,
      'maturity_rating': maturityRating,
      'quality_options': qualityOptions,
      'file_size_label': fileSizeLabel,
      'views_count': viewsCount,
      'is_featured': isFeatured,
      'is_trending': isTrending,
      'is_popular': isPopular,
      'is_recently_added': isRecentlyAdded,
      'is_recommended': isRecommended,
      'is_new_release': isNewRelease,
      'trailer_duration_seconds': trailerDurationSeconds,
      'episodes': episodes?.map((e) => e.toJson()).toList(),
    };
  }
}
