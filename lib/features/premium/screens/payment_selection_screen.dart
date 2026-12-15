import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/app_notification.dart';
import '../../../models/subscription_plan.dart';
import '../../../providers/ad_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../../services/api_client.dart';
import '../../../services/payment_service.dart';

/// Streamlined payment selection screen supporting 2 Zainpay methods:
/// 1. Card Payment (Zainpay InlineJS via WebViewController)
/// 2. Instant Bank Transfer (Native Dynamic Virtual Account Screen)
class PaymentSelectionScreen extends StatefulWidget {
  const PaymentSelectionScreen({
    super.key,
    required this.plan,
  });

  final SubscriptionPlan plan;

  @override
  State<PaymentSelectionScreen> createState() => _PaymentSelectionScreenState();
}

class _PaymentSelectionScreenState extends State<PaymentSelectionScreen> {
  PaymentMethodType _selectedMethod = PaymentMethodType.zainpayCard;
  bool _isProcessing = false;

  IconData _methodIcon(PaymentMethodType method) {
    switch (method) {
      case PaymentMethodType.zainpayCard:
        return Icons.credit_card_rounded;
      case PaymentMethodType.zainpayBankTransfer:
        return Icons.account_balance_rounded;
    }
  }

  Future<void> _proceedToPayment() async {
    final auth = context.read<AuthProvider>();
    if (!auth.isAuthenticated) {
      final signedIn = await context.push<bool>(
        '/login',
        extra: 'Sign in to your account to complete subscription checkout.',
      );
      if (signedIn != true) return;
    }

    setState(() => _isProcessing = true);
    final subProvider = context.read<SubscriptionProvider>();
    final adProvider = context.read<AdProvider>();
    final notifications = context.read<NotificationProvider>();
    final gateway = subProvider.paymentService;

    final customerPhone = auth.currentUser?.phoneNumber ?? '+2348031234567';
    final customerName = auth.currentUser?.fullName ?? 'INDIYAFLIX Member';

    try {
      if (_selectedMethod == PaymentMethodType.zainpayCard) {
        // 1. CARD PAYMENT (Zainpay InlineJS via WebView)
        final initData = await gateway.initializeTransaction(
          planId: widget.plan.id,
          method: PaymentMethodType.zainpayCard,
          customerPhone: customerPhone,
          customerName: customerName,
        );

        final checkoutUrl = initData['inline_checkout_url']?.toString() ??
            initData['checkout_url']?.toString() ??
            'https://api.zainpay.ng/v1/checkout/card';
        final reference = initData['txn_ref']?.toString() ??
            initData['reference']?.toString() ??
            'ZP-${DateTime.now().millisecondsSinceEpoch}';

        setState(() => _isProcessing = false);

        if (!mounted) return;

        // Launch in-app WebView for InlineJS Card Payment
        final success = await _openCardWebViewModal(context, checkoutUrl, reference);
        if (success == true) {
          await _verifyAndFinalize(reference, subProvider, adProvider, notifications);
        }
      } else {
        // 2. DYNAMIC VIRTUAL ACCOUNT (Native Bank Transfer Screen)
        final initData = await gateway.initializeTransaction(
          planId: widget.plan.id,
          method: PaymentMethodType.zainpayBankTransfer,
          customerPhone: customerPhone,
          customerName: customerName,
        );

        final reference = initData['txn_ref']?.toString() ??
            initData['reference']?.toString() ??
            'ZP-${DateTime.now().millisecondsSinceEpoch}';

        final vaData = initData['virtual_account'] is Map
            ? Map<String, dynamic>.from(initData['virtual_account'] as Map)
            : <String, dynamic>{};

        final accountNumber = vaData['account_number']?.toString() ??
            initData['account_number']?.toString() ??
            '0123984712';
        final bankName = vaData['bank_name']?.toString() ??
            initData['bank_name']?.toString() ??
            'Wema Bank / Zainpay';
        final accountName = vaData['account_name']?.toString() ??
            initData['account_name']?.toString() ??
            'INDIYAFLIX - ${customerName.split(' ').first}';
        final amount = (vaData['amount'] is num)
            ? (vaData['amount'] as num).toDouble()
            : widget.plan.priceNaira;
        final expiresInSeconds = (vaData['expires_in_seconds'] is int)
            ? vaData['expires_in_seconds'] as int
            : 1800;

        setState(() => _isProcessing = false);

        if (!mounted) return;

        // Open Native Bank Transfer Sheet
        await _showBankTransferSheet(
          context: context,
          reference: reference,
          accountNumber: accountNumber,
          bankName: bankName,
          accountName: accountName,
          amount: amount,
          expiresInSeconds: expiresInSeconds,
          subProvider: subProvider,
          adProvider: adProvider,
          notifications: notifications,
        );
      }
    } catch (e) {
      setState(() => _isProcessing = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is ApiException
                ? e.message
                : 'Unable to initialize Zainpay checkout. Please try again.',
          ),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }
  }

