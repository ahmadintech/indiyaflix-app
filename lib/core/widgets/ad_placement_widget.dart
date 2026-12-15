import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../models/ad_config.dart';
import '../../providers/ad_provider.dart';
import '../../providers/app_state_provider.dart';
import '../../providers/subscription_provider.dart';
import '../constants/app_spacing.dart';
import 'movie_image.dart';

/// Renders backend-controlled advertisement slots cleanly without hardcoding ads in UI.
class AdPlacementWidget extends StatelessWidget {
  const AdPlacementWidget({
    super.key,
    required this.slot,
    this.margin = const EdgeInsets.symmetric(
      horizontal: AppSpacing.pagePadding,
      vertical: 10,
    ),
  });

  final AdPlacementSlot slot;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final adProvider = context.watch<AdProvider>();
    final subProvider = context.watch<SubscriptionProvider>();

    final campaign = adProvider.getCampaignForSlot(
      slot,
      userHasAdFreePremium: subProvider.isAdFree,
    );

    if (campaign == null) return const SizedBox.shrink();

    void handleTap() {
      if (campaign.targetMovieId != null) {
        context.push('/movie/${campaign.targetMovieId}');
      } else if (campaign.targetRoute != null) {
        switch (campaign.targetRoute) {
          case '/premium':
          case '/subscription':
            context.read<AppStateProvider>().setTabIndex(2);
            context.go('/main');
          case '/free':
            context.push('/category/${Uri.encodeComponent('Free Movies')}');
          case '/explore':
            context.read<AppStateProvider>().setTabIndex(1);
            context.go('/main');
          default:
            context.push(campaign.targetRoute!);
        }
      }
    }

    if (slot == AdPlacementSlot.movieRecommendationAd &&
        campaign.imageUrl != null) {
      return _MovieRecommendationAdCard(
        campaign: campaign,
        margin: margin,
        onTap: handleTap,
        onDismiss: () => adProvider.dismissCampaign(campaign.id),
      );
    }

    return Padding(
      padding: margin,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: handleTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  campaign.accentColor.withValues(alpha: 0.24),
                  campaign.secondaryColor,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: campaign.accentColor.withValues(alpha: 0.4),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: campaign.accentColor.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: campaign.accentColor.withValues(alpha: 0.6),
                        ),
                      ),
                      child: Text(
                        campaign.sponsorLabel,
                        style: TextStyle(
                          color: campaign.accentColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const Spacer(),
                    InkWell(
                      onTap: () => adProvider.dismissCampaign(campaign.id),
                      borderRadius: BorderRadius.circular(20),
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(
                          Icons.close_rounded,
                          size: 16,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  campaign.headline,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  campaign.subheadline,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: campaign.accentColor,
                        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            campaign.ctaText,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MovieRecommendationAdCard extends StatelessWidget {
  const _MovieRecommendationAdCard({
    required this.campaign,
    required this.margin,
    required this.onTap,
    required this.onDismiss,
  });

  final AdCampaign campaign;
  final EdgeInsetsGeometry margin;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: margin,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 168,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(
              color: campaign.accentColor.withValues(alpha: 0.45),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              MovieArtworkImage(
                imageUrl: campaign.imageUrl!,
                title: campaign.headline,
                accentColors: [campaign.accentColor, campaign.secondaryColor],
              ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.black.withValues(alpha: 0.88),
                      Colors.black.withValues(alpha: 0.45),
                    ],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: campaign.accentColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            campaign.sponsorLabel,
                            style: const TextStyle(
                              color: Colors.black,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                        const Spacer(),
                        GestureDetector(
                          onTap: onDismiss,
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white60,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          campaign.headline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          campaign.subheadline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.black,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                campaign.ctaText,
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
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
  }
}
