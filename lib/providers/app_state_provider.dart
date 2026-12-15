import 'package:material_ui/material_ui.dart';
import '../services/storage_service.dart';

/// Global UI & navigation state (onboarding, theme mode, bottom tab index).
class AppStateProvider extends ChangeNotifier {
  AppStateProvider(this._storage) {
    _onboardingCompleted = _storage.isOnboardingCompleted;
    _isDarkMode = _storage.isDarkMode;
  }

  final StorageService _storage;

  bool _onboardingCompleted = false;
  bool _isDarkMode = false;
  int _currentTabIndex = 0;

  bool get onboardingCompleted => _onboardingCompleted;
  bool get isDarkMode => _isDarkMode;
  ThemeMode get themeMode => _isDarkMode ? ThemeMode.dark : ThemeMode.light;
  int get currentTabIndex => _currentTabIndex;

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    await _storage.setOnboardingCompleted(true);
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    _onboardingCompleted = false;
    await _storage.setOnboardingCompleted(false);
    notifyListeners();
  }

  Future<void> toggleThemeMode(bool dark) async {
    if (_isDarkMode == dark) return;
    _isDarkMode = dark;
    await _storage.setDarkMode(dark);
    notifyListeners();
  }

  void setTabIndex(int index) {
    if (_currentTabIndex == index) return;
    _currentTabIndex = index;
    notifyListeners();
  }
}
