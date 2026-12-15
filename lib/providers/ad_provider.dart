import 'package:material_ui/material_ui.dart';
import '../models/ad_config.dart';
import '../services/ad_config_service.dart';

/// Backend-driven advertisement configuration provider.
///
/// Controls ad slot visibility without hardcoding ad placements into widgets.
class AdProvider extends ChangeNotifier {
  AdProvider(this._service) {
    loadCampaigns();
  }

  final AdConfigService _service;

  List<AdCampaign> _campaigns = [];
  bool _globalAdsEnabled = true;

  bool get globalAdsEnabled => _globalAdsEnabled;
  List<AdCampaign> get campaigns => List.unmodifiable(_campaigns);

  Future<void> loadCampaigns() async {
    _campaigns = await _service.fetchActiveCampaigns();
    notifyListeners();
  }

  /// Resolves the active campaign for [slot], respecting admin flags and premium ad-free status.
  AdCampaign? getCampaignForSlot(
    AdPlacementSlot slot, {
    required bool userHasAdFreePremium,
  }) {
    if (!_globalAdsEnabled) return null;
    for (final c in _campaigns) {
      if (c.slot == slot && c.enabled) {
        if (userHasAdFreePremium && c.hideForPremiumAdFree) {
          return null;
        }
        return c;
      }
    }
    return null;
  }

  /// Simulates remote admin panel toggle for testing/demo in Settings.
  void setGlobalAdsEnabled(bool value) {
    _globalAdsEnabled = value;
    notifyListeners();
  }

  void dismissCampaign(String campaignId) {
    final idx = _campaigns.indexWhere((c) => c.id == campaignId);
    if (idx >= 0) {
      _campaigns[idx] = _campaigns[idx].copyWith(enabled: false);
      notifyListeners();
    }
  }
}
