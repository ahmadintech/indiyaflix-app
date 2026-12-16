import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/ad_placement_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../models/ad_config.dart';
import '../../../models/movie.dart';
import '../../../providers/movie_provider.dart';

/// Light, catchy Explore & Discovery screen showcasing taller landscape Indian-Hausa posters
/// and clean search filtering.
class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  MovieAccessFilter _accessFilter = MovieAccessFilter.all;
  MovieSortOption _sortOption = MovieSortOption.popularity;

  static const Color _inkPrimary = Color(0xFF0F172A);
  static const Color _inkSecondary = Color(0xFF475569);
  static const Color _borderLight = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final movieProvider = context.watch<MovieProvider>();
    final results = movieProvider.searchMovies(
      accessFilter: _accessFilter,
      sortOption: _sortOption,
    );
    final spotlight = movieProvider.newReleases;

    final width = MediaQuery.of(context).size.width;
    final landscapeColumns = width >= 980
        ? 3
        : width >= 620
            ? 2
            : 1;

    return Scaffold(
      body: LightPatternBackground(
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primaryAccent,
            onRefresh: movieProvider.refreshCatalog,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
              // Light Catchy Header & Search Launcher
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding,
                    16,
                    AppSpacing.pagePadding,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text(
                              'INDIAN-HAUSA CINEMA',
                              style: TextStyle(
                                color: AppColors.primaryAccent,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Material(
                            color: Colors.white,
                            shape: const CircleBorder(),
                            elevation: 2,
                            shadowColor: Colors.black12,
                            child: IconButton(
                              onPressed: () => context.push('/notifications'),
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                color: _inkPrimary,
                                size: 20,
                              ),
                              tooltip: 'New Releases & Notifications',
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Explore Cinema',
                        style: TextStyle(
                          color: _inkPrimary,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.6,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Catchy White Search Pill
                      InkWell(
                        onTap: () => context.push('/search'),
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: _borderLight),
                            boxShadow: [
                              BoxShadow(
                                color: _inkPrimary.withValues(alpha: 0.06),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.search_rounded,
                                color: AppColors.primaryAccent,
                                size: 22,
                              ),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Search Dan Tawaye, Magauci, Danfara, Algaita...',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: _inkSecondary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.tune_rounded,
                                size: 19,
                                color: _inkPrimary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Featured Landscape Spotlight Carousel
              if (spotlight.isNotEmpty)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 8),
                    child: SizedBox(
                      height: 256,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.pagePadding,
                        ),
                        itemCount: spotlight.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final movie = spotlight[index];
                          return LandscapeMovieCard(
                            movie: movie,
                            width: 280,
                            lightSurface: true,
                            onTap: () => context.push('/movie/${movie.id}'),
                          );
                        },
                      ),
                    ),
                  ),
                ),

              // Backend-controlled Banner Ad
              const SliverToBoxAdapter(
                child: AdPlacementWidget(slot: AdPlacementSlot.bannerAdSpace),
              ),

              // Access + Sort Controls & Title
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.pagePadding,
                    10,
                    AppSpacing.pagePadding,
                    12,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _LightPillChip(
                                    label: 'All Movies',
                                    selected:
                                        _accessFilter == MovieAccessFilter.all,
                                    onTap: () => setState(
                                      () =>
                                          _accessFilter = MovieAccessFilter.all,
                                    ),
                                  ),
                                  _LightPillChip(
                                    label: 'Free',
                                    selected: _accessFilter ==
                                        MovieAccessFilter.freeOnly,
                                    activeColor: AppColors.success,
                                    onTap: () => setState(
                                      () => _accessFilter =
                                          MovieAccessFilter.freeOnly,
                                    ),
                                  ),
                                  _LightPillChip(
                                    label: 'Premium',
                                    selected: _accessFilter ==
                                        MovieAccessFilter.premiumOnly,
                                    activeColor: const Color(0xFFD97706),
                                    onTap: () => setState(
                                      () => _accessFilter =
                                          MovieAccessFilter.premiumOnly,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<MovieSortOption>(
                            initialValue: _sortOption,
                            onSelected: (v) => setState(() => _sortOption = v),
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: MovieSortOption.popularity,
                                child: Text('Sort: Popularity'),
                              ),
                              PopupMenuItem(
                                value: MovieSortOption.newest,
                                child: Text('Sort: Newest'),
                              ),
                            ],
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 11,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: _borderLight),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.sort_rounded,
                                    size: 16,
                                    color: _inkPrimary,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _sortOption == MovieSortOption.newest
                                        ? 'Newest'
                                        : 'Popular',
                                    style: const TextStyle(
                                      color: _inkPrimary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        'All Titles (${results.length})',
                        style: const TextStyle(
                          color: _inkPrimary,
                          fontSize: 16.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Taller Landscape Poster Feed / Grid
              if (results.isEmpty)
                SliverToBoxAdapter(
                  child: EmptyStateWidget(
                    icon: Icons.movie_filter_outlined,
                    title: 'No Movies Found',
                    subtitle: 'Try changing your access filter.',
                    actionLabel: 'Reset Filter',
                    onAction: () => setState(() {
                      _accessFilter = MovieAccessFilter.all;
                    }),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      0,
                      AppSpacing.pagePadding,
                      100,
                    ),
                    child: landscapeColumns == 1
                        ? ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: results.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 14),
                            itemBuilder: (context, index) {
                              final movie = results[index];
                              return LandscapeMovieCard(
                                movie: movie,
                                lightSurface: true,
                                onTap: () =>
                                    context.push('/movie/${movie.id}'),
                              );
                            },
                          )
                        : GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: results.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: landscapeColumns,
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              childAspectRatio: 1.12,
                            ),
                            itemBuilder: (context, index) {
                              final movie = results[index];
                              return LandscapeMovieCard(
                                movie: movie,
                                lightSurface: true,
                                onTap: () =>
                                    context.push('/movie/${movie.id}'),
                              );
                            },
                          ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
  }
}

class _LightPillChip extends StatelessWidget {
  const _LightPillChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.activeColor,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (activeColor ?? AppColors.primaryAccent)
        : Colors.white;
    final fg = selected ? Colors.white : const Color(0xFF475569);
    final border = selected
        ? (activeColor ?? AppColors.primaryAccent)
        : const Color(0xFFE2E8F0);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
