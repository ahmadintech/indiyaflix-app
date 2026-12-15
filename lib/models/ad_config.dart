import 'package:material_ui/material_ui.dart';

/// Placement slots that can be remotely controlled via the INDIYAFLIX admin panel.
enum AdPlacementSlot {
  homePromoBanner,
  movieRecommendationAd,
  bannerAdSpace,
  promotionalCard,
}

/// Backend-configurable advertisement model (never hardcoded directly in UI).
class AdCampaign {
  const AdCampaign({
    required this.id,
    required this.slot,
    required this.enabled,
    required this.sponsorLabel,
    required this.headline,
    required this.subheadline,
    required this.ctaText,
    required this.accentColor,
    required this.secondaryColor,
    this.imageUrl,
    this.targetRoute,
    this.targetMovieId,
    this.hideForPremiumAdFree = true,
  });

  final String id;
  final AdPlacementSlot slot;
  final bool enabled;
  final String sponsorLabel;
  final String headline;
  final String subheadline;
  final String ctaText;
  final Color accentColor;
  final Color secondaryColor;
  final String? imageUrl;
  final String? targetRoute;
  final String? targetMovieId;
  final bool hideForPremiumAdFree;

  AdCampaign copyWith({bool? enabled}) {
    return AdCampaign(
      id: id,
      slot: slot,
      enabled: enabled ?? this.enabled,
      sponsorLabel: sponsorLabel,
      headline: headline,
      subheadline: subheadline,
      ctaText: ctaText,
      accentColor: accentColor,
      secondaryColor: secondaryColor,
      imageUrl: imageUrl,
      targetRoute: targetRoute,
      targetMovieId: targetMovieId,
      hideForPremiumAdFree: hideForPremiumAdFree,
    );
  }
}
