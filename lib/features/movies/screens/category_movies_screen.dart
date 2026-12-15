import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../providers/movie_provider.dart';

/// Displays a full responsive movie grid for any selected Home/Free collection.
class CategoryMoviesScreen extends StatelessWidget {
  const CategoryMoviesScreen({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    final movies = context.watch<MovieProvider>().byCollectionTitle(title);
    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900
        ? 5
        : width >= 640
            ? 4
            : width >= 430
                ? 3
                : 2;

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: movies.isEmpty
            ? const EmptyStateWidget(
                icon: Icons.movie_outlined,
                title: 'No Titles Yet',
                subtitle: 'Check back soon for new releases in this category.',
              )
            : GridView.builder(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                itemCount: movies.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 14,
                  childAspectRatio: 0.56,
                ),
                itemBuilder: (context, index) {
                  final movie = movies[index];
                  return MoviePosterCard(
                    movie: movie,
                    width: double.infinity,
                    height: null,
                    showGenre: true,
                    onTap: () => context.push('/movie/${movie.id}'),
                  );
                },
              ),
      ),
    );
  }
}
