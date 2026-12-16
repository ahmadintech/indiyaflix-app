import '../models/movie.dart';

/// Abstract repository interface ready to swap with a REST/GraphQL backend.
abstract class MovieRepository {
  Future<List<Movie>> fetchAllMovies();
}

/// Production movie repository interface implementation.
class MockMovieRepository implements MovieRepository {
  @override
  Future<List<Movie>> fetchAllMovies() async {
    return const [];
  }

  static List<Movie> get syncCatalog => const [];
}
