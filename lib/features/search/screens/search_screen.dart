import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/user_activity_provider.dart';

/// Full-featured Search & Discovery interface supporting Indian-Hausa titles,
/// translation studios (Algaita, Sultan, Mega, Yusuf Zamani, Fikira), genres, and filters.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _queryController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  MovieAccessFilter _accessFilter = MovieAccessFilter.all;
  MovieSortOption _sortOption = MovieSortOption.popularity;
  bool _hasSubmitted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _queryController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _applyQuery(String query) {
    _queryController.text = query;
    _queryController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    context.read<UserActivityProvider>().addRecentSearch(query);
    setState(() => _hasSubmitted = true);
    _focusNode.unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final movies = context.watch<MovieProvider>();
    final activity = context.watch<UserActivityProvider>();
    final query = _queryController.text.trim();
    final suggestions = !_hasSubmitted && query.isNotEmpty
        ? movies.getSearchSuggestions(query)
        : const <String>[];

    final results = movies.searchMovies(
      query: query,
      accessFilter: _accessFilter,
      sortOption: _sortOption,
    );

    final width = MediaQuery.of(context).size.width;
    final gridCols = width >= 900
        ? 5
        : width >= 640
            ? 4
            : width >= 430
                ? 3
                : 2;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 14),
          child: TextField(
            controller: _queryController,
            focusNode: _focusNode,
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() => _hasSubmitted = false),
            onSubmitted: (val) {
              if (val.trim().isNotEmpty) {
                activity.addRecentSearch(val.trim());
                setState(() => _hasSubmitted = true);
              }
            },
            decoration: InputDecoration(
              hintText: 'Title, Algaita, Sultan, Mega, Fikira...',
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.primaryAccent,
                size: 20,
              ),
              suffixIcon: query.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.close_rounded, size: 18),
                      onPressed: () {
                        _queryController.clear();
                        setState(() => _hasSubmitted = false);
                      },
                    )
                  : null,
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Filters & Sort Bar (No Rating sort)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pagePadding,
                10,
                AppSpacing.pagePadding,
                6,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _MiniChip(
                            label: 'All',
                            selected: _accessFilter == MovieAccessFilter.all,
                            onTap: () => setState(
                              () => _accessFilter = MovieAccessFilter.all,
                            ),
                          ),
                          _MiniChip(
                            label: 'Free',
                            selected:
                                _accessFilter == MovieAccessFilter.freeOnly,
                            onTap: () => setState(
                              () => _accessFilter = MovieAccessFilter.freeOnly,
                            ),
                          ),
                          _MiniChip(
                            label: 'Premium',
                            selected:
                                _accessFilter == MovieAccessFilter.premiumOnly,
                            onTap: () => setState(
                              () =>
                                  _accessFilter = MovieAccessFilter.premiumOnly,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  PopupMenuButton<MovieSortOption>(
                    initialValue: _sortOption,
                    onSelected: (v) => setState(() => _sortOption = v),
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: MovieSortOption.popularity,
                        child: Text('Most Popular'),
                      ),
                      PopupMenuItem(
                        value: MovieSortOption.newest,
                        child: Text('Newest First'),
                      ),
                    ],
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outline,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.swap_vert_rounded, size: 16),
                          const SizedBox(width: 4),
                          Text(
                            _sortOption == MovieSortOption.popularity
                                ? 'Popular'
                                : 'Newest',
                            style: const TextStyle(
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
            ),

            // Live Search Suggestions
            if (suggestions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.pagePadding,
                  vertical: 4,
                ),
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    side: BorderSide(
                      color: Theme.of(context).colorScheme.outline,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: suggestions
                        .map(
                          (s) => ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.north_west_rounded,
                              size: 16,
                              color: AppColors.secondaryText,
                            ),
                            title: Text(s),
                            onTap: () => _applyQuery(s),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),

            // Body: Discovery view when query empty OR Responsive Results Grid
            Expanded(
              child: query.isEmpty &&
                      _accessFilter == MovieAccessFilter.all &&
                      !_hasSubmitted
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.pagePadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (activity.recentSearches.isNotEmpty) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Recent Searches',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                TextButton(
                                  onPressed: activity.clearRecentSearches,
                                  child: const Text(
                                    'Clear All',
                                    style: TextStyle(
                                      color: AppColors.primaryAccent,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: activity.recentSearches
                                  .map(
                                    (term) => _CompactSearchTag(
                                      label: term,
                                      onTap: () => _applyQuery(term),
                                      onDelete: () =>
                                          activity.removeRecentSearch(term),
                                    ),
                                  )
                                  .toList(),
                            ),
                            const SizedBox(height: 18),
                          ],
                          Text(
                            'Translation Studios',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: movies.translators
                                .map(
                                  (studio) => _CompactSearchTag(
                                    label: 'Fassarar $studio',
                                    icon: Icons.translate_rounded,
                                    iconColor: AppColors.secondaryAccent,
                                    onTap: () => _applyQuery(studio),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Trending Searches',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: movies.trendingSearches
                                .map(
                                  (term) => _CompactSearchTag(
                                    label: term,
                                    icon: Icons.trending_up_rounded,
                                    iconColor: AppColors.primaryAccent,
                                    onTap: () => _applyQuery(term),
                                  ),
                                )
                                .toList(),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'Popular Genres',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: movies.allGenres
                                .map(
                                  (g) => _CompactSearchTag(
                                    label: g,
                                    onTap: () => _applyQuery(g),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                      ),
                    )
                  : results.isEmpty
                      ? EmptyStateWidget(
                          icon: Icons.search_off_rounded,
                          title: 'No Movies Matched "$query"',
                          subtitle:
                              'Try searching by title (Dan Tawaye, Magauci, Danfara), translator (Algaita, Sultan, Mega, Fikira), or genre.',
                          actionLabel: 'Reset Search',
                          onAction: () {
                            _queryController.clear();
                            setState(() {
                              _accessFilter = MovieAccessFilter.all;
                              _hasSubmitted = false;
                            });
                          },
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.all(AppSpacing.pagePadding),
                          itemCount: results.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: gridCols,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 14,
                            childAspectRatio: 0.56,
                          ),
                          itemBuilder: (context, index) {
                            final m = results[index];
                            return MoviePosterCard(
                              movie: m,
                              width: double.infinity,
                              height: null,
                              showGenre: true,
                              onTap: () => context.push('/movie/${m.id}'),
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

class _MiniChip extends StatelessWidget {
  const _MiniChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryAccent
                : theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? AppColors.primaryAccent
                  : theme.colorScheme.outline,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : theme.colorScheme.onSurface,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _CompactSearchTag extends StatelessWidget {
  const _CompactSearchTag({
    required this.label,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.onDelete,
  });

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color? iconColor;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: iconColor ?? theme.colorScheme.onSurface,
              ),
              const SizedBox(width: 4.5),
            ],
            Text(
              label,
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onDelete,
                child: Icon(
                  Icons.close_rounded,
                  size: 13,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
