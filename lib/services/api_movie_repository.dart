import '../models/movie.dart';
import 'api_client.dart';
import 'api_constants.dart';
import 'mock_movie_repository.dart';
import 'storage_service.dart';

/// Production Laravel 13 Movie Repository connected to REST API backend
/// with stale-while-revalidate local DB caching.
class ApiMovieRepository implements MovieRepository {
  ApiMovieRepository({
    required this.apiClient,
    required this.storage,
  });

  final ApiClient apiClient;
  final StorageService storage;

  @override
  Future<List<Movie>> fetchAllMovies() async {
    try {
      final response = await apiClient.get(ApiConstants.movies);
      final data = response['data'];
      final List<dynamic> list = data is List
          ? data
          : (data is Map && data['movies'] is List
              ? data['movies'] as List
              : const []);

      final movies = list
          .map((item) => Movie.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

      if (movies.isNotEmpty) {
        await storage.saveCachedCatalog(movies);
      }
      return movies;
    } catch (_) {
      final cached = storage.getCachedCatalog();
      if (cached != null && cached.isNotEmpty) {
        return cached;
      }
      return const <Movie>[];
    }
  }

  /// Fetches curated Home collections from `GET /movies/home?limit=10`.
  Future<Map<String, List<Movie>>> fetchHomeCollections() async {
    try {
      final response = await apiClient.get(
        ApiConstants.homeMovies,
        queryParameters: {'limit': 10},
      );
      final data = response['data'] as Map<String, dynamic>;
      final collections = <String, List<Movie>>{};

      data.forEach((key, value) {
        if (value is List) {
          collections[key] = value
              .map((item) =>
                  Movie.fromJson(Map<String, dynamic>.from(item as Map)))
              .toList();
        } else if (key == 'sections' && value is List) {
          for (final section in value) {
            if (section is Map) {
              final cat = section['category'];
              final label = cat is Map && cat['label'] != null
                  ? cat['label'].toString()
                  : (section['label']?.toString() ?? 'Collection');
              final moviesList = section['movies'] as List<dynamic>? ?? const [];
              collections[label] = moviesList
                  .map((item) =>
                      Movie.fromJson(Map<String, dynamic>.from(item as Map)))
                  .toList();
            }
          }
        }
      });
      return collections;
    } catch (_) {
      return {};
    }
  }

  /// Fetches single movie details from `GET /movies/{id}`.
  Future<Movie?> fetchMovieById(String id) async {
    try {
      final response = await apiClient.get('${ApiConstants.movies}/$id');
      final data = response['data'] as Map<String, dynamic>;
      return Movie.fromJson(data);
    } catch (_) {
      final cached = storage.getCachedCatalog();
      if (cached != null) {
        for (final m in cached) {
          if (m.id == id) return m;
        }
      }
      return null;
    }
  }

  /// Searches movies using `GET /search`.
  Future<List<Movie>> searchMovies({
    String query = '',
    String? translator,
    String? genre,
    String? subscribeType,
    String? sort = 'popularity',
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'query': query,
        if (translator != null && translator != 'All') 'translator': translator,
        if (genre != null && genre != 'All') 'genre': genre,
        if (subscribeType != null) 'subscribe_type': subscribeType,
        if (sort != null) 'sort': sort,
      };

      final response = await apiClient.get(
        ApiConstants.search,
        queryParameters: queryParams,
      );
      final data = response['data'];
      final List<dynamic> list = data is List
          ? data
          : (data is Map && data['movies'] is List
              ? data['movies'] as List
              : const []);

      return list
          .map((item) => Movie.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// Fetches search suggestions from `GET /search/suggestions?query={q}`.
  Future<List<String>> fetchSearchSuggestions(String query) async {
    try {
      final response = await apiClient.get(
        ApiConstants.searchSuggestions,
        queryParameters: {'query': query},
      );
      final data = response['data'];
      if (data is List) {
        return List<String>.from(data);
      }
      if (data is Map && data['titles'] is List) {
        return List<String>.from(data['titles']);
      }
      return const [];
    } catch (_) {
      return const [];
    }
  }

  /// Fetches trending search keywords from `GET /search/trending`.
  Future<List<String>> fetchTrendingSearches() async {
    try {
      final response = await apiClient.get(ApiConstants.searchTrending);
      final data = response['data'];
      if (data is List) {
        return List<String>.from(data);
      }
      return const [];
    } catch (_) {
      return const [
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
    }
  }
}
