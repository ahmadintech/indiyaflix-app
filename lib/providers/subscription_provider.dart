import 'package:material_ui/material_ui.dart';
import '../models/subscription_plan.dart';
import '../services/payment_service.dart';
import '../services/storage_service.dart';

/// Manages INDIYAFLIX Premium plans, expiry tracking, easy renewal, and local payments.
class SubscriptionProvider extends ChangeNotifier {
  SubscriptionProvider({
    required this.paymentService,
    required this.storage,
  }) {
    _plans = paymentService.getAvailablePlans();
    _restoreSubscription();
    loadPlansAndStatus();
  }

  final PaymentGatewayService paymentService;
  final StorageService storage;

  List<SubscriptionPlan> _plans = [];
  UserSubscription _subscription = UserSubscription.free;
  PaymentStatus _paymentStatus = PaymentStatus.idle;
  PaymentReceipt? _lastReceipt;
  final List<PaymentReceipt> _receiptHistory = [];

  List<SubscriptionPlan> get plans => List.unmodifiable(_plans);
  UserSubscription get subscription => _subscription;
  bool get isPremium => _subscription.isActive;
  bool get isAdFree =>
      _subscription.isActive && (_subscription.plan?.includesAdFree ?? false);
  int get daysRemaining => _subscription.daysRemaining;
  bool get isExpiringSoon => _subscription.isExpiringSoon;
  PaymentStatus get paymentStatus => _paymentStatus;
  PaymentReceipt? get lastReceipt => _lastReceipt;
  List<PaymentReceipt> get receiptHistory => List.unmodifiable(_receiptHistory);
  String get gatewayName => paymentService.providerName;

  /// Plan suggested for quick renewal (current plan if subscribed, otherwise popular plan).
  SubscriptionPlan get recommendedRenewalPlan =>
      _subscription.plan ??
      _plans.firstWhere(
        (p) => p.isMostPopular,
        orElse: () => _plans.first,
      );

  void _restoreSubscription() {
    final planId = storage.activePlanId;
    final expiresIso = storage.subExpiresIso;
    if (planId == null || expiresIso == null) return;

    final expiresAt = DateTime.tryParse(expiresIso);
    if (expiresAt == null || expiresAt.isBefore(DateTime.now())) {
      _subscription = UserSubscription.free;
      return;
    }

    final matchedPlan = _plans.where((p) => p.id == planId).firstOrNull;
    if (matchedPlan != null) {
      _subscription = UserSubscription(
        isActive: true,
        plan: matchedPlan,
        startedAt: expiresAt.subtract(Duration(days: matchedPlan.durationDays)),
        expiresAt: expiresAt,
        paymentReference: storage.subRef,
        paymentMethod: storage.subMethod,
      );
    }
  }

  /// Loads subscription plans and status dynamically from Laravel REST API.
  Future<void> loadPlansAndStatus() async {
    final freshPlans = await paymentService.fetchPlansFromApi();
    if (freshPlans.isNotEmpty) {
      _plans = freshPlans;
      notifyListeners();
    }
    await refreshSubscriptionStatus();
  }

  /// Refreshes user subscription status from Laravel backend API (`GET /subscriptions/status`).
  Future<void> refreshSubscriptionStatus() async {
    final status = await paymentService.fetchSubscriptionStatus();
    if (status != null) {
      _subscription = status;
      if (status.isActive && status.plan != null) {
        await storage.saveSubscription(
          planId: status.plan!.id,
          expiresAt: status.expiresAt ?? DateTime.now().add(const Duration(days: 30)),
          reference: status.paymentReference ?? 'API_SYNC',
          method: status.paymentMethod ?? 'Zainpay',
        );
      }
      notifyListeners();
    }
  }

  /// Checks if the current user can watch a given movie (Free or active Premium).
  bool canWatchMovie({required bool isMoviePremium}) {
    if (!isMoviePremium) return true;
    return isPremium;
  }

