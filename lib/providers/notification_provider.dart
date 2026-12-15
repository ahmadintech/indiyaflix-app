import 'package:material_ui/material_ui.dart';
import '../models/app_notification.dart';
import '../services/notification_api_service.dart';

/// Manages dynamic INDIYAFLIX notifications, new Indian-Hausa movie release alerts,
/// and backend push notification sync.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider([this._apiService]) {
    refreshNotifications();
  }

  final NotificationApiService? _apiService;

  final List<AppNotification> _notifications = [];
  int _apiUnreadCount = 0;
  bool _isLoading = false;

  List<AppNotification> get notifications => List.unmodifiable(_notifications);

  List<AppNotification> get newReleaseNotifications => _notifications
      .where(
        (n) =>
            n.category == NotificationCategory.newRelease ||
            n.category == NotificationCategory.recentlyAdded,
      )
      .toList(growable: false);

  List<AppNotification> get subscriptionNotifications => _notifications
      .where(
        (n) =>
            n.category == NotificationCategory.subscription ||
            n.category == NotificationCategory.payment,
      )
      .toList(growable: false);

  int get unreadCount => _notifications.where((n) => !n.isRead).length + _apiUnreadCount;
  bool get isLoading => _isLoading;

  /// Refreshes notifications dynamically from backend Laravel API (`GET /notifications`).
  Future<void> refreshNotifications() async {
    if (_apiService == null) return;
    _isLoading = true;
    notifyListeners();
    try {
      final result = await _apiService.fetchNotifications();
      if (result.notifications.isNotEmpty) {
        _notifications.clear();
        _notifications.addAll(result.notifications);
        _apiUnreadCount = 0;
      }
    } catch (_) {
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx < 0) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();
    await _apiService?.markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(isRead: true);
    }
    _apiUnreadCount = 0;
    notifyListeners();
    await _apiService?.markAllAsRead();
  }

  void addNotification(AppNotification notification) {
    _notifications.insert(0, notification);
    notifyListeners();
  }

  void removeNotification(String id) {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
  }
}
