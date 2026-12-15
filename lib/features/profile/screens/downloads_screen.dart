import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../models/movie.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/user_activity_provider.dart';

/// Dedicated Downloaded Movies screen for finding, managing, and playing saved offline content
/// in the standard player.
class DownloadsScreen extends StatelessWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final activity = context.watch<UserActivityProvider>();
    final movies = context.watch<MovieProvider>();
    final downloaded =
        activity.downloadedIds.map(movies.getById).whereType<Movie>().toList();
    final downloadingProgress = activity.downloadProgress;
    final theme = Theme.of(context);

    final totalSizeGb = downloaded.fold<double>(
      0.0,
      (acc, m) {
        final raw = m.fileSizeLabel.replaceAll(RegExp(r'[^0-9.]'), '');
        final val = double.tryParse(raw) ?? 1.0;
        return acc + val;
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Downloaded Movies'),
        actions: [
          if (downloaded.isNotEmpty) ...[
            TextButton.icon(
              onPressed: () => _confirmClearAll(context, activity),
              icon: const Icon(
                Icons.delete_sweep_rounded,
                size: 18,
                color: AppColors.error,
              ),
              label: const Text(
                'Clear All',
                style: TextStyle(
                  color: AppColors.error,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
      body: LightPatternBackground(
        child: SafeArea(
          child: downloaded.isEmpty && downloadingProgress.isEmpty
              ? EmptyStateWidget(
                  icon: Icons.download_for_offline_outlined,
                  title: 'No Downloaded Movies Yet',
                  subtitle:
                      'Tap Download on any Indian-Hausa movie to save it here and watch anytime without internet.',
                  actionLabel: 'Explore Movies',
                  onAction: () {
                    context.read<AppStateProvider>().setTabIndex(1);
                    context.go('/main');
                  },
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(AppSpacing.pagePadding),
                  itemCount: downloaded.length + downloadingProgress.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFFECFDF5), Color(0xFFFFFFFF)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(
                            color: AppColors.success.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.offline_pin_rounded,
                                color: Color(0xFF15803D),
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Offline Library Ready',
                                    style:
                                        theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${downloaded.length} ${downloaded.length == 1 ? 'movie' : 'movies'} saved • Tap any movie to stream offline',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Active Downloading Items
                    final activeDownloadingEntries = downloadingProgress.entries.toList();
                    if (index <= activeDownloadingEntries.length) {
                      final entry = activeDownloadingEntries[index - 1];
                      final movie = movies.getById(entry.key);
                      final progress = entry.value;

                      return Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryAccent.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                          border: Border.all(
                            color: AppColors.primaryAccent.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 120,
                              height: 80,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: movie != null
                                    ? MovieArtworkImage(
                                        imageUrl: movie.backdropUrl,
                                        title: movie.title,
                                        accentColors: movie.accentColors,
                                      )
                                    : Container(color: Colors.black12),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    movie?.title ?? 'Downloading...',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(
                                    value: progress,
                                    color: AppColors.primaryAccent,
                                    backgroundColor: AppColors.primaryAccent.withValues(alpha: 0.2),
                                    minHeight: 6,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Downloading to Phone Storage • ${(progress * 100).round()}%',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: AppColors.primaryAccent,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              onPressed: () {
                                if (movie != null) {
                                  activity.toggleDownload(movie);
                                }
                              },
                              icon: const Icon(Icons.cancel_rounded, color: AppColors.mutedText),
                              tooltip: 'Cancel download',
                            ),
                          ],
                        ),
                      );
                    }

                    final movieIndex = index - 1 - activeDownloadingEntries.length;
                    final movie = downloaded[movieIndex];

                    return Material(
                      color: theme.colorScheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                        side: BorderSide(color: theme.colorScheme.outline),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => context.push('/player/${movie.id}'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              // Expanded Poster Artwork with Big Red Play Overlay Button
                              SizedBox(
                                width: 124,
                                height: 84,
                                child: Stack(
                                  fit: StackFit.expand,
                                  alignment: Alignment.center,
                                  children: [
                                    MovieArtworkImage(
                                      imageUrl: movie.backdropUrl,
                                      title: movie.title,
                                      accentColors: movie.accentColors,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    Container(
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    Positioned(
                                      top: 6,
                                      left: 6,
                                      child: AccessBadge(
                                        isPremium: movie.isPremium,
                                      ),
                                    ),
                                    Center(
                                      child: Container(
                                        width: 40,
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryAccent,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: AppColors.primaryAccent
                                                  .withValues(alpha: 0.4),
                                              blurRadius: 10,
                                              offset: const Offset(0, 3),
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: const Icon(
                                          Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 26,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),

                              // Larger Card Content & Metadata
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      movie.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium?.copyWith(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Row(
                                      children: [
                                        TranslatorBadge(
                                          translator: movie.translator,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            '${AppFormatters.movieDuration(movie.durationMinutes)} • ${movie.fileSizeLabel}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodySmall?.copyWith(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.offline_pin_rounded,
                                          color: AppColors.success,
                                          size: 15,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Saved on phone',
                                          style: theme.textTheme.bodySmall?.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              // Delete Action Only (Single Play icon is on thumbnail)
                              IconButton(
                                onPressed: () {
                                  activity.removeDownload(movie.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Removed "${movie.title}" from downloads',
                                      ),
                                    ),
                                  );
                                },
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  color: AppColors.error,
                                  size: 22,
                                ),
                                tooltip: 'Delete download',
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }

  Future<void> _confirmClearAll(
    BuildContext context,
    UserActivityProvider activity,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear All Downloads?'),
        content: const Text(
          'This will delete all saved movies from your device storage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Clear All',
              style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await activity.clearAllDownloads();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cleared all downloaded movies from storage')),
        );
      }
    }
  }
}
