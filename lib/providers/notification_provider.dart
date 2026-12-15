import 'package:material_ui/material_ui.dart';
import '../models/app_notification.dart';
import '../services/notification_api_service.dart';

/// Manages dynamic INDIYAFLIX notifications, new Indian-Hausa movie release alerts,
/// and backend push notification sync.
class NotificationProvider extends ChangeNotifier {
  NotificationProvider([this._apiService]) {
    _seedNotifications();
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

  void _seedNotifications() {
    final now = DateTime.now();
    _notifications.addAll([
      AppNotification(
        id: 'n1',
        title: 'Now Streaming: Dan Tawaye (Fassarar Algaita)',
        body:
            'Watch the iconic Indian-Hausa action film "Dan Tawaye" by Algaita Dub Studio free right now in the in-app player.',
        category: NotificationCategory.newRelease,
        createdAt: now.subtract(const Duration(minutes: 20)),
        isRead: false,
        relatedMovieId: 'm1',
      ),
      AppNotification(
        id: 'n2',
        title: 'Watch Free: Magauci (Fassarar Algaita)',
        body:
            'Stream "Magauci" and "Gariyo" completely free — no registration or payment needed!',
        category: NotificationCategory.recentlyAdded,
        createdAt: now.subtract(const Duration(hours: 3)),
        isRead: false,
        relatedMovieId: 'm2',
      ),
      AppNotification(
        id: 'n3',
        title: 'New Premiere: Danfara (Fassarar Sultan)',
        body:
            'An explosive Indian-Hausa thriller newly translated by Sultan Film Factory is now live.',
        category: NotificationCategory.newRelease,
        createdAt: now.subtract(const Duration(hours: 9)),
        isRead: false,
        relatedMovieId: 'm3',
      ),
      AppNotification(
        id: 'n4',
        title: 'New Release: Sarki (Fassarar Algaita)',
        body:
            'High-octane Indian action dubbed in Hausa by Algaita is ready to watch or download.',
        category: NotificationCategory.newRelease,
        createdAt: now.subtract(const Duration(days: 1)),
        isRead: false,
        relatedMovieId: 'm4',
      ),
      AppNotification(
        id: 'n5',
        title: 'Local Payments Enabled Across West Africa',
        body:
            'Subscribe or renew effortlessly using Zainpay, OPay/PalmPay, Orange Money (Mali/Senegal/Niger), Wave & MoMo.',
        category: NotificationCategory.subscription,
        createdAt: now.subtract(const Duration(days: 2)),
        isRead: true,
        actionRoute: '/my-subscription',
      ),
      AppNotification(
        id: 'n6',
        title: 'Save 32% on INDIYAFLIX 3-Month Plan',
        body:
            'Enjoy ad-free streaming, early Algaita, Sultan & Mega releases, and offline downloads.',
        category: NotificationCategory.promotion,
        createdAt: now.subtract(const Duration(days: 3)),
        isRead: true,
        actionRoute: '/my-subscription',
      ),
    ]);
  }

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
