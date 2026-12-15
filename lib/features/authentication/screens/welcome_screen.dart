import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/indiyaflix_logo.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../core/widgets/primary_button.dart';

/// Optional Welcome screen allowing instant guest browsing or phone-only sign-in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const MovieArtworkImage(
            imageUrl:
                'https://images.unsplash.com/photo-1489599849927-2ee91cede3ba?auto=format&fit=crop&w=1080&q=85',
            title: 'INDIYAFLIX Cinema',
            accentColors: [Color(0xFF450A0A), Color(0xFF080B12)],
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x99080B12),
                  Color(0xBF080B12),
                  Color(0xF5080B12),
                  Color(0xFF080B12),
                ],
                stops: [0.0, 0.45, 0.72, 1.0],
              ),
            ),
          ),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.vertical -
                      (AppSpacing.xl * 2),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 12),
                      child: IndiyaflixLogo(size: 28, showTagline: true),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 64),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: const [
                            _FeaturePill(
                              icon: Icons.translate_rounded,
                              label: 'Algaita • Sultan • Mega • Fikira',
                            ),
                            _FeaturePill(
                              icon: Icons.phone_android_rounded,
                              label: 'Standard & Quick Sign In',
                            ),
                            _FeaturePill(
                              icon: Icons.bolt_rounded,
                              label: 'Free & Premium',
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Indian-Hausa Movies.\nOne Cinematic Home.',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(color: Colors.white, fontSize: 30),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Explore Dan Tawaye, Magauci, Danfara, Sarki, and hundreds of Hausa-translated Indian films immediately.',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: AppColors.secondaryText,
                                  ),
                        ),
                        const SizedBox(height: 28),
                        PrimaryButton(
                          label: 'Explore Movies Now',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () => context.go('/main'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/login'),
                          icon: const Icon(Icons.login_rounded, size: 20),
                          label: const Text('Sign In / Create Account'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.25),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  const _FeaturePill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.secondaryAccent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
