import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/user_activity_provider.dart';

/// Dedicated My Favourites / Watchlist screen with direct Play, Details, and Remove actions.
class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<UserActivityProvider>();
    final movies = context.watch<MovieProvider>();
    final favMovies = activity.favouriteIds
        .map(movies.getById)
        .whereType<dynamic>()
        .toList();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('My Watchlist & Favourites')),
      body: SafeArea(
        child: favMovies.isEmpty
            ? EmptyStateWidget(
                icon: Icons.bookmark_border_rounded,
                title: 'Your Watchlist Is Empty',
                subtitle:
                    'Tap the bookmark icon on any movie to save it here for quick access.',
                actionLabel: 'Discover Movies',
                onAction: () {
                  context.read<AppStateProvider>().setTabIndex(0);
                  context.go('/main');
                },
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                itemCount: favMovies.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final movie = favMovies[index];
                  return Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: InkWell(
                      onTap: () => context.push('/movie/${movie.id}'),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 92,
                              height: 128,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  MovieArtworkImage(
                                    imageUrl: movie.posterUrl,
                                    title: movie.title,
                                    accentColors: movie.accentColors,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  Positioned(
                                    top: 6,
                                    left: 6,
                                    child: AccessBadge(
                                      isPremium: movie.isPremium,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    movie.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${movie.releaseYear} • ${AppFormatters.movieDuration(movie.durationMinutes)} • ${movie.fassararLabel}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    movie.genreLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.secondaryAccent,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          height: 36,
                                          child: ElevatedButton.icon(
                                            onPressed: () => context
                                                .push('/player/${movie.id}'),
                                            style: ElevatedButton.styleFrom(
                                              minimumSize: const Size(0, 36),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 10,
                                              ),
                                            ),
                                            icon: const Icon(
                                              Icons.play_arrow_rounded,
                                              size: 18,
                                            ),
                                            label: const Text(
                                              'Play',
                                              style: TextStyle(fontSize: 12.5),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      IconButton(
                                        onPressed: () {
                                          activity.toggleFavourite(movie.id);
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Removed "${movie.title}" from Favourites',
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.bookmark_remove_outlined,
                                          color: AppColors.error,
                                        ),
                                        tooltip: 'Remove from favourites',
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}
