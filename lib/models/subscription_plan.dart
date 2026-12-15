/// Represents an INDIYAFLIX Premium subscription plan.
class SubscriptionPlan {
  const SubscriptionPlan({
    required this.id,
    required this.name,
    required this.tagline,
    required this.priceNaira,
    required this.durationLabel,
    required this.durationDays,
    required this.features,
    this.badgeText,
    this.savingsText,
    this.isMostPopular = false,
    this.includesAdFree = true,
    this.maxQuality = '4K Ultra HD',
  });

  final String id;
  final String name;
  final String tagline;
  final double priceNaira;
  final String durationLabel;
  final int durationDays;
  final List<String> features;
  final String? badgeText;
  final String? savingsText;
  final bool isMostPopular;
  final bool includesAdFree;
  final String maxQuality;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    final features = rawFeatures is List
        ? List<String>.from(rawFeatures)
        : const <String>['Full HD Streaming', 'Offline Downloads'];

    return SubscriptionPlan(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Subscription Plan',
      tagline: json['tagline']?.toString() ?? '',
      priceNaira: (json['price_naira'] is num)
          ? (json['price_naira'] as num).toDouble()
          : ((json['price'] is num) ? (json['price'] as num).toDouble() : 1500.0),
      durationLabel: json['duration_label']?.toString() ??
          '/${json['duration_days'] ?? 30} days',
      durationDays: json['duration_days'] as int? ?? 30,
      features: features,
      badgeText: json['badge_text']?.toString(),
      savingsText: json['savings_text']?.toString(),
      isMostPopular: json['is_most_popular'] == true,
      includesAdFree: json['includes_ad_free'] ?? true,
      maxQuality: json['max_quality']?.toString() ?? '4K Ultra HD',
    );
  }
}

/// Active subscription status for the signed-in user.
class UserSubscription {
  const UserSubscription({
    required this.isActive,
    this.plan,
    this.startedAt,
    this.expiresAt,
    this.paymentReference,
    this.paymentMethod,
  });

  final bool isActive;
  final SubscriptionPlan? plan;
  final DateTime? startedAt;
  final DateTime? expiresAt;
  final String? paymentReference;
  final String? paymentMethod;

  int get daysRemaining {
    if (!isActive || expiresAt == null) return 0;
    final diff = expiresAt!.difference(DateTime.now()).inDays;
    return diff < 0 ? 0 : diff + 1;
  }

  double get remainingProgress {
    if (!isActive || plan == null || plan!.durationDays <= 0) return 0;
    return (daysRemaining / plan!.durationDays).clamp(0.0, 1.0);
  }

  bool get isExpiringSoon => isActive && daysRemaining <= 7;

  static const UserSubscription free = UserSubscription(isActive: false);

  factory UserSubscription.fromJson(Map<String, dynamic> json) {
    final isActive = json['is_active'] == true || json['is_subscribed'] == true;
    final planData = json['plan'] is Map
        ? Map<String, dynamic>.from(json['plan'] as Map)
        : null;
    final plan = planData != null ? SubscriptionPlan.fromJson(planData) : null;
    final startedAtStr = json['started_at']?.toString();
    final expiresAtStr = json['expires_at']?.toString();

    return UserSubscription(
      isActive: isActive,
      plan: plan,
      startedAt: startedAtStr != null ? DateTime.tryParse(startedAtStr) : null,
      expiresAt: expiresAtStr != null ? DateTime.tryParse(expiresAtStr) : null,
      paymentReference: json['payment_reference']?.toString() ?? json['reference']?.toString(),
      paymentMethod: json['payment_method']?.toString(),
    );
  }
}

/// Supported local payment methods via Zainpay gateway.
enum PaymentMethodType {
  zainpayCard,
  zainpayBankTransfer,
}

extension PaymentMethodTypeX on PaymentMethodType {
  String get title {
    switch (this) {
      case PaymentMethodType.zainpayCard:
        return 'Debit / Credit Card';
      case PaymentMethodType.zainpayBankTransfer:
        return 'Instant Bank Transfer';
    }
  }

  String get subtitle {
    switch (this) {
      case PaymentMethodType.zainpayCard:
        return 'Visa, Mastercard, Verve via Zainpay InlineJS';
      case PaymentMethodType.zainpayBankTransfer:
        return 'Pay via dedicated Zainpay virtual account';
    }
  }

  String get regionTag {
    switch (this) {
      case PaymentMethodType.zainpayCard:
        return '🇳🇬 Global';
      case PaymentMethodType.zainpayBankTransfer:
        return '🇳🇬 Nigeria';
    }
  }
}

/// Payment transaction state machine for checkout flow.
enum PaymentStatus {
  idle,
  initializing,
  processing,
  succeeded,
  failed,
}

/// Payment result returned by the payment gateway service.
class PaymentReceipt {
  const PaymentReceipt({
    required this.transactionRef,
    required this.plan,
    required this.method,
    required this.amountNaira,
    required this.timestamp,
    required this.status,
    this.message,
  });

  final String transactionRef;
  final SubscriptionPlan plan;
  final PaymentMethodType method;
  final double amountNaira;
  final DateTime timestamp;
  final PaymentStatus status;
  final String? message;
}
