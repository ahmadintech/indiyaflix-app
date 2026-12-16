import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/indiyaflix_logo.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../providers/auth_provider.dart';

/// Screen displayed when Nigerian user registration requires email verification before full app access.
class EmailVerificationScreen extends StatefulWidget {
  const EmailVerificationScreen({
    super.key,
    this.userEmail,
  });

  final String? userEmail;

  @override
  State<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends State<EmailVerificationScreen> {
  bool _isChecking = false;
  bool _isResending = false;

  Future<void> _checkStatus() async {
    setState(() => _isChecking = true);
    final auth = context.read<AuthProvider>();
    final verified = await auth.checkEmailVerificationStatus();

    if (!mounted) return;
    setState(() => _isChecking = false);

    if (verified) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email verified successfully! Welcome to INDIYAFLIX.'),
          backgroundColor: AppColors.success,
        ),
      );
      context.go('/main');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email not verified yet. Please check your inbox and tap the link.'),
          backgroundColor: AppColors.warning,
        ),
      );
    }
  }

  Future<void> _resendEmail() async {
    final auth = context.read<AuthProvider>();
    final targetEmail = widget.userEmail ?? auth.currentUser?.email ?? '';
    if (targetEmail.isEmpty) return;

    setState(() => _isResending = true);
    final sent = await auth.resendVerificationEmail(targetEmail);

    if (!mounted) return;
    setState(() => _isResending = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sent
              ? 'Verification email resent to $targetEmail. Please check your inbox.'
              : 'Could not resend email. Please try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final targetEmail = widget.userEmail ?? auth.currentUser?.email ?? 'your email';
    final theme = Theme.of(context);

    return Scaffold(
      body: LightPatternBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    const IndiyaflixLogo(size: 28),
                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: const BoxDecoration(
                        color: AppColors.primaryAccentSoft,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.mark_email_unread_rounded,
                        size: 48,
                        color: AppColors.primaryAccent,
                      ),
                    ),
                    const SizedBox(height: 20),

                    Text(
                      'Verify Your Email Address',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),

                    Text(
                      'We sent a verification link to:\n$targetEmail\n\nPlease open your email inbox and tap the verification link to activate your INDIYAFLIX account.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),

                    PrimaryButton(
                      label: _isChecking ? 'Checking Status...' : 'I Have Verified / Check Status',
                      icon: Icons.check_circle_outline_rounded,
                      isLoading: _isChecking,
                      onPressed: _checkStatus,
                    ),
                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isResending ? null : _resendEmail,
                        icon: const Icon(Icons.send_rounded, size: 18),
                        label: Text(_isResending ? 'Resending Link...' : 'Resend Verification Email'),
                      ),
                    ),
                    const SizedBox(height: 18),

                    TextButton(
                      onPressed: () => context.pushReplacement('/login'),
                      child: const Text(
                        'Sign In with Another Account',
                        style: TextStyle(
                          color: AppColors.primaryAccent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
