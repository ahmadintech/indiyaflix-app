import 'package:material_ui/material_ui.dart';
import '../models/ad_config.dart';
import 'api_client.dart';
import 'api_constants.dart';

/// Contract for fetching admin-controlled advertisement spaces from the backend.
abstract class AdConfigService {
  Future<List<AdCampaign>> fetchActiveCampaigns();
}

/// Production Laravel 13 Ad Configuration Service.
class ApiAdConfigService implements AdConfigService {
  ApiAdConfigService({required this.apiClient});

  final ApiClient apiClient;

  @override
  Future<List<AdCampaign>> fetchActiveCampaigns() async {
    try {
      final response = await apiClient.get(ApiConstants.adsConfig);
      final data = response['data'];
      final campaignsList = data is Map && data['campaigns'] is List
          ? data['campaigns'] as List
          : (data is List ? data : const []);

      return campaignsList
          .map((item) => parseAdCampaign(Map<String, dynamic>.from(item as Map)))
          .toList();
    } catch (_) {
      return const RemoteMockAdConfigService().fetchActiveCampaigns();
    }
  }

  AdCampaign parseAdCampaign(Map<String, dynamic> json) {
    final slotStr = json['slot']?.toString() ?? 'bannerAdSpace';
    final slot = switch (slotStr) {
      'homePromoBanner' => AdPlacementSlot.homePromoBanner,
      'movieRecommendationAd' => AdPlacementSlot.movieRecommendationAd,
      'promotionalCard' => AdPlacementSlot.promotionalCard,
      _ => AdPlacementSlot.bannerAdSpace,
    };

    final accentHex = json['accent_color']?.toString() ?? '#E50914';
    final secHex = json['secondary_color']?.toString() ?? '#1F2937';

    return AdCampaign(
      id: json['id']?.toString() ?? '',
      slot: slot,
      enabled: json['enabled'] ?? true,
      sponsorLabel: json['sponsor_label'] ?? json['sponsorLabel'] ?? 'INDIYAFLIX',
      headline: json['headline'] ?? '',
      subheadline: json['subheadline'] ?? '',
      ctaText: json['cta_text'] ?? json['ctaText'] ?? 'Explore',
      accentColor: parseHexColor(accentHex, const Color(0xFFE50914)),
      secondaryColor: parseHexColor(secHex, const Color(0xFF1F2937)),
      imageUrl: json['image_url'] ?? json['imageUrl'],
      targetRoute: json['target_route'] ?? json['targetRoute'],
      targetMovieId: json['target_movie_id']?.toString() ?? json['targetMovieId']?.toString(),
      hideForPremiumAdFree: json['hide_for_premium_ad_free'] ?? json['hideForPremiumAdFree'] ?? true,
    );
  }

  Color parseHexColor(String hex, Color fallback) {
    try {
      final clean = hex.replaceFirst('#', '');
      if (clean.length == 6) {
        return Color(int.parse('0xFF$clean'));
      } else if (clean.length == 8) {
        return Color(int.parse('0x$clean'));
      }
      return fallback;
    } catch (_) {
      return fallback;
    }
  }
}

/// Fallback mock remote configuration service.
class RemoteMockAdConfigService implements AdConfigService {
  const RemoteMockAdConfigService();

  @override
  Future<List<AdCampaign>> fetchActiveCampaigns() async {
    return const [
      AdCampaign(
        id: 'ad_home_promo_1',
        slot: AdPlacementSlot.homePromoBanner,
        enabled: true,
        sponsorLabel: 'INDIYAFLIX PROMO',
        headline: 'Unlock Algaita & Sultan 4K Premieres',
        subheadline:
            'Pay easily with Zainpay, OPay, Orange Money, Wave, or MoMo.',
        ctaText: 'Go Premium',
        accentColor: Color(0xFFE50914),
        secondaryColor: Color(0xFF3B0A14),
        targetRoute: '/my-subscription',
        hideForPremiumAdFree: true,
      ),
      AdCampaign(
        id: 'ad_rec_movie_1',
        slot: AdPlacementSlot.movieRecommendationAd,
        enabled: true,
        sponsorLabel: 'YOUTUBE STREAM SPOTLIGHT',
        headline: 'Now Streaming: Dan Tawaye (Algaita)',
        subheadline:
            'Explosive Indian-Hausa action blockbuster translated by Algaita Dub Studio.',
        ctaText: 'Watch Now',
        accentColor: Color(0xFFF5C518),
        secondaryColor: Color(0xFF2B210B),
        imageUrl: 'https://i.ytimg.com/vi/-3mNBIBAack/hqdefault.jpg',
        targetMovieId: 'm1',
        hideForPremiumAdFree: false,
      ),
      AdCampaign(
        id: 'ad_banner_space_1',
        slot: AdPlacementSlot.bannerAdSpace,
        enabled: true,
        sponsorLabel: 'FREE INDIAN-HAUSA',
        headline: 'Watch Dan Tawaye & Magauci Free',
        subheadline:
            'Zero registration needed — stream or save for offline viewing.',
        ctaText: 'Explore Free',
        accentColor: Color(0xFF22C55E),
        secondaryColor: Color(0xFF0A2918),
        targetRoute: '/explore',
        hideForPremiumAdFree: true,
      ),
      AdCampaign(
        id: 'ad_promo_card_1',
        slot: AdPlacementSlot.promotionalCard,
        enabled: true,
        sponsorLabel: 'EXPLORE STUDIOS',
        headline: 'Fassarar Algaita, Sultan, Mega & Fikira',
        subheadline:
            'Discover every Indian-Hausa translation studio in one place.',
        ctaText: 'Explore Now',
        accentColor: Color(0xFF0284C7),
        secondaryColor: Color(0xFF0C223A),
        targetRoute: '/explore',
        hideForPremiumAdFree: false,
      ),
    ];
  }
}
