import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../../providers/user_activity_provider.dart';

/// Auth-only Profile Dashboard styled for light theme with subtle pattern,
/// featuring My Subscription (Current Plan, Expiry Date, Renew), Downloaded Movies, and Notifications.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Profile tab is strictly for authenticated users.
    if (!auth.isAuthenticated) {
      return const AuthRequiredGate(
        icon: Icons.person_rounded,
        badgeLabel: 'MY PROFILE',
        title: 'Sign In to Access Your Profile',
        subtitle:
            'Sign in or create an account to view your Subscription expiry date, Downloaded Movies, and Watchlist.',
        highlights: [
          'See your Current Plan, Expiry Date & one-tap Renewal',
          'Access Downloaded Movies & Watch History anytime',
          'Manage notifications and new releases',
        ],
        loginReason: 'Sign in to view your INDIYAFLIX Profile & Subscription.',
      );
    }

    final sub = context.watch<SubscriptionProvider>();
    final activity = context.watch<UserActivityProvider>();
    final notifications = context.watch<NotificationProvider>();
    final user = auth.currentUser!;
    final theme = Theme.of(context);

    return Scaffold(
      body: LightPatternBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pagePadding,
              16,
              AppSpacing.pagePadding,
              100,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'My Profile',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const Spacer(),
                        Material(
                          color: theme.colorScheme.surface,
                          shape: CircleBorder(
                            side: BorderSide(color: theme.colorScheme.outline),
                          ),
                          child: IconButton(
                            onPressed: () => context.push('/settings'),
                            icon: const Icon(Icons.settings_outlined, size: 20),
                            tooltip: 'Settings',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Sleek Light Member Header Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusXl),
                        border: Border.all(color: theme.colorScheme.outline),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A)
                                .withValues(alpha: 0.05),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  gradient: AppColors.redGradient,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.primaryAccent
                                          .withValues(alpha: 0.25),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  user.initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      user.fullName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.titleLarge?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${user.countryFlag} ${user.phoneNumber}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (user.email.trim().isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.bodySmall,
                                      ),
                                    ],
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: sub.isPremium
                                            ? const Color(0xFFFEF3C7)
                                            : AppColors.success
                                                .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        sub.isPremium
                                            ? 'SUBSCRIBED • ${sub.subscription.plan?.name ?? 'Active'}'
                                            : 'FREE MEMBER • ${user.countryName}',
                                        style: TextStyle(
                                          color: sub.isPremium
                                              ? const Color(0xFFB45309)
                                              : const Color(0xFF15803D),
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      context.push('/edit-profile'),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  icon:
                                      const Icon(Icons.edit_outlined, size: 15),
                                  label: const Text(
                                    'Edit Profile',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () =>
                                      context.push('/my-subscription'),
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(0, 36),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    backgroundColor: AppColors.primaryAccent,
                                    foregroundColor: Colors.white,
                                    textStyle: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.card_membership_rounded,
                                    size: 15,
                                  ),
                                  label: const Text(
                                    'My Subscription',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Quick Activity Stats (Watchlist, Watched, Downloads)
                    Row(
                      children: [
                        _StatPill(
                          label: 'Watchlist',
                          value: '${activity.favouriteIds.length}',
                          onTap: () => context.push('/favourites'),
                        ),
                        const SizedBox(width: 10),
                        _StatPill(
                          label: 'Watched',
                          value: '${activity.watchHistory.length}',
                          onTap: () => context.push('/watch-history'),
                        ),
                        const SizedBox(width: 10),
                        _StatPill(
                          label: 'Downloads',
                          value: '${activity.downloadedIds.length}',
                          onTap: () => context.push('/downloads'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 22),

                    // Section 1: Library & Offline
                    const _MenuGroupTitle(title: 'My Library & Offline'),
                    _MenuCard(
                      children: [
                        _ProfileMenuItem(
                          icon: Icons.download_for_offline_outlined,
                          title: 'Downloaded Movies',
                          iconColor: const Color(0xFF15803D),
                          trailingText:
                              '${activity.downloadedIds.length} offline',
                          onTap: () => context.push('/downloads'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.bookmark_outline_rounded,
                          title: 'My Watchlist',
                          trailingText: '${activity.favouriteIds.length}',
                          onTap: () => context.push('/favourites'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.history_rounded,
                          title: 'Watch History',
                          trailingText: '${activity.watchHistory.length}',
                          showDivider: false,
                          onTap: () => context.push('/watch-history'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Section 2: Subscription & Alerts
                    const _MenuGroupTitle(title: 'Subscription & Alerts'),
                    _MenuCard(
                      children: [
                        _ProfileMenuItem(
                          icon: Icons.card_membership_outlined,
                          title: 'My Subscription & Renewal',
                          iconColor: const Color(0xFFD97706),
                          trailingText: sub.isPremium
                              ? '${sub.daysRemaining}d left'
                              : 'Free',
                          onTap: () => context.push('/my-subscription'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.notifications_active_outlined,
                          title: 'Notifications & New Releases',
                          iconColor: AppColors.primaryAccent,
                          trailingText: notifications.unreadCount > 0
                              ? '${notifications.unreadCount} new'
                              : null,
                          onTap: () => context.push('/notifications'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.settings_outlined,
                          title: 'Settings',
                          showDivider: false,
                          onTap: () => context.push('/settings'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 18),

                    // Section 3: Support & Legal
                    const _MenuGroupTitle(title: 'Support & Legal'),
                    _MenuCard(
                      children: [
                        _ProfileMenuItem(
                          icon: Icons.help_outline_rounded,
                          title: 'Help & Support',
                          onTap: () => context.push('/info/help'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Policy',
                          onTap: () => context.push('/info/privacy'),
                        ),
                        _ProfileMenuItem(
                          icon: Icons.description_outlined,
                          title: 'Terms & Conditions',
                          showDivider: false,
                          onTap: () => context.push('/info/terms'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _confirmLogout(context),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                          side: BorderSide(
                            color: AppColors.error.withValues(alpha: 0.45),
                          ),
                        ),
                        icon: const Icon(Icons.logout_rounded, size: 19),
                        label: const Text('Logout'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout of INDIYAFLIX?'),
        content: const Text(
          'You can still explore movies as a guest, or sign back in anytime to access Subscription and My Profile.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Logout',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<AuthProvider>().logout();
      if (context.mounted) {
        context.read<AppStateProvider>().setTabIndex(0);
        context.go('/main');
      }
    }
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: theme.colorScheme.outline),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            children: [
              Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  color: AppColors.primaryAccent,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(label, style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuGroupTitle extends StatelessWidget {
  const _MenuGroupTitle({required this.title});
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title.toUpperCase(),
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              letterSpacing: 1.0,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        side: BorderSide(color: theme.colorScheme.outline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _ProfileMenuItem extends StatelessWidget {
  const _ProfileMenuItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.trailingText,
    this.iconColor,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? trailingText;
  final Color? iconColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        ListTile(
          leading: Icon(
            icon,
            color:
                iconColor ?? theme.colorScheme.onSurface.withValues(alpha: 0.8),
            size: 22,
          ),
          title: Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: Text(
                    trailingText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.mutedText,
              ),
            ],
          ),
          onTap: onTap,
        ),
        if (showDivider) const Divider(height: 1, indent: 54),
      ],
    );
  }
}
