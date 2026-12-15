enum NotificationCategory {
  newRelease,
  recentlyAdded,
  subscription,
  payment,
  promotion,
}

/// Notification card data model for INDIYAFLIX alerts.
class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    this.isRead = false,
    this.relatedMovieId,
    this.actionRoute,
  });

  final String id;
  final String title;
  final String body;
  final NotificationCategory category;
  final DateTime createdAt;
  final bool isRead;
  final String? relatedMovieId;
  final String? actionRoute;

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      title: title,
      body: body,
      category: category,
      createdAt: createdAt,
      isRead: isRead ?? this.isRead,
      relatedMovieId: relatedMovieId,
      actionRoute: actionRoute,
    );
  }

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    NotificationCategory cat = NotificationCategory.newRelease;
    final catStr = json['category']?.toString().toLowerCase();
    if (catStr != null) {
      if (catStr.contains('recently')) {
        cat = NotificationCategory.recentlyAdded;
      } else if (catStr.contains('subscription')) {
        cat = NotificationCategory.subscription;
      } else if (catStr.contains('payment')) {
        cat = NotificationCategory.payment;
      } else if (catStr.contains('promotion') || catStr.contains('promo')) {
        cat = NotificationCategory.promotion;
      }
    }

    return AppNotification(
      id: json['id']?.toString() ?? '',
      title: json['title'] ?? '',
      body: json['body'] ?? '',
      category: cat,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      isRead: json['is_read'] ?? json['isRead'] ?? false,
      relatedMovieId: json['related_movie_id']?.toString() ?? json['relatedMovieId']?.toString(),
      actionRoute: json['action_route'] ?? json['actionRoute'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'category': category.name,
      'created_at': createdAt.toIso8601String(),
      'is_read': isRead,
      'related_movie_id': relatedMovieId,
      'action_route': actionRoute,
    };
  }
}
