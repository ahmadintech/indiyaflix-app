import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import 'indiyaflix_logo.dart';
import 'primary_button.dart';

/// Subtle light-mode canvas background with faint cinema dot-grid & warm accent rings.
class LightPatternBackground extends StatelessWidget {
  const LightPatternBackground({
    super.key,
    required this.child,
    this.showAccentRings = true,
  });

  final Widget child;
  final bool showAccentRings;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (isDark) return child;

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _SubtlePatternPainter(showAccentRings: showAccentRings),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

class _SubtlePatternPainter extends CustomPainter {
  const _SubtlePatternPainter({required this.showAccentRings});

  final bool showAccentRings;

  @override
  void paint(Canvas canvas, Size size) {
    // Base soft light gradient
    final bgPaint = Paint()
      ..shader = const LinearGradient(
        colors: [
          Color(0xFFFFFFFF),
          Color(0xFFF6F8FC),
          Color(0xFFFDF2F4),
        ],
        stops: [0.0, 0.58, 1.0],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, bgPaint);

    // Subtle soft dot-matrix pattern
    final dotPaint = Paint()
      ..color = const Color(0xFF94A3B8).withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;

    const spacing = 26.0;
    for (double y = 14; y < size.height; y += spacing) {
      for (double x = 14; x < size.width; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.15, dotPaint);
      }
    }

    if (showAccentRings) {
      // Soft top-right crimson cinema glow & thin geometric arc
      final topGlow = Paint()
        ..color = AppColors.primaryAccent.withValues(alpha: 0.055)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(size.width * 0.92, 64), 130, topGlow);

      final ringPaint = Paint()
        ..color = AppColors.primaryAccent.withValues(alpha: 0.08)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawCircle(Offset(size.width * 0.92, 64), 96, ringPaint);
      canvas.drawCircle(Offset(size.width * 0.92, 64), 152, ringPaint);

      // Soft bottom-left warm amber glow
      final bottomGlow = Paint()
        ..color = AppColors.secondaryAccent.withValues(alpha: 0.08)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(24, size.height * 0.84),
        120,
        bottomGlow,
      );

      final bottomRing = Paint()
        ..color = AppColors.secondaryAccent.withValues(alpha: 0.13)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;
      canvas.drawCircle(
        Offset(24, size.height * 0.84),
        88,
        bottomRing,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SubtlePatternPainter oldDelegate) =>
      oldDelegate.showAccentRings != showAccentRings;
}

/// Clean auth-only gate shown on Subscription & Profile screens for unauthenticated guests.
class AuthRequiredGate extends StatelessWidget {
  const AuthRequiredGate({
    super.key,
    required this.icon,
    required this.badgeLabel,
    required this.title,
    required this.subtitle,
    required this.highlights,
    required this.loginReason,
  });

  final IconData icon;
  final String badgeLabel;
  final String title;
  final String subtitle;
  final List<String> highlights;
  final String loginReason;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: LightPatternBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.xl,
                24,
                AppSpacing.xl,
                100,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  children: [
                    const IndiyaflixLogo(size: 24),
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusXl),
                        border: Border.all(color: theme.colorScheme.outline),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A)
                                .withValues(alpha: 0.06),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 68,
                            height: 68,
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              color: AppColors.primaryAccent,
                              size: 32,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              badgeLabel,
                              style: const TextStyle(
                                color: AppColors.primaryAccent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 18),
                          ...highlights.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_rounded,
                                    color: AppColors.success,
                                    size: 18,
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      item,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: theme.colorScheme.onSurface,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          PrimaryButton(
                            label: 'Sign In',
                            icon: Icons.login_rounded,
                            onPressed: () => context.push(
                              '/login',
                              extra: loginReason,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              onPressed: () => context.push(
                                '/register',
                                extra: loginReason,
                              ),
                              icon: const Icon(
                                Icons.person_add_alt_1_rounded,
                                size: 19,
                              ),
                              label: const Text('Create Account'),
                            ),
                          ),
                        ],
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
