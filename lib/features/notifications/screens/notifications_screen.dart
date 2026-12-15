import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../models/app_notification.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../services/local_notification_service.dart';

/// Notifications & New Movie Releases center showing film posters for new drops,
/// category filters, and a Test Phone Notification trigger for the device drawer.
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

enum _NotificationFilter { all, newReleases, subscription, unread }

class _NotificationsScreenState extends State<NotificationsScreen> {
  _NotificationFilter _filter = _NotificationFilter.all;
  bool _isSendingTest = false;
  int _testMovieIndex = 0;

  IconData _categoryIcon(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.newRelease:
        return Icons.local_movies_rounded;
      case NotificationCategory.recentlyAdded:
        return Icons.new_releases_rounded;
      case NotificationCategory.subscription:
        return Icons.workspace_premium_rounded;
      case NotificationCategory.payment:
        return Icons.receipt_long_rounded;
      case NotificationCategory.promotion:
        return Icons.campaign_rounded;
    }
  }

  Color _categoryColor(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.newRelease:
        return AppColors.primaryAccent;
      case NotificationCategory.recentlyAdded:
        return AppColors.success;
      case NotificationCategory.subscription:
        return AppColors.secondaryAccent;
      case NotificationCategory.payment:
        return AppColors.info;
      case NotificationCategory.promotion:
        return const Color(0xFFA855F7);
    }
  }

  String _categoryLabel(NotificationCategory category) {
    switch (category) {
      case NotificationCategory.newRelease:
        return 'NEW RELEASE';
      case NotificationCategory.recentlyAdded:
        return 'FREE DROP';
      case NotificationCategory.subscription:
        return 'SUBSCRIPTION';
      case NotificationCategory.payment:
        return 'PAYMENT';
      case NotificationCategory.promotion:
        return 'OFFER';
    }
  }

  List<AppNotification> _filteredItems(NotificationProvider provider) {
    switch (_filter) {
      case _NotificationFilter.all:
        return provider.notifications;
      case _NotificationFilter.newReleases:
        return provider.newReleaseNotifications;
      case _NotificationFilter.subscription:
        return provider.subscriptionNotifications;
      case _NotificationFilter.unread:
        return provider.notifications.where((n) => !n.isRead).toList();
    }
  }

  void _openNotification(
    BuildContext context,
    NotificationProvider provider,
    AppNotification n,
  ) {
    provider.markAsRead(n.id);
    if (n.relatedMovieId != null) {
      context.push('/movie/${n.relatedMovieId}');
    } else if (n.actionRoute == '/my-subscription') {
      context.push('/my-subscription');
    } else if (n.actionRoute == '/premium') {
      context.read<AppStateProvider>().setTabIndex(2);
      context.go('/main');
    }
  }

  Future<void> _sendTestPhoneNotification() async {
    if (_isSendingTest) return;
    final movies = context.read<MovieProvider>();
    final provider = context.read<NotificationProvider>();
    final candidates =
        movies.newReleases.isNotEmpty ? movies.newReleases : movies.allMovies;
    if (candidates.isEmpty) return;

    final movie = candidates[_testMovieIndex % candidates.length];
    _testMovieIndex++;

    setState(() => _isSendingTest = true);

    await LocalNotificationService.instance.showNewMovieReleaseNotification(
      movie,
    );

    provider.addNotification(
      AppNotification(
        id: 'test_${DateTime.now().millisecondsSinceEpoch}',
        title: 'New Release: ${movie.title} (${movie.fassararLabel})',
        body:
            'Just dropped! Stream "${movie.title}" (${movie.releaseYear}) ${movie.isPremium ? 'in HD with your plan' : 'free right now'} on INDIYAFLIX.',
        category: NotificationCategory.newRelease,
        createdAt: DateTime.now(),
        isRead: false,
        relatedMovieId: movie.id,
      ),
    );

    if (!mounted) return;
    setState(() => _isSendingTest = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Phone drawer notification sent for "${movie.title}"'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<NotificationProvider>();
    final movies = context.watch<MovieProvider>();
    final items = _filteredItems(provider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications & Releases'),
        actions: [
          if (provider.unreadCount > 0)
            TextButton(
              onPressed: provider.markAllAsRead,
              child: const Text(
                'Mark All Read',
                style: TextStyle(
                  color: AppColors.primaryAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
      body: LightPatternBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Filter Chips
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding,
                    vertical: 6,
                  ),
                  children: [
                    _FilterChip(
                      label: 'All (${provider.notifications.length})',
                      selected: _filter == _NotificationFilter.all,
                      onTap: () =>
                          setState(() => _filter = _NotificationFilter.all),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label:
                          'New Releases (${provider.newReleaseNotifications.length})',
                      selected: _filter == _NotificationFilter.newReleases,
                      onTap: () => setState(
                        () => _filter = _NotificationFilter.newReleases,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Subscription',
                      selected: _filter == _NotificationFilter.subscription,
                      onTap: () => setState(
                        () => _filter = _NotificationFilter.subscription,
                      ),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Unread (${provider.unreadCount})',
                      selected: _filter == _NotificationFilter.unread,
                      onTap: () =>
                          setState(() => _filter = _NotificationFilter.unread),
                    ),
                  ],
                ),
              ),

              // Test Phone Drawer Notification Button Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  4,
                  AppSpacing.pagePadding,
                  6,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(
                      color: AppColors.primaryAccent.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_rounded,
                        size: 18,
                        color: AppColors.primaryAccent,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Preview a live new-movie alert in your phone drawer',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        key: const Key('test_phone_notification_btn'),
                        onPressed:
                            _isSendingTest ? null : _sendTestPhoneNotification,
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(0, 30),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          textStyle: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: Text(
                          _isSendingTest ? 'Sending...' : 'Test Alert',
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: items.isEmpty
                    ? const EmptyStateWidget(
                        icon: Icons.notifications_off_outlined,
                        title: 'All Caught Up',
                        subtitle:
                            'New Indian-Hausa movie releases, payment confirmations, and subscription alerts will appear here.',
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.pagePadding,
                          6,
                          AppSpacing.pagePadding,
                          24,
                        ),
                        itemCount: items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final n = items[index];
                          final color = _categoryColor(n.category);
                          final relatedMovie = n.relatedMovieId != null
                              ? movies.getById(n.relatedMovieId!)
                              : null;
                          final showMoviePoster = relatedMovie != null &&
                              (n.category == NotificationCategory.newRelease ||
                                  n.category ==
                                      NotificationCategory.recentlyAdded);

                          return Dismissible(
                            key: ValueKey(n.id),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) =>
                                provider.removeNotification(n.id),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: AppColors.error.withValues(alpha: 0.2),
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusLg),
                              ),
                              child: const Icon(
                                Icons.delete_outline_rounded,
                                color: AppColors.error,
                              ),
                            ),
                            child: InkWell(
                              onTap: () =>
                                  _openNotification(context, provider, n),
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                              child: Container(
                                padding: const EdgeInsets.all(13),
                                decoration: BoxDecoration(
                                  color: n.isRead
                                      ? theme.colorScheme
                                          .surfaceContainerHighest
                                          .withValues(alpha: 0.65)
                                      : theme
                                          .colorScheme.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusLg,
                                  ),
                                  border: Border.all(
                                    color: n.isRead
                                        ? theme.colorScheme.outline
                                            .withValues(alpha: 0.5)
                                        : color.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (showMoviePoster)
                                      SizedBox(
                                        key: Key(
                                          'notification_movie_poster_${n.id}',
                                        ),
                                        width: 54,
                                        height: 76,
                                        child: MovieArtworkImage(
                                          imageUrl: relatedMovie.posterUrl,
                                          title: relatedMovie.title,
                                          accentColors:
                                              relatedMovie.accentColors,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                      )
                                    else
                                      Container(
                                        width: 42,
                                        height: 42,
                                        decoration: BoxDecoration(
                                          color: color.withValues(alpha: 0.16),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                        ),
                                        child: Icon(
                                          _categoryIcon(n.category),
                                          color: color,
                                          size: 22,
                                        ),
                                      ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: color.withValues(
                                                    alpha: 0.16,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(5),
                                                ),
                                                child: Text(
                                                  _categoryLabel(n.category),
                                                  style: TextStyle(
                                                    color: color,
                                                    fontSize: 9.5,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ),
                                              const Spacer(),
                                              Text(
                                                AppFormatters.relativeTime(
                                                  n.createdAt,
                                                ),
                                                style: theme.textTheme.bodySmall
                                                    ?.copyWith(fontSize: 11),
                                              ),
                                              if (!n.isRead)
                                                Container(
                                                  width: 8,
                                                  height: 8,
                                                  margin: const EdgeInsets.only(
                                                    left: 6,
                                                  ),
                                                  decoration:
                                                      const BoxDecoration(
                                                    color:
                                                        AppColors.primaryAccent,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            n.title,
                                            style: theme.textTheme.titleSmall
                                                ?.copyWith(
                                              fontWeight: n.isRead
                                                  ? FontWeight.w600
                                                  : FontWeight.w800,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            n.body,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(fontSize: 12.5),
                                          ),
                                          if (n.relatedMovieId != null ||
                                              n.actionRoute != null) ...[
                                            const SizedBox(height: 7),
                                            Text(
                                              n.relatedMovieId != null
                                                  ? 'Watch Now →'
                                                  : 'View Subscription →',
                                              style: TextStyle(
                                                color: color,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ],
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
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryAccent
              : theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected
                ? AppColors.primaryAccent
                : theme.colorScheme.outline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : theme.colorScheme.onSurface,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
