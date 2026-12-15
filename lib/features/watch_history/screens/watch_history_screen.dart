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

/// Dedicated Watch History screen showing previously watched titles, progress, and resume actions.
class WatchHistoryScreen extends StatelessWidget {
  const WatchHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<UserActivityProvider>();
    final movies = context.watch<MovieProvider>();
    final history = activity.watchHistory;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Watch History'),
        actions: [
          if (history.isNotEmpty)
            TextButton(
              onPressed: () {
                activity.clearWatchHistory();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Watch history cleared')),
                );
              },
              child: const Text(
                'Clear All',
                style: TextStyle(
                  color: AppColors.primaryAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: history.isEmpty
            ? EmptyStateWidget(
                icon: Icons.history_rounded,
                title: 'No Watch History Yet',
                subtitle:
                    'Movies you watch on INDIYAFLIX will appear here so you can easily resume anytime.',
                actionLabel: 'Explore Movies',
                onAction: () {
                  context.read<AppStateProvider>().setTabIndex(0);
                  context.go('/main');
                },
              )
            : ListView.separated(
                padding: const EdgeInsets.all(AppSpacing.pagePadding),
                itemCount: history.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final item = history[index];
                  final movie = movies.getById(item.movieId);
                  if (movie == null) return const SizedBox.shrink();

                  final pct = (item.progress * 100).round();

                  return Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/movie/${movie.id}'),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 112,
                              height: 140,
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
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          movie.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: theme.textTheme.titleMedium,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            activity.removeFromWatchHistory(
                                          movie.id,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        icon: const Icon(
                                          Icons.delete_outline_rounded,
                                          size: 20,
                                          color: AppColors.secondaryText,
                                        ),
                                        tooltip: 'Remove from history',
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Last watched ${AppFormatters.relativeTime(item.lastWatchedAt)}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        item.isCompleted
                                            ? 'Completed'
                                            : '$pct% watched',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w700,
                                          color: item.isCompleted
                                              ? AppColors.success
                                              : AppColors.primaryAccent,
                                        ),
                                      ),
                                      Text(
                                        '${AppFormatters.durationFromSeconds(item.watchedSeconds)} / ${AppFormatters.durationFromSeconds(item.totalSeconds)}',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(fontSize: 11),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: item.progress,
                                      minHeight: 5,
                                      backgroundColor: Colors.white12,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        item.isCompleted
                                            ? AppColors.success
                                            : AppColors.primaryAccent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  SizedBox(
                                    height: 36,
                                    child: ElevatedButton.icon(
                                      onPressed: () =>
                                          context.push('/player/${movie.id}'),
                                      style: ElevatedButton.styleFrom(
                                        minimumSize: const Size(0, 36),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 18,
                                      ),
                                      label: Text(
                                        item.isCompleted
                                            ? 'Watch Again'
                                            : 'Continue Watching',
                                        style: const TextStyle(fontSize: 12.5),
                                      ),
                                    ),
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
