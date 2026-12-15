import '../models/app_notification.dart';
import 'api_client.dart';
import 'api_constants.dart';

/// Backend Notification & FCM Token API client.
class NotificationApiService {
  NotificationApiService({required this.apiClient});

  final ApiClient apiClient;

  /// Registers or updates device FCM push token on server.
  Future<bool> registerFcmToken(String deviceToken, {String deviceType = 'android'}) async {
    try {
      final response = await apiClient.post(
        ApiConstants.fcmToken,
        body: {
          'device_token': deviceToken,
          'device_type': deviceType,
        },
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Removes device FCM token on logout.
  Future<bool> removeFcmToken(String deviceToken) async {
    try {
      final response = await apiClient.delete(
        '${ApiConstants.fcmToken}?device_token=$deviceToken',
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Fetches paginated in-app notifications and unread count from server.
  Future<({int unreadCount, List<AppNotification> notifications})> fetchNotifications({
    int page = 1,
    String? category,
  }) async {
    try {
      final response = await apiClient.get(
        ApiConstants.notifications,
        queryParameters: {
          'page': page,
          if (category != null) 'category': category,
        },
      );
      final data = response['data'] as Map<String, dynamic>;
      final unreadCount = data['unread_count'] as int? ?? 0;
      final rawList = data['notifications'] as List<dynamic>? ?? const [];

      final notifications = rawList
          .map((item) =>
              AppNotification.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();

      return (unreadCount: unreadCount, notifications: notifications);
    } catch (_) {
      return (unreadCount: 0, notifications: const <AppNotification>[]);
    }
  }

  /// Marks a specific notification as read on server.
  Future<bool> markAsRead(String id) async {
    try {
      final response = await apiClient.patch(
        ApiConstants.notificationRead(id),
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Marks all unread notifications as read on server.
  Future<bool> markAllAsRead() async {
    try {
      final response = await apiClient.post(
        ApiConstants.notificationsReadAll,
      );
      return response['success'] == true;
    } catch (_) {
      return false;
    }
  }
}
