import 'package:material_ui/material_ui.dart';
import '../models/movie.dart';
import '../services/mock_movie_repository.dart';
import '../services/storage_service.dart';

enum MovieAccessFilter { all, freeOnly, premiumOnly }

enum MovieSortOption { popularity, newest }

/// Provides Indian-Hausa movie catalog collections, translator studio categories,
/// search, filtering, and recommendations.
class MovieProvider extends ChangeNotifier {
  MovieProvider(this._repository, [this._storage]) {
    final cached = _storage?.getCachedCatalog();
    if (cached != null && cached.isNotEmpty) {
      _movies = cached;
    }
    refreshCatalog();
  }

  final MovieRepository _repository;
  final StorageService? _storage;

  List<Movie> _movies = [];
  bool _isLoading = false;
  String? _error;

  List<Movie> get allMovies => _movies;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> refreshCatalog() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final fetched = await _repository.fetchAllMovies();
      if (fetched.isNotEmpty) {
        fetched.sort((a, b) {
          final aId = int.tryParse(a.id) ?? 0;
          final bId = int.tryParse(b.id) ?? 0;
          if (aId > 0 && bId > 0) return bId.compareTo(aId);
          return 0;
        });
        _movies = fetched;
        await _storage?.saveCachedCatalog(_movies);
      }
    } catch (_) {
      _error = 'Unable to load movies. Pull down to retry.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Movie? getById(String id) {
    for (final m in _movies) {
      if (m.id == id) return m;
    }
    return null;
  }

  // Translation Studios (Fassarar Hausa Categories matching real studios)
  List<String> get translators => const [
        'Algaita',
        'Sultan',
        'Mega',
        'Yusuf Zamani',
        'Fikira',
      ];

  List<Movie> byTranslator(String studio) {
    final target = studio.trim().toLowerCase();
    return _movies
        .where((m) => m.translator.toLowerCase() == target)
        .toList(growable: false);
  }

  List<Movie> get algaitaMovies => byTranslator('Algaita');
  List<Movie> get sultanMovies => byTranslator('Sultan');
  List<Movie> get megaMovies => byTranslator('Mega');
  List<Movie> get yusufZamaniMovies => byTranslator('Yusuf Zamani');
  List<Movie> get fikiraMovies => byTranslator('Fikira');

  // Hero & Core Home Collections with smart API fallback
  List<Movie> get featuredMovies {
    final list = _movies.where((m) => m.isFeatured).toList(growable: false);
    return list.isNotEmpty ? list : _movies.take(6).toList();
  }

  List<Movie> get newReleases {
    final list = List<Movie>.from(_movies);
    list.sort((a, b) {
      final aId = int.tryParse(a.id) ?? 0;
      final bId = int.tryParse(b.id) ?? 0;
      if (aId > 0 && bId > 0) return bId.compareTo(aId);
      return b.releaseYear.compareTo(a.releaseYear);
    });
    return list;
  }

  List<Movie> get trendingNow {
    final list = _movies.where((m) => m.isTrending || m.isPopular).toList(growable: false);
    return list.isNotEmpty ? list : _movies;
  }

  List<Movie> get popularMovies {
    final list = _movies.where((m) => m.isPopular).toList(growable: false);
    return list.isNotEmpty ? list : _movies;
  }

  List<Movie> get recentlyAdded {
    final list = _movies.where((m) => m.isRecentlyAdded).toList(growable: false);
    return list.isNotEmpty ? list : _movies;
  }

  List<Movie> get recommendedForYou {
    final list = _movies.where((m) => m.isRecommended).toList(growable: false);
    return list.isNotEmpty ? list : _movies;
  }

  List<Movie> get actionAndAdventure => _byGenreAny(['Action', 'Adventure']);
  List<Movie> get comedy => _byGenreAny(['Comedy']);
  List<Movie> get drama => _byGenreAny(['Drama']);
  List<Movie> get romance => _byGenreAny(['Romance']);
  List<Movie> get horrorAndThriller => _byGenreAny(['Horror', 'Thriller']);

  // Free Movies Section Collections
  List<Movie> get allFreeMovies =>
      _movies.where((m) => m.isFree).toList(growable: false);

  List<Movie> get recentlyAddedFree => _movies
      .where((m) => m.isFree && (m.isRecentlyAdded || m.isNewRelease))
      .toList(growable: false);

  List<Movie> get popularFree {
    final list = _movies.where((m) => m.isFree).toList();
    list.sort((a, b) => b.viewsCount.compareTo(a.viewsCount));
    return list;
  }

  List<Movie> get trendingFree =>
      _movies.where((m) => m.isFree && (m.isTrending || m.isPopular)).toList();

  List<String> get allGenres {
    final set = <String>{};
    for (final m in _movies) {
      set.addAll(m.genres);
    }
    return set.toList()..sort();
  }

  List<String> get freeGenres {
    final set = <String>{};
    for (final m in allFreeMovies) {
      set.addAll(m.genres);
    }
    return set.toList()..sort();
  }

  List<String> get trendingSearches => const [
        'Dan Tawaye',
        'Magauci',
        'Danfara',
        'Sarki',
        'Algaita',
        'Sultan',
        'Mega',
        'Yusuf Zamani',
        'Fikira',
      ];

  List<Movie> _byGenreAny(List<String> targets) {
    final lower = targets.map((e) => e.toLowerCase()).toSet();
    return _movies
        .where((m) => m.genres.any((g) => lower.contains(g.toLowerCase())))
        .toList(growable: false);
  }

  List<Movie> byCollectionTitle(String title) {
    switch (title) {
      case 'New Releases':
      case 'New Movie Releases':
        return newReleases;
      case 'Trending Now':
        return trendingNow;
      case 'Popular Movies':
        return popularMovies;
      case 'Recently Added':
        return recentlyAdded;
      case 'Recommended For You':
        return recommendedForYou;
      case 'Algaita':
      case 'Algaita Translations':
      case 'Fassarar Algaita':
        return algaitaMovies;
      case 'Sultan':
      case 'Sultan Translations':
      case 'Fassarar Sultan':
        return sultanMovies;
      case 'Mega':
      case 'Mega Translations':
      case 'Fassarar Mega':
        return megaMovies;
      case 'Yusuf Zamani':
      case 'Fassarar Yusuf Zamani':
        return yusufZamaniMovies;
      case 'Fikira':
      case 'Fikira Translations':
      case 'Fassarar Fikira':
        return fikiraMovies;
      case 'Action & Adventure':
        return actionAndAdventure;
      case 'Comedy':
        return comedy;
      case 'Drama':
        return drama;
      case 'Romance':
        return romance;
      case 'Horror & Thriller':
      case 'Horror':
      case 'Thriller':
        return horrorAndThriller;
      case 'Free Movies':
        return allFreeMovies;
      case 'Recently Added Free':
        return recentlyAddedFree;
      case 'Popular Free Movies':
        return popularFree;
      case 'Trending Free Movies':
        return trendingFree;
      default:
        final studioMatches = byTranslator(title);
        if (studioMatches.isNotEmpty) return studioMatches;
        final genreMatches = _byGenreAny([title]);
        if (genreMatches.isNotEmpty) return genreMatches;
        return _movies;
    }
  }

  List<Movie> moreLikeThis(Movie movie) {
    final targetGenres = movie.genres.toSet();
    final others = _movies.where((m) => m.id != movie.id).toList();
    others.sort((a, b) {
      final aMatches = a.genres.where(targetGenres.contains).length +
          (a.translator == movie.translator ? 2 : 0);
      final bMatches = b.genres.where(targetGenres.contains).length +
          (b.translator == movie.translator ? 2 : 0);
      if (bMatches != aMatches) return bMatches.compareTo(aMatches);
      return b.viewsCount.compareTo(a.viewsCount);
    });
    return others.take(8).toList(growable: false);
  }

  /// Comprehensive search by title, translation studio (Algaita, Sultan, etc.), genre, and category.
  List<Movie> searchMovies({
    String query = '',
    MovieAccessFilter accessFilter = MovieAccessFilter.all,
    MovieSortOption sortOption = MovieSortOption.popularity,
    String? genreFilter,
    String? translatorFilter,
  }) {
    final q = query.trim().toLowerCase();
    var results = _movies.where((movie) {
      if (accessFilter == MovieAccessFilter.freeOnly && movie.isPremium) {
        return false;
      }
      if (accessFilter == MovieAccessFilter.premiumOnly && movie.isFree) {
        return false;
      }
      if (genreFilter != null &&
          genreFilter.isNotEmpty &&
          genreFilter != 'All' &&
          !movie.genres.any((g) => g.toLowerCase() == genreFilter.toLowerCase())) {
        return false;
      }
      if (translatorFilter != null &&
          translatorFilter.isNotEmpty &&
          translatorFilter != 'All' &&
          movie.translator.toLowerCase() != translatorFilter.toLowerCase()) {
        return false;
      }
      if (q.isEmpty) return true;

      final inTitle = movie.title.toLowerCase().contains(q);
      final inTranslator = movie.translator.toLowerCase().contains(q) ||
          movie.fassararLabel.toLowerCase().contains(q);
      final inGenre = movie.genres.any((g) => g.toLowerCase().contains(q));
      final inCategory = movie.categories.any((c) => c.toLowerCase().contains(q));
      final inAccess =
          (q == 'free' && movie.isFree) || (q == 'premium' && movie.isPremium);

      return inTitle || inTranslator || inGenre || inCategory || inAccess;
    }).toList();

    switch (sortOption) {
      case MovieSortOption.popularity:
        results.sort((a, b) => b.viewsCount.compareTo(a.viewsCount));
      case MovieSortOption.newest:
        results.sort((a, b) {
          final yearDiff = b.releaseYear.compareTo(a.releaseYear);
          if (yearDiff != 0) return yearDiff;
          return (b.isNewRelease ? 1 : 0).compareTo(a.isNewRelease ? 1 : 0);
        });
    }

    return results;
  }

  List<String> getSearchSuggestions(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    final suggestions = <String>{};

    for (final t in translators) {
      if (t.toLowerCase().contains(q)) suggestions.add(t);
    }
    for (final m in _movies) {
      if (m.title.toLowerCase().contains(q)) suggestions.add(m.title);
      for (final g in m.genres) {
        if (g.toLowerCase().contains(q)) suggestions.add(g);
      }
    }
    return suggestions.take(6).toList(growable: false);
  }
}
