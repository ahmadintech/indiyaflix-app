import 'package:material_ui/material_ui.dart';
import '../../models/movie.dart';
import '../../models/watch_history_item.dart';
import '../constants/app_colors.dart';
import '../constants/app_spacing.dart';
import '../utils/formatters.dart';
import 'movie_image.dart';

/// Standard vertical INDIYAFLIX movie poster card with translator studio badge, year, and Free/Premium pill.
class MoviePosterCard extends StatefulWidget {
  const MoviePosterCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.width = 150,
    this.height = 222,
    this.showGenre = false,
  });

  final Movie movie;
  final VoidCallback onTap;
  final double width;
  final double? height;
  final bool showGenre;

  @override
  State<MoviePosterCard> createState() => _MoviePosterCardState();
}

class _MoviePosterCardState extends State<MoviePosterCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final movie = widget.movie;

    final posterBox = Stack(
      fit: StackFit.expand,
      children: [
        MovieArtworkImage(
          imageUrl: movie.posterUrl,
          title: movie.title,
          accentColors: movie.accentColors,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        ),
        // Subtle bottom vignette for legibility
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 0.8,
                ),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.16),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.72),
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
        ),
        // Free or Premium Badge
        Positioned(
          top: 8,
          left: 8,
          child: AccessBadge(isPremium: movie.isPremium),
        ),
        // Series Badge (Top Right)
        if (movie.isSeries)
          const Positioned(
            top: 8,
            right: 8,
            child: SeriesBadge(),
          ),
        // Translation Studio Badge (Algaita, Sultan, Kamfa, etc.)
        Positioned(
          bottom: 8,
          left: 8,
          right: 8,
          child: Align(
            alignment: Alignment.centerLeft,
            child: TranslatorBadge(translator: movie.translator),
          ),
        ),
      ],
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: SizedBox(
          width: widget.width,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize:
                widget.height == null ? MainAxisSize.max : MainAxisSize.min,
            children: [
              if (widget.height != null)
                SizedBox(
                  width: widget.width,
                  height: widget.height,
                  child: posterBox,
                )
              else
                Expanded(child: posterBox),
              const SizedBox(height: 7),
              Text(
                movie.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.15,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    '${movie.releaseYear}',
                    style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    width: 3,
                    height: 3,
                    decoration: const BoxDecoration(
                      color: AppColors.mutedText,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.showGenre
                          ? movie.primaryGenre
                          : AppFormatters.movieDuration(movie.durationMinutes),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Widescreen landscape movie poster card (16:9) ideal for Explore light catchy design.
class LandscapeMovieCard extends StatefulWidget {
  const LandscapeMovieCard({
    super.key,
    required this.movie,
    required this.onTap,
    this.lightSurface = true,
    this.width,
  });

  final Movie movie;
  final VoidCallback onTap;
  final bool lightSurface;
  final double? width;

  @override
  State<LandscapeMovieCard> createState() => _LandscapeMovieCardState();
}

class _LandscapeMovieCardState extends State<LandscapeMovieCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final movie = widget.movie;
    final cardBg = widget.lightSurface
        ? Colors.white
        : Theme.of(context).colorScheme.surfaceContainerHighest;
    final titleColor =
        widget.lightSurface ? const Color(0xFF0F172A) : Colors.white;
    final subColor = widget.lightSurface
        ? const Color(0xFF475569)
        : AppColors.secondaryText;
    final borderColor = widget.lightSurface
        ? const Color(0xFFE2E8F0)
        : Theme.of(context).colorScheme.outline;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          width: widget.width,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: borderColor),
            boxShadow: widget.lightSurface
                ? [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.07),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Taller Widescreen Poster Banner
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    MovieArtworkImage(
                      imageUrl: movie.backdropUrl,
                      title: movie.title,
                      accentColors: movie.accentColors,
                    ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.14),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.62),
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: AccessBadge(isPremium: movie.isPremium),
                    ),
                    if (movie.isNewRelease)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryAccent,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'NEW',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 9.5,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      bottom: 10,
                      left: 10,
                      child: TranslatorBadge(
                        translator: movie.translator,
                        showPrefix: true,
                      ),
                    ),
                    Positioned(
                      bottom: 10,
                      right: 10,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.25),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: AppColors.primaryAccent,
                          size: 22,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Crisp Metadata Footer
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      movie.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          '${movie.releaseYear}',
                          style: TextStyle(
                            color: subColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('•', style: TextStyle(color: subColor)),
                        const SizedBox(width: 6),
                        Text(
                          AppFormatters.movieDuration(movie.durationMinutes),
                          style: TextStyle(
                            color: subColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text('•', style: TextStyle(color: subColor)),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            movie.genreLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.primaryAccent.withValues(alpha: 0.9),
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Horizontal card for Continue Watching section with playback progress bar.
class ContinueWatchingCard extends StatelessWidget {
  const ContinueWatchingCard({
    super.key,
    required this.movie,
    required this.historyItem,
    required this.onPlay,
    required this.onInfo,
  });

  final Movie movie;
  final WatchHistoryItem historyItem;
  final VoidCallback onPlay;
  final VoidCallback onInfo;

  @override
  Widget build(BuildContext context) {
    final remainingMin = (historyItem.remainingSeconds / 60).ceil();

    return GestureDetector(
      onTap: onPlay,
      child: Container(
        width: 248,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          border: Border.all(
            color: Theme.of(context).colorScheme.outline.withValues(alpha: 0.7),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 126,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MovieArtworkImage(
                    imageUrl: movie.backdropUrl,
                    title: movie.title,
                    accentColors: movie.accentColors,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.12),
                          Colors.black.withValues(alpha: 0.72),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: AccessBadge(isPremium: movie.isPremium),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: TranslatorBadge(translator: movie.translator),
                  ),
                  Center(
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.primaryAccent.withValues(alpha: 0.92),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primaryAccent.withValues(alpha: 0.4),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.play_arrow_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: LinearProgressIndicator(
                      value: historyItem.progress,
                      minHeight: 4,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        AppColors.primaryAccent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          movie.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${remainingMin}m left • ${(historyItem.progress * 100).round()}%',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onInfo,
                    icon: const Icon(Icons.info_outline_rounded, size: 19),
                    visualDensity: VisualDensity.compact,
                    tooltip: 'Movie details',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Consistent text-only translator studio badge (Algaita, Sultan, Mega, Yusuf Zamani, Fikira).
class TranslatorBadge extends StatelessWidget {
  const TranslatorBadge({
    super.key,
    required this.translator,
    this.showPrefix = false,
  });

  final String translator;
  final bool showPrefix;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
        ),
      ),
      child: Text(
        showPrefix ? 'Fassarar $translator' : translator.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

/// Consistent FREE / PREMIUM pill badge used across movie cards and headers.
class AccessBadge extends StatelessWidget {
  const AccessBadge({
    super.key,
    required this.isPremium,
    this.large = false,
  });

  final bool isPremium;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final bg = isPremium ? AppColors.secondaryAccent : AppColors.success;
    final fg = isPremium ? const Color(0xFF141105) : Colors.white;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 10 : 7,
        vertical: large ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(large ? 8 : 6),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isPremium) ...[
            Icon(
              Icons.workspace_premium_rounded,
              size: large ? 14 : 11,
              color: fg,
            ),
            const SizedBox(width: 3),
          ],
          Text(
            isPremium ? 'PREMIUM' : 'FREE',
            style: TextStyle(
              color: fg,
              fontSize: large ? 11 : 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent SERIES pill badge used across series cards and headers.
class SeriesBadge extends StatelessWidget {
  const SeriesBadge({
    super.key,
    this.large = false,
  });

  final bool large;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 10 : 7,
        vertical: large ? 4 : 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF1D4ED8),
        borderRadius: BorderRadius.circular(large ? 8 : 6),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1D4ED8).withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.playlist_play_rounded,
            size: large ? 14 : 12,
            color: Colors.white,
          ),
          const SizedBox(width: 3),
          Text(
            'SERIES',
            style: TextStyle(
              color: Colors.white,
              fontSize: large ? 11 : 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

