import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/ad_placement_widget.dart';
import '../../../core/widgets/indiyaflix_logo.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../core/widgets/section_header.dart';
import '../../../models/ad_config.dart';
import '../../../models/movie.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/notification_provider.dart';
import '../../../providers/user_activity_provider.dart';

/// Main INDIYAFLIX Home screen starting directly with clean text category tabs
/// (All Movies, Free Movies, Algaita, Sultan, Mega, Yusuf Zamani, Fikira, genres)
/// followed by curated Indian-Hausa collections.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  String _selectedTab = 'All Movies';

  static const List<({String label, String collectionKey})> _tabs = [
    (label: 'All Movies', collectionKey: 'All Movies'),
    (label: 'Free Movies', collectionKey: 'Free Movies'),
    (label: 'Algaita', collectionKey: 'Algaita'),
    (label: 'Sultan', collectionKey: 'Sultan'),
    (label: 'Mega', collectionKey: 'Mega'),
    (label: 'Yusuf Zamani', collectionKey: 'Yusuf Zamani'),
    (label: 'Fikira', collectionKey: 'Fikira'),
    (label: 'Action', collectionKey: 'Action & Adventure'),
    (label: 'Romance', collectionKey: 'Romance'),
    (label: 'Comedy', collectionKey: 'Comedy'),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _openMovie(Movie movie) => context.push('/movie/${movie.id}');

  Future<void> _playMovie(Movie movie) async {
    final auth = context.read<AuthProvider>();
    // Free movies play immediately even without login; Premium movies require login first.
    if (movie.isPremium && !auth.isAuthenticated) {
      final signedIn = await context.push<bool>(
        '/login',
        extra:
            'Sign in to watch "${movie.title}" and other Premium Indian-Hausa releases.',
      );
      if (signedIn != true || !mounted) return;
    }
    if (mounted) {
      context.push('/player/${movie.id}');
    }
  }

  void _openCategory(String title) =>
      context.push('/category/${Uri.encodeComponent(title)}');

  @override
  Widget build(BuildContext context) {
    final movies = context.watch<MovieProvider>();
    final activity = context.watch<UserActivityProvider>();
    final auth = context.watch<AuthProvider>();
    final notifications = context.watch<NotificationProvider>();
    final continueItems = activity.continueWatching;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final activeTabDef = _tabs.firstWhere(
      (t) => t.label == _selectedTab,
      orElse: () => _tabs.first,
    );
    final rawFiltered = movies.byCollectionTitle(activeTabDef.collectionKey);
    final filteredMovies = (_selectedTab == 'All Movies' || rawFiltered.isEmpty)
        ? movies.allMovies
        : rawFiltered;

    final width = MediaQuery.of(context).size.width;
    final gridCols = width >= 900
        ? 5
        : width >= 640
            ? 4
            : width >= 430
                ? 3
                : 2;

    return Scaffold(
      body: LightPatternBackground(
        showAccentRings: false,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              // Clean Top Navigation Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.pagePadding,
                  10,
                  AppSpacing.pagePadding,
                  8,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: IndiyaflixLogo(size: 21),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _TopIconButton(
                      icon: Icons.search_rounded,
                      tooltip: 'Search',
                      onTap: () => context.push('/search'),
                    ),
                    const SizedBox(width: 8),
                    Stack(
                      clipBehavior: Clip.none,
                      children: [
                        _TopIconButton(
                          icon: Icons.notifications_none_rounded,
                          tooltip: 'Notifications',
                          onTap: () => context.push('/notifications'),
                        ),
                        if (notifications.unreadCount > 0)
                          Positioned(
                            top: -2,
                            right: -2,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: AppColors.primaryAccent,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                '${notifications.unreadCount}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () =>
                          context.read<AppStateProvider>().setTabIndex(3),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          gradient: auth.isAuthenticated
                              ? AppColors.redGradient
                              : LinearGradient(
                                  colors: isDark
                                      ? const [
                                          Color(0xFF283548),
                                          Color(0xFF18212E),
                                        ]
                                      : const [
                                          Color(0xFFFFFFFF),
                                          Color(0xFFF1F5F9),
                                        ],
                                ),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: auth.isAuthenticated
                                ? AppColors.primaryAccent
                                : theme.colorScheme.outline,
                            width: 1.2,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: auth.isAuthenticated
                            ? Text(
                                auth.currentUser?.initials ?? 'IF',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              )
                            : Icon(
                                Icons.person_outline_rounded,
                                color: theme.colorScheme.onSurface,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),

              // Subtle separator & breathing space between Top Bar and Category Tags
              Divider(
                height: 1,
                thickness: 1,
                color: theme.colorScheme.outline.withValues(alpha: 0.65),
              ),
              const SizedBox(height: 10),

              // Category Tabs Bar (Text-only tabs, no icons)
              SizedBox(
                height: 40,
                child: ListView.builder(
                  key: const Key('home_tabs_bar'),
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pagePadding,
                    vertical: 2,
                  ),
                  itemCount: _tabs.length,
                  itemBuilder: (context, index) {
                    final tab = _tabs[index];
                    return _HomeTabChip(
                      label: tab.label,
                      isActive: _selectedTab == tab.label,
                      onTap: () {
                        if (_selectedTab != tab.label) {
                          setState(() => _selectedTab = tab.label);
                          if (_scrollController.hasClients) {
                            _scrollController.jumpTo(0);
                          }
                        }
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),

              // Main Scrollable Home Content
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.primaryAccent,
                  onRefresh: movies.refreshCatalog,
                  child: CustomScrollView(
                    controller: _scrollController,
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    slivers: _selectedTab == 'All Movies'
                        ? [
                            const SliverToBoxAdapter(child: SizedBox(height: 6)),

                            // New Movie Releases (larger showcase cards than sections below)
                            _buildMovieRowSliver(
                              title: 'New Movie Releases',
                              subtitle: 'Just dropped Indian-Hausa premieres',
                              items: movies.newReleases,
                              accentColor: AppColors.primaryAccent,
                              cardWidth: 185,
                              cardHeight: 270,
                            ),

                            // Trending Now
                            _buildMovieRowSliver(
                              title: 'Trending Now',
                              subtitle: 'Most watched Indian-Hausa hits today',
                              items: movies.trendingNow,
                            ),

                            // Dynamic Backend-Controlled Home Promotional Banner
                            const SliverToBoxAdapter(
                              child: AdPlacementWidget(
                                slot: AdPlacementSlot.homePromoBanner,
                              ),
                            ),

                            // Continue Watching
                            if (continueItems.isNotEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding:
                                      const EdgeInsets.only(top: 12, bottom: 20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      SectionHeader(
                                        title: 'Continue Watching',
                                        subtitle:
                                            'Pick up right where you left off',
                                        onSeeAll: () =>
                                            context.push('/watch-history'),
                                      ),
                                      const SizedBox(height: 12),
                                      SizedBox(
                                        height: 190,
                                        child: ListView.separated(
                                          scrollDirection: Axis.horizontal,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: AppSpacing.pagePadding,
                                          ),
                                          itemCount: continueItems.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(width: 12),
                                          itemBuilder: (context, index) {
                                            final item = continueItems[index];
                                            final movie =
                                                movies.getById(item.movieId);
                                            if (movie == null) {
                                              return const SizedBox.shrink();
                                            }
                                            return ContinueWatchingCard(
                                              movie: movie,
                                              historyItem: item,
                                              onPlay: () => _playMovie(movie),
                                              onInfo: () => _openMovie(movie),
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                            // Algaita Translations
                            _buildMovieRowSliver(
                              title: 'Algaita Translations',
                              subtitle:
                                  'Fassarar Algaita • Dan Tawaye, Magauci, Sarki & more',
                              items: movies.algaitaMovies,
                              accentColor: AppColors.primaryAccent,
                            ),

                            // Sultan Translations
                            _buildMovieRowSliver(
                              title: 'Sultan Translations',
                              subtitle:
                                  'Fassarar Sultan • Danfara, Yakin Kai, Sarkin Gida & more',
                              items: movies.sultanMovies,
                              accentColor: AppColors.secondaryAccent,
                            ),

                            // Dynamic Backend-Controlled Movie Recommendation Ad
                            const SliverToBoxAdapter(
                              child: AdPlacementWidget(
                                slot: AdPlacementSlot.movieRecommendationAd,
                              ),
                            ),

                            // Mega Translations
                            _buildMovieRowSliver(
                              title: 'Mega Translations',
                              subtitle:
                                  'Fassarar Mega • Tashin Kura, Yankan Gilashi & more',
                              items: movies.megaMovies,
                              accentColor: const Color(0xFF7C3AED),
                            ),

                            // Popular Movies
                            _buildMovieRowSliver(
                              title: 'Popular Movies',
                              items: movies.popularMovies,
                            ),

                            // Recently Added
                            _buildMovieRowSliver(
                              title: 'Recently Added',
                              subtitle:
                                  'Fresh Indian-Hausa dubs added this week',
                              items: movies.recentlyAdded,
                            ),

                            // Dynamic Backend-Controlled Banner Ad Space
                            const SliverToBoxAdapter(
                              child: AdPlacementWidget(
                                slot: AdPlacementSlot.bannerAdSpace,
                              ),
                            ),

                            // Action & Adventure
                            _buildMovieRowSliver(
                              title: 'Action & Adventure',
                              items: movies.actionAndAdventure,
                            ),

                            // Romance
                            _buildMovieRowSliver(
                              title: 'Romance',
                              subtitle:
                                  'Soyayya & emotional Indian-Hausa stories',
                              items: movies.romance,
                            ),

                            // Drama
                            _buildMovieRowSliver(
                              title: 'Drama',
                              items: movies.drama,
                            ),

                            // Comedy
                            _buildMovieRowSliver(
                              title: 'Comedy',
                              items: movies.comedy,
                            ),

                            // Dynamic Promotional Card
                            const SliverToBoxAdapter(
                              child: AdPlacementWidget(
                                slot: AdPlacementSlot.promotionalCard,
                              ),
                            ),

                            // Horror & Thriller
                            _buildMovieRowSliver(
                              title: 'Horror & Thriller',
                              items: movies.horrorAndThriller,
                            ),

                            const SliverToBoxAdapter(
                              child: SizedBox(height: 100),
                            ),
                          ]
                        : [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  AppSpacing.pagePadding,
                                  8,
                                  AppSpacing.pagePadding,
                                  12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        _selectedTab,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${filteredMovies.length} movies',
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.pagePadding,
                                0,
                                AppSpacing.pagePadding,
                                100,
                              ),
                              sliver: SliverGrid(
                                delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                    final movie = filteredMovies[index];
                                    return MoviePosterCard(
                                      movie: movie,
                                      width: double.infinity,
                                      height: null,
                                      onTap: () => _openMovie(movie),
                                    );
                                  },
                                  childCount: filteredMovies.length,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: gridCols,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 14,
                                  childAspectRatio: 0.56,
                                ),
                              ),
                            ),
                          ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMovieRowSliver({
    required String title,
    String? subtitle,
    required List<Movie> items,
    Color? accentColor,
    double cardWidth = 175,
    double cardHeight = 255,
  }) {
    if (items.isEmpty) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    final rowHeight = cardHeight + 52;
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader(
              title: title,
              subtitle: subtitle,
              accentColor: accentColor ?? AppColors.primaryAccent,
              onSeeAll: () => _openCategory(title),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: rowHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                ),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final movie = items[index];
                  return MoviePosterCard(
                    movie: movie,
                    width: cardWidth,
                    height: cardHeight,
                    onTap: () => _openMovie(movie),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopIconButton extends StatelessWidget {
  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isDark ? Colors.white.withValues(alpha: 0.1) : Colors.white,
        shape: CircleBorder(
          side: BorderSide(color: theme.colorScheme.outline),
        ),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              color: theme.colorScheme.onSurface,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeTabChip extends StatelessWidget {
  const _HomeTabChip({
    required this.label,
    required this.onTap,
    this.isActive = false,
  });

  final String label;
  final VoidCallback onTap;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.primaryAccent
                : (isDark
                    ? theme.colorScheme.surfaceContainerHighest
                    : Colors.white),
            borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
            border: Border.all(
              color: isActive
                  ? AppColors.primaryAccent
                  : theme.colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.white : theme.colorScheme.onSurface,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
