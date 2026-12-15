import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/subscription_plan.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/subscription_provider.dart';

/// Auth-only Subscription Screen starting with a clean header bar,
/// Choose Your Plan (Weekly, Monthly, 3-Month), 12-digit Token Activation,
/// and compact plan benefits.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({super.key});

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  final TextEditingController _tokenController = TextEditingController();
  bool _activatingToken = false;
  String? _tokenError;

  static const List<({IconData icon, String title})> _compactBenefits = [
    (
      icon: Icons.workspace_premium_rounded,
      title: 'All Indian-Hausa premieres unlocked',
    ),
    (
      icon: Icons.hd_rounded,
      title: 'Full HD & 4K ad-free streaming',
    ),
    (
      icon: Icons.download_done_rounded,
      title: 'Offline downloads anytime',
    ),
  ];

  @override
  void dispose() {
    _tokenController.dispose();
    super.dispose();
  }

  void _selectPlan(BuildContext context, SubscriptionPlan plan) {
    context.push('/payment-selection', extra: plan);
  }

  Future<void> _activateToken(SubscriptionProvider subProvider) async {
    final digits = _tokenController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 12) {
      setState(() {
        _tokenError = 'Enter a valid 12-digit token (e.g. 2480 9135 6721)';
      });
      return;
    }

    setState(() {
      _activatingToken = true;
      _tokenError = null;
    });

    final result = await subProvider.activateWithToken(digits);
    if (!mounted) return;

    setState(() => _activatingToken = false);

    if (result.success) {
      _tokenController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      setState(() => _tokenError = result.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    // Subscription tab is strictly for authenticated users.
    if (!auth.isAuthenticated) {
      return const AuthRequiredGate(
        icon: Icons.card_membership_rounded,
        badgeLabel: 'MEMBERS ONLY',
        title: 'Sign In for Subscription',
        subtitle:
            'Sign in or create an account to choose a Weekly, Monthly, or 3-Month INDIYAFLIX subscription or activate a 12-digit token.',
        highlights: [
          'Flexible Weekly, Monthly & 3-Month plans',
          'Activate instantly with a 12-digit token',
          'Track your current plan & exact expiry date',
        ],
        loginReason: 'Sign in to view and manage your INDIYAFLIX Subscription.',
      );
    }

    final subProvider = context.watch<SubscriptionProvider>();
    final activeSub = subProvider.subscription;
    final plans = subProvider.plans;
    final theme = Theme.of(context);

    return Scaffold(
      body: LightPatternBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Clean Subscription Header Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  12,
                  AppSpacing.pagePadding,
                  10,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Subscription',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => context.push('/my-subscription'),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: activeSub.isActive
                              ? AppColors.success.withValues(alpha: 0.14)
                              : theme.colorScheme.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: activeSub.isActive
                                ? AppColors.success.withValues(alpha: 0.45)
                                : theme.colorScheme.outline,
                          ),
                        ),
                        child: Text(
                          activeSub.isActive
                              ? '${subProvider.daysRemaining}d left'
                              : 'My Plan',
                          style: TextStyle(
                            color: activeSub.isActive
                                ? const Color(0xFF15803D)
                                : theme.colorScheme.onSurface,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                thickness: 1,
                color: theme.colorScheme.outline.withValues(alpha: 0.65),
              ),

              Expanded(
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
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Active Membership Summary (if subscribed)
                          if (activeSub.isActive && activeSub.plan != null) ...[
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius:
                                    BorderRadius.circular(AppSpacing.radiusLg),
                                border: Border.all(
                                  color:
                                      AppColors.success.withValues(alpha: 0.55),
                                  width: 1.3,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.verified_rounded,
                                        color: AppColors.success,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Active: ${activeSub.plan!.name}',
                                          style: theme.textTheme.titleSmall
                                              ?.copyWith(
                                            color: const Color(0xFF15803D),
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () =>
                                            context.push('/my-subscription'),
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                        ),
                                        child: const Text(
                                          'Details',
                                          style: TextStyle(
                                            color: AppColors.primaryAccent,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (activeSub.expiresAt != null) ...[
                                    Text(
                                      'Expires ${AppFormatters.fullDate(activeSub.expiresAt!)} (${subProvider.daysRemaining} days left)',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(6),
                                      child: LinearProgressIndicator(
                                        value: activeSub.remainingProgress,
                                        minHeight: 5,
                                        backgroundColor: AppColors.success
                                            .withValues(alpha: 0.14),
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                          subProvider.isExpiringSoon
                                              ? AppColors.warning
                                              : AppColors.success,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () => _selectPlan(
                                            context,
                                            activeSub.plan!,
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.success,
                                            foregroundColor: Colors.white,
                                            minimumSize: const Size(0, 38),
                                          ),
                                          icon: const Icon(
                                            Icons.autorenew_rounded,
                                            size: 16,
                                          ),
                                          label: const Text('Renew'),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      OutlinedButton(
                                        onPressed: () => _confirmCancel(
                                          context,
                                          subProvider,
                                        ),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: AppColors.error,
                                          minimumSize: const Size(0, 38),
                                          side: BorderSide(
                                            color: AppColors.error
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        child: const Text('Cancel'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // Start Directly with Choose Your Plan
                          Text(
                            'Choose Your Plan',
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Weekly, Monthly & 3-Month passes',
                            style: theme.textTheme.bodySmall,
                          ),
                          const SizedBox(height: 14),

                          ...plans.map(
                            (plan) => Padding(
                              padding: const EdgeInsets.only(bottom: 14),
                              child: _SubscriptionPlanCard(
                                plan: plan,
                                isCurrentPlan: activeSub.isActive &&
                                    activeSub.plan?.id == plan.id,
                                onSubscribe: () => _selectPlan(context, plan),
                              ),
                            ),
                          ),

                          const SizedBox(height: 6),

                          // Activate via 12-Digit Token Section
                          Container(
                            key: const Key('activate_token_card'),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusLg),
                              border: Border.all(
                                color: AppColors.primaryAccent
                                    .withValues(alpha: 0.35),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF0F172A)
                                      .withValues(alpha: 0.04),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: AppColors.primaryAccent
                                            .withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: const Icon(
                                        Icons.confirmation_number_outlined,
                                        color: AppColors.primaryAccent,
                                        size: 19,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Activate with Token',
                                            style: theme.textTheme.titleMedium
                                                ?.copyWith(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          Text(
                                            'Bought a 12-digit voucher token? Enter it below.',
                                            style: theme.textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                TextField(
                                  key: const Key('token_input_field'),
                                  controller: _tokenController,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(12),
                                  ],
                                  onChanged: (_) {
                                    if (_tokenError != null) {
                                      setState(() => _tokenError = null);
                                    }
                                  },
                                  decoration: InputDecoration(
                                    hintText: 'Enter 12-digit token',
                                    errorText: _tokenError,
                                    counterText: '',
                                    prefixIcon: const Icon(
                                      Icons.vpn_key_outlined,
                                      size: 19,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                PrimaryButton(
                                  key: const Key('activate_token_btn'),
                                  label: 'Activate Token',
                                  isLoading: _activatingToken,
                                  onPressed: () => _activateToken(subProvider),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // Compact Included With Every Plan
                          Text(
                            'Included With Every Plan',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius:
                                  BorderRadius.circular(AppSpacing.radiusMd),
                              border:
                                  Border.all(color: theme.colorScheme.outline),
                            ),
                            child: Column(
                              children: List.generate(
                                _compactBenefits.length,
                                (i) {
                                  final b = _compactBenefits[i];
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom:
                                          i == _compactBenefits.length - 1
                                              ? 0
                                              : 9,
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          b.icon,
                                          color: AppColors.primaryAccent,
                                          size: 17,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            b.title,
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(
    BuildContext context,
    SubscriptionProvider subProvider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Subscription?'),
        content: const Text(
          'Your account will return to the Free tier immediately in this demo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Plan'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Cancel Plan',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await subProvider.cancelSubscription();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Subscription cancelled.')),
        );
      }
    }
  }
}

class _SubscriptionPlanCard extends StatelessWidget {
  const _SubscriptionPlanCard({
    required this.plan,
    required this.isCurrentPlan,
    required this.onSubscribe,
  });

  final SubscriptionPlan plan;
  final bool isCurrentPlan;
  final VoidCallback onSubscribe;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final highlighted = plan.isMostPopular;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(
          color: isCurrentPlan
              ? AppColors.success
              : highlighted
                  ? AppColors.primaryAccent
                  : theme.colorScheme.outline,
          width: highlighted || isCurrentPlan ? 1.8 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: highlighted
                ? AppColors.primaryAccent.withValues(alpha: 0.12)
                : const Color(0xFF0F172A).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          plan.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (plan.badgeText != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: highlighted
                                  ? AppColors.primaryAccent
                                  : AppColors.secondaryAccent,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              plan.badgeText!,
                              style: TextStyle(
                                color: highlighted
                                    ? Colors.white
                                    : const Color(0xFF1A1404),
                                fontSize: 9.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(plan.tagline, style: theme.textTheme.bodySmall),
                  ],
                ),
              ),
              if (plan.savingsText != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    plan.savingsText!,
                    style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    AppFormatters.currencyNaira(plan.priceNaira),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    plan.durationLabel,
                    style: theme.textTheme.bodyMedium,
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  plan.maxQuality,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(),
          const SizedBox(height: 10),
          ...plan.features.take(3).map(
            (feat) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      feat,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: isCurrentPlan
                ? 'Renew ${plan.name} (+${plan.durationDays} Days)'
                : 'Subscribe — ${plan.name}',
            gradient: highlighted
                ? AppColors.redGradient
                : isCurrentPlan
                    ? AppColors.freeGradient
                    : const LinearGradient(
                        colors: [Color(0xFF0F172A), Color(0xFF334155)],
                      ),
            onPressed: onSubscribe,
          ),
        ],
      ),
    );
  }
}
