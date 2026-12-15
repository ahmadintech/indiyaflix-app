import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../models/subscription_plan.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/subscription_provider.dart';

/// Displays Zainpay mock checkout receipt (success or failure) with next actions.
class PaymentConfirmationScreen extends StatelessWidget {
  const PaymentConfirmationScreen({
    super.key,
    required this.receipt,
  });

  final PaymentReceipt receipt;

  @override
  Widget build(BuildContext context) {
    final succeeded = receipt.status == PaymentStatus.succeeded;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(succeeded ? 'Payment Confirmed' : 'Payment Failed'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                children: [
                  Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: succeeded
                          ? AppColors.successSoft
                          : AppColors.primaryAccentSoft,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: succeeded ? AppColors.success : AppColors.error,
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      succeeded
                          ? Icons.check_rounded
                          : Icons.close_rounded,
                      size: 44,
                      color: succeeded ? AppColors.success : AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    succeeded
                        ? 'Welcome to INDIYAFLIX Premium!'
                        : 'Payment Could Not Be Completed',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    receipt.message ?? '',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),

                  // Transaction Receipt Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: Column(
                      children: [
                        _ReceiptRow(
                          label: 'Transaction Ref',
                          value: receipt.transactionRef,
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Plan',
                          value: receipt.plan.name,
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Amount',
                          value: AppFormatters.currencyNaira(
                            receipt.amountNaira,
                          ),
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Payment Method',
                          value: receipt.method.title,
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Gateway',
                          value: 'Zainpay / Local Mobile Money',
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Date',
                          value: AppFormatters.fullDate(receipt.timestamp),
                        ),
                        const Divider(height: 20),
                        _ReceiptRow(
                          label: 'Status',
                          value: succeeded ? 'SUCCESSFUL' : 'FAILED',
                          valueColor:
                              succeeded ? AppColors.success : AppColors.error,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  if (succeeded) ...[
                    PrimaryButton(
                      label: 'Start Watching Premium Movies',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () {
                        context.read<SubscriptionProvider>().resetPaymentState();
                        context.read<AppStateProvider>().setTabIndex(0);
                        context.go('/main');
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () {
                        context.read<SubscriptionProvider>().resetPaymentState();
                        context.pushReplacement('/my-subscription');
                      },
                      icon: const Icon(Icons.card_membership_rounded, size: 18),
                      label: const Text('View My Subscription & Expiry Date'),
                    ),
                  ] else ...[
                    PrimaryButton(
                      label: 'Try Another Payment Method',
                      icon: Icons.refresh_rounded,
                      onPressed: () {
                        context.read<SubscriptionProvider>().resetPaymentState();
                        context.pushReplacement(
                          '/payment-selection',
                          extra: receipt.plan,
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: () {
                        context.read<SubscriptionProvider>().resetPaymentState();
                        context.go('/main');
                      },
                      child: const Text('Return to App'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
    required this.label,
    required this.value,
    this.valueColor,
  });

  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: valueColor,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
      ],
    );
  }
}