  Future<PaymentReceipt> checkoutPlan({
    required SubscriptionPlan plan,
    required PaymentMethodType method,
    required String customerPhone,
    required String customerName,
    bool simulateFailure = false,
  }) async {
    _paymentStatus = PaymentStatus.initializing;
    notifyListeners();

    await Future<void>.delayed(const Duration(milliseconds: 300));
    _paymentStatus = PaymentStatus.processing;
    notifyListeners();

    final receipt = await paymentService.processSubscriptionPayment(
      plan: plan,
      method: method,
      customerPhone: customerPhone,
      customerName: customerName,
      simulateFailure: simulateFailure,
    );

    _lastReceipt = receipt;
    _paymentStatus = receipt.status;

    if (receipt.status == PaymentStatus.succeeded) {
      final now = DateTime.now();
      // If renewing an active plan, extend from current expiry so remaining days are preserved.
      final baseDate = (_subscription.isActive &&
              _subscription.expiresAt != null &&
              _subscription.expiresAt!.isAfter(now))
          ? _subscription.expiresAt!
          : now;
      final expiresAt = baseDate.add(Duration(days: plan.durationDays));

      _subscription = UserSubscription(
        isActive: true,
        plan: plan,
        startedAt: _subscription.startedAt ?? now,
        expiresAt: expiresAt,
        paymentReference: receipt.transactionRef,
        paymentMethod: method.title,
      );
      _receiptHistory.insert(0, receipt);
      await storage.saveSubscription(
        planId: plan.id,
        expiresAt: expiresAt,
        reference: receipt.transactionRef,
        method: method.title,
      );
    }

    notifyListeners();
    return receipt;
  }

  /// Activates a subscription plan using a 12-digit voucher token purchased from INDIYAFLIX.
  ///
  /// Token prefix mapping (demo/local validation before backend integration):
  /// - Starts with `1` -> Weekly Plan (7 days)
  /// - Starts with `3` -> 3-Month Plan (90 days)
  /// - Any other valid 12-digit code -> Monthly Plan (30 days)
  Future<({bool success, String message, SubscriptionPlan? plan})>
      activateWithToken(String rawToken) async {
    final digits = rawToken.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length != 12) {
      return (
        success: false,
        message: 'Please enter a valid 12-digit INDIYAFLIX token.',
        plan: null,
      );
    }

    await Future<void>.delayed(const Duration(milliseconds: 550));

    final SubscriptionPlan matchedPlan;
    if (digits.startsWith('1')) {
      matchedPlan = _plans.firstWhere(
        (p) => p.id == 'plan_weekly',
        orElse: () => _plans.first,
      );
    } else if (digits.startsWith('3')) {
      matchedPlan = _plans.firstWhere(
        (p) => p.id == 'plan_3month',
        orElse: () => _plans.last,
      );
    } else {
      matchedPlan = _plans.firstWhere(
        (p) => p.id == 'plan_monthly',
        orElse: () => _plans.first,
      );
    }

    final now = DateTime.now();
    final baseDate = (_subscription.isActive &&
            _subscription.expiresAt != null &&
            _subscription.expiresAt!.isAfter(now))
        ? _subscription.expiresAt!
        : now;
    final expiresAt = baseDate.add(Duration(days: matchedPlan.durationDays));
    final tokenRef =
        'TKN-${digits.substring(0, 4)}-${digits.substring(4, 8)}-${digits.substring(8)}';

    _subscription = UserSubscription(
      isActive: true,
      plan: matchedPlan,
      startedAt: _subscription.startedAt ?? now,
      expiresAt: expiresAt,
      paymentReference: tokenRef,
      paymentMethod: '12-Digit Token',
    );

    final receipt = PaymentReceipt(
      transactionRef: tokenRef,
      plan: matchedPlan,
      method: PaymentMethodType.zainpayBankTransfer,
      amountNaira: matchedPlan.priceNaira,
      timestamp: now,
      status: PaymentStatus.succeeded,
      message: '${matchedPlan.name} activated with 12-digit token.',
    );
    _lastReceipt = receipt;
    _receiptHistory.insert(0, receipt);

    await storage.saveSubscription(
      planId: matchedPlan.id,
      expiresAt: expiresAt,
      reference: tokenRef,
      method: '12-Digit Token',
    );

    notifyListeners();
    return (
      success: true,
      message:
          '${matchedPlan.name} activated (+${matchedPlan.durationDays} days)!',
      plan: matchedPlan,
    );
  }

  void resetPaymentState() {
    _paymentStatus = PaymentStatus.idle;
    notifyListeners();
  }

  Future<void> cancelSubscription() async {
    _subscription = UserSubscription.free;
    await storage.clearSubscription();
    notifyListeners();
  }
}
