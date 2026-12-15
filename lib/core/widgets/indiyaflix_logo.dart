import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';
import '../constants/app_colors.dart';

/// Unique INDIYAFLIX brand logo combining a cinematic play emblem and wordmark.
class IndiyaflixLogo extends StatelessWidget {
  const IndiyaflixLogo({
    super.key,
    this.size = 26,
    this.showTagline = false,
    this.compact = false,
  });

  final double size;
  final bool showTagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final wordPrimary = isDark ? Colors.white : AppColors.lightPrimaryText;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Cinematic Play-Aperture Emblem
              Container(
                width: size * 1.18,
                height: size * 1.18,
                decoration: BoxDecoration(
                  gradient: AppColors.redGradient,
                  borderRadius: BorderRadius.circular(size * 0.3),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryAccent.withValues(alpha: 0.42),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Subtle film strip corner ticks
                    Positioned(
                      top: 3,
                      left: 4,
                      child: Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 3,
                      right: 4,
                      child: Container(
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          color: AppColors.secondaryAccent.withValues(alpha: 0.9),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: size * 0.82,
                    ),
                  ],
                ),
              ),
              if (!compact) ...[
                SizedBox(width: size * 0.34),
                RichText(
                  text: TextSpan(
                    style: GoogleFonts.outfit(
                      fontSize: size,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      height: 1.0,
                    ),
                    children: [
                      TextSpan(
                        text: 'INDIYA',
                        style: TextStyle(color: wordPrimary),
                      ),
                      const TextSpan(
                        text: 'FLIX',
                        style: TextStyle(color: AppColors.primaryAccent),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        if (showTagline) ...[
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              'CINEMA WITHOUT BOUNDARIES',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                letterSpacing: 2.2,
                color: AppColors.secondaryText,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
