import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';

/// Resilient movie poster / backdrop renderer with cinematic placeholder fallback.
class MovieArtworkImage extends StatelessWidget {
  const MovieArtworkImage({
    super.key,
    required this.imageUrl,
    required this.title,
    this.accentColors = const [Color(0xFF1F2937), Color(0xFF0B1120)],
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.width,
    this.height,
  });

  final String imageUrl;
  final String title;
  final List<Color> accentColors;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final Widget child;
    if (imageUrl.startsWith('assets/')) {
      child = Image.asset(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => _CinematicFallback(
          title: title,
          colors: accentColors,
          showLoadingPulse: false,
        ),
      );
    } else {
      child = CachedNetworkImage(
        imageUrl: imageUrl,
        width: width,
        height: height,
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 260),
        placeholder: (context, url) => _CinematicFallback(
          title: title,
          colors: accentColors,
          showLoadingPulse: true,
        ),
        errorWidget: (context, url, error) => _CinematicFallback(
          title: title,
          colors: accentColors,
          showLoadingPulse: false,
        ),
      );
    }

    if (borderRadius != null) {
      return ClipRRect(
        borderRadius: borderRadius!,
        child: child,
      );
    }
    return child;
  }
}

class _CinematicFallback extends StatelessWidget {
  const _CinematicFallback({
    required this.title,
    required this.colors,
    required this.showLoadingPulse,
  });

  final String title;
  final List<Color> colors;
  final bool showLoadingPulse;

  @override
  Widget build(BuildContext context) {
    final gradientColors = colors.length >= 2
        ? colors
        : const [Color(0xFF1E293B), Color(0xFF080B12)];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(
            top: -24,
            right: -24,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.movie_filter_rounded,
                        color: Colors.white.withValues(alpha: 0.4),
                        size: 26,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                        ),
                      ),
                      if (showLoadingPulse) ...[
                        const SizedBox(height: 6),
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 1.6,
                            color: AppColors.primaryAccent.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