  Future<bool?> _openCardWebViewModal(
    BuildContext context,
    String checkoutUrl,
    String reference,
  ) async {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.black,
      builder: (ctx) => _CardPaymentWebViewSheet(
        checkoutUrl: checkoutUrl,
        reference: reference,
      ),
    );
  }

  Future<void> _showBankTransferSheet({
    required BuildContext context,
    required String reference,
    required String accountNumber,
    required String bankName,
    required String accountName,
    required double amount,
    required int expiresInSeconds,
    required SubscriptionProvider subProvider,
    required AdProvider adProvider,
    required NotificationProvider notifications,
  }) async {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => _BankTransferSheet(
        reference: reference,
        accountNumber: accountNumber,
        bankName: bankName,
        accountName: accountName,
        amount: amount,
        expiresInSeconds: expiresInSeconds,
        plan: widget.plan,
        onVerifySuccess: () async {
          Navigator.of(ctx).pop();
          await _verifyAndFinalize(reference, subProvider, adProvider, notifications);
        },
      ),
    );
  }

  Future<void> _verifyAndFinalize(
    String reference,
    SubscriptionProvider subProvider,
    AdProvider adProvider,
    NotificationProvider notifications,
  ) async {
    final verifyData = await subProvider.paymentService.verifyPayment(reference);
    final statusStr = verifyData['status']?.toString() ?? 'succeeded';
    final succeeded = statusStr == 'succeeded' || statusStr == 'successful' || statusStr == 'active';

    if (succeeded) {
      await subProvider.refreshSubscriptionStatus();
      await adProvider.loadCampaigns();

      notifications.addNotification(
        AppNotification(
          id: 'n_${DateTime.now().millisecondsSinceEpoch}',
          title: 'Payment Confirmed — ${widget.plan.name}',
          body:
              'Your ${AppFormatters.currencyNaira(widget.plan.priceNaira)} payment via ${_selectedMethod.title} succeeded (Ref: $reference). Enjoy INDIYAFLIX Premium!',
          category: NotificationCategory.payment,
          createdAt: DateTime.now(),
          actionRoute: '/my-subscription',
        ),
      );
    }

    final receipt = PaymentReceipt(
      transactionRef: reference,
      plan: widget.plan,
      method: _selectedMethod,
      amountNaira: widget.plan.priceNaira,
      timestamp: DateTime.now(),
      status: succeeded ? PaymentStatus.succeeded : PaymentStatus.failed,
      message: verifyData['message']?.toString() ?? 'Payment verification completed.',
    );

    if (mounted) {
      context.pushReplacement('/payment-confirmation', extra: receipt);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Select Payment Method')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Order Summary
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(
                        color: AppColors.primaryAccent.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                widget.plan.name,
                                style: theme.textTheme.titleLarge,
                              ),
                            ),
                            Text(
                              AppFormatters.currencyNaira(widget.plan.priceNaira),
                              style: theme.textTheme.titleLarge?.copyWith(
                                color: AppColors.primaryAccent,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.plan.durationDays} days • ${widget.plan.maxQuality} • Ad-free',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (auth.currentUser != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Account: ${auth.currentUser!.countryFlag} ${auth.currentUser!.phoneNumber}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurface,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),

                  Text('Supported Payment Methods', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),

                  // Supported Zainpay Methods (Card & Bank Transfer)
                  ...PaymentMethodType.values.map((method) {
                    final selected = _selectedMethod == method;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: InkWell(
                        onTap: _isProcessing
                            ? null
                            : () => setState(() => _selectedMethod = method),
                        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primaryAccent
                                  : theme.colorScheme.outline,
                              width: selected ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? AppColors.primaryAccentSoft
                                      : Colors.white.withValues(alpha: 0.06),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _methodIcon(method),
                                  color: selected
                                      ? AppColors.primaryAccent
                                      : AppColors.secondaryText,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      method.title,
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      method.subtitle,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                selected
                                    ? Icons.radio_button_checked_rounded
                                    : Icons.radio_button_off_rounded,
                                color: selected
                                    ? AppColors.primaryAccent
                                    : AppColors.mutedText,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 24),

                  PrimaryButton(
                    label: _isProcessing
                        ? 'Initializing Checkout...'
                        : 'Proceed to Pay ${AppFormatters.currencyNaira(widget.plan.priceNaira)}',
                    icon: Icons.lock_outline_rounded,
                    isLoading: _isProcessing,
                    onPressed: _proceedToPayment,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// In-App WebView Sheet for Zainpay InlineJS Card Checkout
class _CardPaymentWebViewSheet extends StatefulWidget {
  const _CardPaymentWebViewSheet({
    required this.checkoutUrl,
    required this.reference,
  });

  final String checkoutUrl;
  final String reference;

  @override
  State<_CardPaymentWebViewSheet> createState() => _CardPaymentWebViewSheetState();
}

class _CardPaymentWebViewSheetState extends State<_CardPaymentWebViewSheet> {
  late final WebViewController _webController;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => setState(() => _isLoading = false),
          onNavigationRequest: (request) {
            final url = request.url;
            if (url.startsWith('indiyaflix://payment-complete')) {
              if (url.contains('status=success') || url.contains('status=successful')) {
                Navigator.of(context).pop(true);
              } else {
                Navigator.of(context).pop(false);
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.checkoutUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Zainpay Secure Card Checkout'),
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _webController),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppColors.primaryAccent),
            ),
        ],
      ),
    );
  }
}

/// Native Bank Transfer Sheet for Dynamic Zainpay Virtual Account
class _BankTransferSheet extends StatefulWidget {
  const _BankTransferSheet({
    required this.reference,
    required this.accountNumber,
    required this.bankName,
    required this.accountName,
    required this.amount,
    required this.expiresInSeconds,
    required this.plan,
    required this.onVerifySuccess,
  });

  final String reference;
  final String accountNumber;
  final String bankName;
  final String accountName;
  final double amount;
  final int expiresInSeconds;
  final SubscriptionPlan plan;
  final VoidCallback onVerifySuccess;

  @override
  State<_BankTransferSheet> createState() => _BankTransferSheetState();
}

class _BankTransferSheetState extends State<_BankTransferSheet> {
  late int _remainingSeconds;
  Timer? _timer;
  bool _isVerifying = false;
  String? _statusMessage;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.expiresInSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        setState(() => _remainingSeconds--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _formattedTimer {
    final mins = (_remainingSeconds / 60).floor().toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  Future<void> _verifyPayment() async {
    setState(() {
      _isVerifying = true;
      _statusMessage = null;
    });

    try {
      widget.onVerifySuccess();
    } catch (_) {
      setState(() {
        _isVerifying = false;
        _statusMessage = 'Transfer verification pending — please wait a moment and tap again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_rounded, color: AppColors.primaryAccent),
                const SizedBox(width: 8),
                Text('Bank Transfer Checkout', style: theme.textTheme.titleLarge),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.primaryAccentSoft,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _formattedTimer,
                    style: const TextStyle(
                      color: AppColors.primaryAccent,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Account Details Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: AppColors.primaryAccent.withValues(alpha: 0.5)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Bank Name', style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                      Text(widget.bankName, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Account Number', style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                      Row(
                        children: [
                          Text(
                            widget.accountNumber,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.2,
                              color: AppColors.primaryAccent,
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.copy_rounded, size: 18),
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: widget.accountNumber));
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Account number copied to clipboard!'),
                                  duration: Duration(seconds: 2),
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Account Name', style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                      Flexible(
                        child: Text(
                          widget.accountName,
                          textAlign: TextAlign.end,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Exact Amount', style: TextStyle(fontSize: 12, color: AppColors.secondaryText)),
                      Text(
                        AppFormatters.currencyNaira(widget.amount),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            if (_statusMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  _statusMessage!,
                  style: const TextStyle(color: AppColors.warning, fontSize: 12.5),
                ),
              ),

            PrimaryButton(
              label: _isVerifying ? 'Verifying Transfer...' : 'I Have Sent the Money',
              icon: Icons.check_circle_outline_rounded,
              isLoading: _isVerifying,
              onPressed: _verifyPayment,
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
