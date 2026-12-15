import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/subscription_provider.dart';

/// Auth-only My Subscription screen displaying current plan, expiry date,
/// days remaining bar, and easy one-tap Renewal / Plan Switching.
class MySubscriptionScreen extends StatelessWidget {
  const MySubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isAuthenticated) {
      return const AuthRequiredGate(
        icon: Icons.card_membership_rounded,
        badgeLabel: 'MY SUBSCRIPTION',
        title: 'Sign In to Manage Subscription',
        subtitle:
            'Sign in to check your Current Plan, Expiry Date, and renew your Weekly, Monthly, or 3-Month pass.',
        highlights: [
          'View active Weekly, Monthly, or 3-Month plan',
          'Know exactly when your access expires',
          'Renew instantly with local mobile payments',
        ],
        loginReason: 'Sign in to view your My Subscription details.',
      );
    }

    final subProvider = context.watch<SubscriptionProvider>();
    final sub = subProvider.subscription;
    final theme = Theme.of(context);
    final renewalPlan = subProvider.recommendedRenewalPlan;

    return Scaffold(
      appBar: AppBar(title: const Text('My Subscription')),
      body: LightPatternBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.pagePadding),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Current Plan Hero Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: sub.isActive
                            ? const LinearGradient(
                                colors: [
                                  Color(0xFF047857),
                                  Color(0xFF059669),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              )
                            : const LinearGradient(
                                colors: [
                                  Color(0xFFB91C1C),
                                  Color(0xFFE50914),
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusXl),
                        boxShadow: [
                          BoxShadow(
                            color: (sub.isActive
                                    ? AppColors.success
                                    : AppColors.primaryAccent)
                                .withValues(alpha: 0.24),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  sub.isActive
                                      ? (sub.isExpiringSoon
                                          ? 'EXPIRING SOON'
                                          : 'ACTIVE SUBSCRIPTION')
                                      : 'FREE PLAN',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.7,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                sub.isActive
                                    ? Icons.verified_rounded
                                    : Icons.workspace_premium_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            sub.isActive
                                ? (sub.plan?.name ?? 'INDIYAFLIX Subscription')
                                : 'Free Tier (Limited Access)',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            sub.isActive
                                ? 'Unlimited access to all Algaita, Sultan, Mega, Yusuf Zamani & Fikira 4K Indian-Hausa movies.'
                                : 'Upgrade to a Weekly, Monthly, or 3-Month plan to unlock Danfara, Sarki, Yakin Kai & all exclusive releases.',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.9),
                              fontSize: 13,
                              height: 1.45,
                            ),
                          ),

                          // Expiry Date & Days Left Countdown
                          if (sub.isActive && sub.expiresAt != null) ...[
                            const SizedBox(height: 18),
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.2),
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusMd),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.event_available_rounded,
                                        size: 18,
                                        color: AppColors.secondaryAccent,
                                      ),
                                      const SizedBox(width: 8),
                                      const Text(
                                        'Expiry Date:',
                                        style: TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        AppFormatters.fullDate(sub.expiresAt!),
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: LinearProgressIndicator(
                                      value: sub.remainingProgress,
                                      minHeight: 7,
                                      backgroundColor: Colors.white24,
                                      valueColor:
                                          const AlwaysStoppedAnimation<Color>(
                                        AppColors.secondaryAccent,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        '${sub.daysRemaining} days left',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        sub.paymentMethod ?? 'Local Pay',
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),

                    // One-Tap Renew Subscription CTA
                    PrimaryButton(
                      label: sub.isActive
                          ? 'Renew Subscription (${renewalPlan.name})'
                          : 'Subscribe Now (${renewalPlan.name})',
                      icon: Icons.autorenew_rounded,
                      gradient: sub.isActive
                          ? AppColors.freeGradient
                          : AppColors.redGradient,
                      onPressed: () =>
                          context.push('/payment-selection', extra: renewalPlan),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          context.read<AppStateProvider>().setTabIndex(2);
                          context.go('/main');
                        },
                        icon: const Icon(Icons.swap_horiz_rounded, size: 19),
                        label: const Text(
                          'Compare Weekly, Monthly & 3-Month Plans',
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Subscription Summary Details
                    Text('Plan Details', style: theme.textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusLg),
                        border: Border.all(color: theme.colorScheme.outline),
                      ),
                      child: Column(
                        children: [
                          _InfoRow(
                            label: 'Current Plan',
                            value: sub.isActive
                                ? (sub.plan?.name ?? 'Active Plan')
                                : 'Free Tier',
                          ),
                          const Divider(height: 20),
                          _InfoRow(
                            label: 'Expiry Date',
                            value: sub.isActive && sub.expiresAt != null
                                ? AppFormatters.fullDate(sub.expiresAt!)
                                : 'No active expiry',
                            valueColor: sub.isActive
                                ? const Color(0xFFB45309)
                                : null,
                          ),
                          const Divider(height: 20),
                          _InfoRow(
                            label: 'Max Video Quality',
                            value: sub.isActive
                                ? (sub.plan?.maxQuality ?? '4K Ultra HD')
                                : '1080p HD (Free Catalog)',
                          ),
                          const Divider(height: 20),
                          _InfoRow(
                            label: 'Last Payment Method',
                            value: sub.paymentMethod ?? 'None yet',
                          ),
                          if (sub.paymentReference != null) ...[
                            const Divider(height: 20),
                            _InfoRow(
                              label: 'Transaction Ref',
                              value: sub.paymentReference!,
                            ),
                          ],
                        ],
                      ),
                    ),

                    if (sub.isActive) ...[
                      const SizedBox(height: 18),
                      Center(
                        child: TextButton(
                          onPressed: () async {
                            await subProvider.cancelSubscription();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Subscription cancelled.'),
                                ),
                              );
                            }
                          },
                          child: const Text(
                            'Cancel Subscription',
                            style: TextStyle(
                              color: AppColors.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: theme.textTheme.bodyMedium),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: theme.textTheme.titleSmall?.copyWith(color: valueColor),
          ),
        ),
      ],
    );
  }
}
