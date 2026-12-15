import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';

/// Displays Help & Support, Privacy Policy, and Terms & Conditions cleanly.
class InfoPageScreen extends StatelessWidget {
  const InfoPageScreen({
    super.key,
    required this.pageType,
  });

  final String pageType;

  @override
  Widget build(BuildContext context) {
    final config = _resolveContent(pageType);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(config.title)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccentSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      config.icon,
                      color: AppColors.primaryAccent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(config.title, style: theme.textTheme.titleLarge),
                        const SizedBox(height: 2),
                        Text(config.subtitle, style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ...config.sections.map(
              (sec) => Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(sec.heading, style: theme.textTheme.titleMedium),
                      const SizedBox(height: 6),
                      Text(sec.body, style: theme.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  _InfoContent _resolveContent(String type) {
    switch (type) {
      case 'privacy':
        return const _InfoContent(
          title: 'Privacy Policy',
          subtitle: 'Effective 2026 • INDIYAFLIX Streaming Platform',
          icon: Icons.privacy_tip_outlined,
          sections: [
            (
              heading: '1. Data We Collect',
              body:
                  'We collect only the account information needed to personalize your INDIYAFLIX streaming experience, including your profile details, watchlist, and playback progress.',
            ),
            (
              heading: '2. Payment Security',
              body:
                  'Subscription payments are architected for tokenized checkout via trusted providers such as Zainpay. INDIYAFLIX never stores raw card details on your device.',
            ),
            (
              heading: '3. Your Controls',
              body:
                  'You may clear your watch history, edit your profile, or manage notifications anytime directly inside the app.',
            ),
          ],
        );
      case 'terms':
        return const _InfoContent(
          title: 'Terms & Conditions',
          subtitle: 'User Agreement & Streaming License',
          icon: Icons.description_outlined,
          sections: [
            (
              heading: '1. Personal Streaming Use',
              body:
                  'INDIYAFLIX grants you a limited, non-transferable license to stream Free and subscribed Premium movies for personal, non-commercial viewing.',
            ),
            (
              heading: '2. Subscriptions & Renewals',
              body:
                  'Premium benefits apply for the duration of your selected Monthly, Quarterly, or Yearly plan. You may cancel or switch plans anytime in Subscription & Payments.',
            ),
            (
              heading: '3. Community Guidelines',
              body:
                  'Please use the app responsibly. INDIYAFLIX reserves the right to moderate or restrict accounts violating user safety.',
            ),
          ],
        );
      default:
        return const _InfoContent(
          title: 'Help & Support',
          subtitle: '24/7 INDIYAFLIX Viewer Assistance',
          icon: Icons.support_agent_rounded,
          sections: [
            (
              heading: 'How do Free vs. Premium movies work?',
              body:
                  'Free movies carry a green FREE badge and can be streamed immediately without payment. Premium movies carry a gold PREMIUM badge and unlock with any INDIYAFLIX Premium plan.',
            ),
            (
              heading: 'Playback or Buffering Issues',
              body:
                  'Use the Quality selector inside the video player to switch to 720p or 360p on slower mobile networks, or tap Retry if your connection drops.',
            ),
            (
              heading: 'Contact INDIYAFLIX Support',
              body:
                  'Email: support@indiyaflix.app\nPhone: +234 800 INDIYAFLIX\nResponse Time: Under 2 hours for Premium members.',
            ),
          ],
        );
    }
  }
}

class _InfoContent {
  const _InfoContent({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.sections,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<({String heading, String body})> sections;
}
