import 'dart:async';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/light_pattern_background.dart';
import '../../../core/widgets/movie_card.dart';
import '../../../core/widgets/movie_image.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/share_sheet.dart';
import '../../../models/movie.dart';
import '../../../providers/app_state_provider.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/movie_provider.dart';
import '../../../providers/subscription_provider.dart';
import '../../../providers/user_activity_provider.dart';
import '../../../services/api_client.dart';
import '../../../services/native_bridge_service.dart';
import '../../../services/storage_service.dart';
import '../../../services/stream_service.dart';

/// YouTube-inspired Movie & Series Details screen that starts playing the content immediately
/// at the top with full playback controls, Share & Copy Link actions, expandable metadata panel,
/// Series Episode Playlist selector, and More Like This recommendations.
class MovieDetailsScreen extends StatefulWidget {
  const MovieDetailsScreen({
    super.key,
    required this.movieId,
  });

  final String movieId;

  @override
  State<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends State<MovieDetailsScreen> {
  VideoPlayerController? _videoController;
  WebViewController? _youTubeController;

  bool _isYouTubeMode = false;
  bool _isInitializing = true;
  String? _playerError;
  bool _showControls = true;
  bool _isFullscreen = false;
  bool _isMuted = false;
  double _volume = 1.0;
  double _playbackSpeed = 1.0;
  String _selectedQuality = '1080p Full HD';
  String _selectedSubtitle = 'Off';
  bool _isScrubbing = false;
  double _scrubValue = 0.0;

  bool _showMoreDetails = false;

  Timer? _hideControlsTimer;
  Timer? _progressSaveTimer;
  Movie? _activeMovie;
  Episode? _selectedEpisode;

  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initPlaybackIfAllowed());
  }

  @override
  void didUpdateWidget(covariant MovieDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.movieId != widget.movieId) {
      _disposePlayers();
      setState(() {
        _showMoreDetails = false;
        _selectedEpisode = null;
        _isInitializing = true;
        _playerError = null;
      });
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _initPlaybackIfAllowed());
    }
  }

  Future<void> _initPlaybackIfAllowed() async {
    if (!mounted) return;
    final movie = context.read<MovieProvider>().getById(widget.movieId);
    if (movie == null) {
      setState(() => _isInitializing = false);
      return;
    }

    _activeMovie = movie;
    if (movie.isSeries) {
      _selectedEpisode ??= movie.episodes!.first;
    }

    _selectedQuality =
        movie.qualityOptions.isNotEmpty ? movie.qualityOptions.last : '1080p';

    final auth = context.read<AuthProvider>();
    final sub = context.read<SubscriptionProvider>();
    final hasAccess = !(movie.isPremium && !auth.isAuthenticated) &&
        sub.canWatchMovie(isMoviePremium: movie.isPremium);

    if (!hasAccess) {
      setState(() {
        _isInitializing = false;
        _playerError = null;
      });
      return;
    }

    final targetUrl = _selectedEpisode?.videoUrl ?? movie.videoUrl;
    final targetYouTubeId = _selectedEpisode?.youtubeVideoId ?? movie.youtubeVideoId;

    if (targetYouTubeId != null) {
      await _initYouTubePlayer(movie, targetYouTubeId);
    } else {
      await _initDirectVideoPlayer(movie, targetUrl);
    }
  }

  Future<void> _initYouTubePlayer(Movie movie, String videoId) async {
    setState(() {
      _isYouTubeMode = true;
      _isInitializing = true;
      _playerError = null;
    });

    if (mounted) {
      final totalSec = (_selectedEpisode?.durationMinutes ?? movie.durationMinutes) * 60;
      final existing =
          context.read<UserActivityProvider>().getWatchProgress(movie.id);
      context.read<UserActivityProvider>().updateWatchProgress(
            movieId: movie.id,
            watchedSeconds: (existing?.watchedSeconds ?? 120).clamp(60, totalSec),
            totalSeconds: totalSec > 0 ? totalSec : 5200,
          );
    }

    try {
      final webController = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (_) {
              if (mounted) setState(() => _isInitializing = false);
            },
            onWebResourceError: (err) {
              if (err.isForMainFrame == true && mounted) {
                setState(() {
                  _isInitializing = false;
                  _playerError = 'Unable to load stream. Tap Retry.';
                });
              }
            },
          ),
        );

      final platformController = webController.platform;
      if (platformController is AndroidWebViewController) {
        await platformController.setMediaPlaybackRequiresUserGesture(false);
      }

      final embedHtml = '''
<!DOCTYPE html>
<html>
  <head>
    <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
    <style>
      html, body {
        margin: 0;
        padding: 0;
        width: 100%;
        height: 100%;
        background-color: #000000;
        overflow: hidden;
      }
      iframe {
        position: absolute;
        top: 0;
        left: 0;
        width: 100%;
        height: 100%;
        border: 0;
      }
    </style>
  </head>
  <body>
    <iframe
      src="https://www.youtube.com/embed/$videoId?autoplay=1&playsinline=1&rel=0&modestbranding=1&fs=1"
      title="${movie.title}"
      allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share; fullscreen"
      referrerpolicy="strict-origin-when-cross-origin"
      allowfullscreen>
    </iframe>
  </body>
</html>
''';

      await webController.loadHtmlString(
        embedHtml,
        baseUrl: 'https://www.youtube.com',
      );

      if (mounted) {
        setState(() {
          _youTubeController = webController;
          _isInitializing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _youTubeController = null;
          _isInitializing = false;
        });
      }
    }
  }

  Future<void> _initDirectVideoPlayer(Movie movie, String targetUrl) async {
    setState(() {
      _isYouTubeMode = false;
      _isInitializing = true;
      _playerError = null;
    });

    try {
      await _videoController?.dispose();
      _videoController = null;

      final activity = context.read<UserActivityProvider>();
      final storage = context.read<StorageService>();
      final token = storage.sanctumToken;
      final localPath = activity.getDownloadedFilePath(movie.id);

      final Map<String, String> headers = {
        'User-Agent':
            'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',
        'X-Device-Id': storage.deviceId,
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };

      String resolvedUrl = targetUrl;
      if (targetUrl.contains('/stream/') || targetUrl.endsWith('/stream')) {
        final streamService = StreamService(apiClient: context.read<ApiClient>());
        final authData = await streamService.authorizeStream(movie.id);
        if (authData != null && authData['stream_url'] != null) {
          resolvedUrl = authData['stream_url'].toString();
        }
      }

      final isHls = resolvedUrl.contains('.m3u8') || resolvedUrl.contains('/hls/');

      VideoPlayerController controller;
      if (localPath != null && File(localPath).existsSync()) {
        controller = VideoPlayerController.file(File(localPath));
      } else {
        controller = VideoPlayerController.networkUrl(
          Uri.parse(resolvedUrl),
          formatHint: isHls ? VideoFormat.hls : null,
          httpHeaders: headers,
        );
      }

      _videoController = controller;

      try {
        await controller.initialize();
      } catch (e) {
        debugPrint('Movie Details Video Controller Error: $e');
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _playerError = 'Player Error: $e';
          });
        }
        return;
      }

      if (mounted) {
        final saved =
            context.read<UserActivityProvider>().getWatchProgress(movie.id);
        if (saved != null &&
            saved.watchedSeconds > 5 &&
            _videoController!.value.duration.inSeconds > 15) {
          final targetSeconds = saved.watchedSeconds
              .clamp(0, _videoController!.value.duration.inSeconds - 5);
          await _videoController!.seekTo(Duration(seconds: targetSeconds));
        }
      }

      await _videoController!.setVolume(_volume);
      await _videoController!.setPlaybackSpeed(_playbackSpeed);
      await _videoController!.play();

      _videoController!.addListener(_onPlayerTick);

      _progressSaveTimer?.cancel();
      _progressSaveTimer = Timer.periodic(
        const Duration(seconds: 4),
        (_) => _persistWatchProgress(),
      );

      if (mounted) {
        setState(() => _isInitializing = false);
        _restartHideTimer();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _playerError = 'Stream network issue. Tap Retry.';
        });
      }
    }
  }

  void _onPlayerTick() {
    if (mounted) setState(() {});
  }

  void _persistWatchProgress() {
    final c = _videoController;
    final m = _activeMovie;
    if (!mounted || c == null || m == null || !c.value.isInitialized) return;
    final pos = c.value.position.inSeconds;
    final total = c.value.duration.inSeconds;
    if (total > 0 && pos > 0) {
      context.read<UserActivityProvider>().updateWatchProgress(
            movieId: m.id,
            watchedSeconds: pos,
            totalSeconds: total,
          );
    }
  }

  void _restartHideTimer() {
    _hideControlsTimer?.cancel();
    if (_videoController?.value.isPlaying == true) {
      _hideControlsTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _showControls = false);
      });
    }
  }

  void _toggleControls() {
    setState(() => _showControls = !_showControls);
    if (_showControls) _restartHideTimer();
  }

  Future<void> _togglePlayPause() async {
    final c = _videoController;
    if (c == null || !c.value.isInitialized) return;
    if (c.value.isPlaying) {
      await c.pause();
      _hideControlsTimer?.cancel();
    } else {
      await c.play();
      _restartHideTimer();
    }
    if (mounted) setState(() {});
  }

  Future<void> _seekRelative(int seconds) async {
    final c = _videoController;
    if (c == null || !c.value.isInitialized) return;
    final current = c.value.position;
    final total = c.value.duration;
    var next = current + Duration(seconds: seconds);
    if (next < Duration.zero) next = Duration.zero;
    if (next > total) next = total;
    await c.seekTo(next);
    _restartHideTimer();
  }

  Future<void> _toggleFullscreen() async {
    _isFullscreen = !_isFullscreen;
    if (_isFullscreen) {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      await _restorePortraitSystemUi();
    }
    if (mounted) setState(() {});
  }

  Future<void> _restorePortraitSystemUi() async {
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  void _showSpeedSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Playback Speed',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ..._speedOptions.map(
              (speed) => ListTile(
                title: Text(speed == 1.0 ? '1.0x (Normal)' : '${speed}x'),
                trailing: _playbackSpeed == speed
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primaryAccent,
                      )
                    : null,
                onTap: () {
                  setState(() => _playbackSpeed = speed);
                  _videoController?.setPlaybackSpeed(speed);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQualitySheet(Movie movie) {
    final options = movie.qualityOptions;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Stream Quality',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ...options.map(
              (q) => ListTile(
                title: Text(q),
                trailing: _selectedQuality == q
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primaryAccent,
                      )
                    : null,
                onTap: () {
                  setState(() => _selectedQuality = q);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubtitlesSheet(Movie movie) {
    final options = ['Off', ...movie.subtitles];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Text(
                'Subtitles',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ...options.map(
              (sub) => ListTile(
                title: Text(sub),
                trailing: _selectedSubtitle == sub
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primaryAccent,
                      )
                    : null,
                onTap: () {
                  setState(() => _selectedSubtitle = sub);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _selectEpisode(Episode ep) {
    if (_selectedEpisode?.id == ep.id) return;
    _disposePlayers();
    setState(() {
      _selectedEpisode = ep;
      _isInitializing = true;
      _playerError = null;
    });
    _initPlaybackIfAllowed();
  }

  void _disposePlayers() {
    _persistWatchProgress();
    _hideControlsTimer?.cancel();
    _progressSaveTimer?.cancel();
    _videoController?.removeListener(_onPlayerTick);
    _videoController?.dispose();
    _videoController = null;
    _youTubeController = null;
  }

  @override
  void dispose() {
    _disposePlayers();
    _restorePortraitSystemUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final movieProvider = context.watch<MovieProvider>();
    final movie = movieProvider.getById(widget.movieId);

    if (movie == null) {
      return Scaffold(
        appBar: AppBar(),
        body: EmptyStateWidget(
          icon: Icons.movie_outlined,
          title: 'Movie Not Found',
          subtitle: 'This title may have been removed from the catalog.',
          actionLabel: 'Back to Home',
          onAction: () => context.go('/main'),
        ),
      );
    }

    final activity = context.watch<UserActivityProvider>();
    final subProvider = context.watch<SubscriptionProvider>();
    final auth = context.watch<AuthProvider>();

    final isFav = activity.isFavourite(movie.id);
    final isDownloaded = activity.isDownloaded(movie.id);
    final recommendations = movieProvider.moreLikeThis(movie);

    final isGuestPremium = movie.isPremium && !auth.isAuthenticated;
    final hasAccess = !isGuestPremium &&
        subProvider.canWatchMovie(isMoviePremium: movie.isPremium);

    final theme = Theme.of(context);
    final fullScreenViewport = _isFullscreen;

    final playerViewport = AspectRatio(
      aspectRatio: fullScreenViewport
          ? MediaQuery.of(context).size.aspectRatio
          : 16 / 9,
      child: Container(
        color: Colors.black,
        child: hasAccess
            ? (_isYouTubeMode
                ? _buildYouTubeViewport(movie, fullScreenViewport)
                : _buildDirectVideoViewport(
                    movie,
                    fullScreenViewport,
                  ))
            : _buildLockedViewport(
                context,
                movie,
                isGuestPremium: isGuestPremium,
              ),
      ),
    );

    return Scaffold(
      backgroundColor: fullScreenViewport ? Colors.black : null,
      body: LightPatternBackground(
        showAccentRings: false,
        child: SafeArea(
          top: !fullScreenViewport,
          bottom: false,
          child: Column(
            children: [
              // 1. Pinned Top Video Player (Plays straight away on open!)
              if (fullScreenViewport)
                Expanded(child: playerViewport)
              else
                playerViewport,

              // 2. Details & Playlist Body below the Player
              if (!fullScreenViewport)
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.pagePadding,
                      12,
                      AppSpacing.pagePadding,
                      36,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Movie Title + Badges + Metadata Row with "...more" on the right
                        GestureDetector(
                          onTap: () => setState(
                            () => _showMoreDetails = !_showMoreDetails,
                          ),
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (movie.isSeries) ...[
                                    const SeriesBadge(large: true),
                                    const SizedBox(width: 8),
                                  ],
                                  Expanded(
                                    child: Text(
                                      movie.title,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleLarge?.copyWith(
                                        fontSize: 18.5,
                                        fontWeight: FontWeight.w900,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (movie.isSeries && _selectedEpisode != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  'Now Playing: ${_selectedEpisode!.episodeCode} • ${_selectedEpisode!.title}',
                                  style: const TextStyle(
                                    color: AppColors.primaryAccent,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 5),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${movie.releaseYear}  •  ${movie.isSeries ? '${movie.totalEpisodes} Episodes' : AppFormatters.movieDuration(movie.durationMinutes)}  •  ${movie.fassararLabel}  •  ${movie.isPremium ? 'Premium' : 'Free'}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.bodySmall?.copyWith(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _showMoreDetails ? 'less' : '...more',
                                    key: const Key('details_more_toggle'),
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        // Expandable Movie Details Metadata (revealed when "...more" is tapped)
                        AnimatedCrossFade(
                          duration: const Duration(milliseconds: 220),
                          crossFadeState: _showMoreDetails
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          firstChild: const SizedBox.shrink(),
                          secondChild: Container(
                            key: const Key('details_expanded_panel'),
                            margin: const EdgeInsets.only(top: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surface,
                              borderRadius: BorderRadius.circular(
                                AppSpacing.radiusLg,
                              ),
                              border:
                                  Border.all(color: theme.colorScheme.outline),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        movie.isSeries ? 'Series Synopsis & Details' : 'Movie Details',
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      onTap: () => setState(
                                        () => _showMoreDetails = false,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 18,
                                          color: theme.colorScheme.onSurface
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  movie.description,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    height: 1.45,
                                  ),
                                ),
                                const Divider(height: 16),
                                _DetailInfoRow(
                                  icon: Icons.translate_rounded,
                                  label: 'Translator',
                                  value:
                                      '${movie.fassararLabel} (${movie.translator})',
                                  valueColor:
                                      theme.brightness == Brightness.dark
                                          ? AppColors.secondaryAccent
                                          : const Color(0xFFB45309),
                                ),
                                const Divider(height: 16),
                                _DetailInfoRow(
                                  icon: Icons.language_rounded,
                                  label: 'Audio',
                                  value: movie.language,
                                ),
                                const Divider(height: 16),
                                _DetailInfoRow(
                                  icon: Icons.subtitles_outlined,
                                  label: 'Subtitles',
                                  value: movie.subtitles.join(', '),
                                ),
                                const Divider(height: 16),
                                _DetailInfoRow(
                                  icon: Icons.high_quality_outlined,
                                  label: 'Quality',
                                  value: movie.qualityOptions.join(' • '),
                                ),
                                const Divider(height: 16),
                                _DetailInfoRow(
                                  icon: Icons.verified_outlined,
                                  label: 'Access',
                                  value: movie.isPremium
                                      ? 'INDIYAFLIX Subscription'
                                      : 'Free to Watch',
                                  valueColor: movie.isPremium
                                      ? (theme.brightness == Brightness.dark
                                          ? AppColors.secondaryAccent
                                          : const Color(0xFFB45309))
                                      : const Color(0xFF15803D),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Action & Player Controls Pill Row
                        SizedBox(
                          height: 31,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              _ActionPill(
                                icon: Icons.share_outlined,
                                label: 'Share',
                                onTap: () => showMovieShareSheet(context, movie),
                              ),
                              _ActionPill(
                                icon: isFav
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_add_outlined,
                                label: isFav ? 'Saved' : 'Watchlist',
                                active: isFav,
                                activeColor: AppColors.primaryAccent,
                                onTap: () {
                                  activity.toggleFavourite(movie.id);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        isFav
                                            ? 'Removed from Watchlist'
                                            : 'Added to Watchlist',
                                      ),
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                              _ActionPill(
                                icon: activity.isDownloading(movie.id)
                                    ? Icons.downloading_rounded
                                    : (isDownloaded
                                        ? Icons.download_done_rounded
                                        : Icons.download_outlined),
                                label: activity.isDownloading(movie.id)
                                    ? 'Downloading ${(activity.getDownloadProgress(movie.id) * 100).round()}%'
                                    : (isDownloaded ? 'Downloaded' : 'Download'),
                                active: isDownloaded || activity.isDownloading(movie.id),
                                activeColor: AppColors.success,
                                onTap: () {
                                  if (isDownloaded) {
                                    context.push('/downloads');
                                  } else if (!activity.isDownloading(movie.id)) {
                                    activity.toggleDownload(movie);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Started downloading "${movie.title}" on phone...',
                                        ),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );
                                  }
                                },
                              ),
                              if (hasAccess) ...[
                                _ActionPill(
                                  icon: Icons.fullscreen_rounded,
                                  label: 'Fullscreen',
                                  onTap: _toggleFullscreen,
                                ),
                                if (!_isYouTubeMode) ...[
                                  _ActionPill(
                                    icon: Icons.hd_outlined,
                                    label: _selectedQuality.split(' ').first,
                                    onTap: () => _showQualitySheet(movie),
                                  ),
                                  _ActionPill(
                                    icon: Icons.speed_rounded,
                                    label: '${_playbackSpeed}x',
                                    onTap: _showSpeedSheet,
                                  ),
                                  _ActionPill(
                                    icon: Icons.subtitles_outlined,
                                    label: _selectedSubtitle == 'Off'
                                        ? 'CC'
                                        : _selectedSubtitle,
                                    onTap: () => _showSubtitlesSheet(movie),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),

                        // Series Episode Playlist Section (if it's a series!)
                        if (movie.isSeries)
                          _SeriesPlaylistSection(
                            movie: movie,
                            selectedEpisode: _selectedEpisode,
                            onEpisodeSelected: _selectEpisode,
                          ),

                        const SizedBox(height: 22),

                        // More Like This Recommendations
                        SectionHeader(
                          title: 'More Like This',
                          subtitle:
                              'More ${movie.fassararLabel} & similar Indian-Hausa hits',
                          padding: EdgeInsets.zero,
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          height: 274,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: recommendations.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(width: 12),
                            itemBuilder: (ctx, idx) {
                              final item = recommendations[idx];
                              return MoviePosterCard(
                                movie: item,
                                onTap: () => context.push('/movie/${item.id}'),
                              );
                            },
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

  Widget _buildDirectVideoViewport(Movie movie, bool isFullscreen) {
    final c = _videoController;
    final initialized = c != null && c.value.isInitialized;
    final isPlaying = initialized && c.value.isPlaying;
    final isBuffering = initialized && c.value.isBuffering;
    final position = initialized ? c.value.position : Duration.zero;
    final duration =
        initialized ? c.value.duration : const Duration(seconds: 1);
    final totalMs = duration.inMilliseconds.clamp(1, 1 << 31);
    final currentMs = position.inMilliseconds.clamp(0, totalMs);

    return GestureDetector(
      onTap: _toggleControls,
      child: Container(
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (initialized)
              Center(
                child: AspectRatio(
                  aspectRatio:
                      c.value.aspectRatio > 0 ? c.value.aspectRatio : 16 / 9,
                  child: VideoPlayer(c),
                ),
              )
            else
              Opacity(
                opacity: 0.45,
                child: MovieArtworkImage(
                  imageUrl: _selectedEpisode?.thumbnailUrl ?? movie.backdropUrl,
                  title: movie.title,
                  accentColors: movie.accentColors,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),

            if (initialized && _selectedSubtitle != 'Off')
              Positioned(
                bottom: _showControls ? 72 : 20,
                left: 24,
                right: 24,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '[$_selectedSubtitle Captions Active] — Streaming ${movie.title}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),

            if (_isInitializing || isBuffering)
              const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    color: AppColors.primaryAccent,
                    strokeWidth: 3,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Loading HD Stream...',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),

            if (_playerError != null)
              Container(
                color: Colors.black87,
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.wifi_off_rounded,
                      color: AppColors.primaryAccent,
                      size: 36,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _playerError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () => _initPlaybackIfAllowed(),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(140, 40),
                      ),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('Retry Stream'),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () {
                        final url = _selectedEpisode?.videoUrl ?? _activeMovie?.videoUrl ?? '';
                        if (url.isNotEmpty) {
                          NativeBridgeService.instance.playNativeVideo(url);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(200, 38),
                        backgroundColor: AppColors.success,
                      ),
                      icon: const Icon(Icons.play_circle_fill_rounded, size: 18),
                      label: const Text('Play in Native Player'),
                    ),
                  ],
                ),
              ),

            if (_playerError == null)
              AnimatedOpacity(
                opacity: _showControls ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 220),
                child: IgnorePointer(
                  ignoring: !_showControls,
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.72),
                          Colors.black.withValues(alpha: 0.25),
                          Colors.black.withValues(alpha: 0.82),
                        ],
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top Bar inside Player
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 19,
                                ),
                                onPressed: () {
                                  if (isFullscreen) {
                                    _toggleFullscreen();
                                  } else {
                                    context.pop();
                                  }
                                },
                              ),
                              Expanded(
                                child: Text(
                                  _selectedEpisode != null
                                      ? '${movie.title}: ${_selectedEpisode!.episodeCode}'
                                      : movie.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.open_in_full_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                                tooltip: 'In-App Player Screen',
                                onPressed: () =>
                                    context.push('/player/${movie.id}'),
                              ),
                            ],
                          ),
                        ),

                        // Center Controls
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            IconButton(
                              onPressed: () => _seekRelative(-10),
                              iconSize: 34,
                              color: Colors.white,
                              icon: const Icon(Icons.replay_10_rounded),
                            ),
                            const SizedBox(width: 24),
                            Material(
                              color: AppColors.primaryAccent,
                              shape: const CircleBorder(),
                              child: InkWell(
                                onTap: _togglePlayPause,
                                customBorder: const CircleBorder(),
                                child: SizedBox(
                                  width: 56,
                                  height: 56,
                                  child: Icon(
                                    isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 34,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 24),
                            IconButton(
                              onPressed: () => _seekRelative(10),
                              iconSize: 34,
                              color: Colors.white,
                              icon: const Icon(Icons.forward_10_rounded),
                            ),
                          ],
                        ),

                        // Bottom Scrubber
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3.5,
                                  thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 6,
                                  ),
                                  overlayShape: const RoundSliderOverlayShape(
                                    overlayRadius: 12,
                                  ),
                                  activeTrackColor: AppColors.primaryAccent,
                                  inactiveTrackColor: Colors.white24,
                                  thumbColor: AppColors.primaryAccent,
                                ),
                                child: Slider(
                                  value: (_isScrubbing
                                          ? _scrubValue
                                          : currentMs.toDouble())
                                      .clamp(0.0, totalMs.toDouble()),
                                  min: 0,
                                  max: totalMs.toDouble(),
                                  onChangeStart: (v) {
                                    setState(() {
                                      _isScrubbing = true;
                                      _scrubValue = v;
                                    });
                                    _hideControlsTimer?.cancel();
                                  },
                                  onChanged: (v) {
                                    setState(() {
                                      _scrubValue = v;
                                    });
                                  },
                                  onChangeEnd: (v) {
                                    setState(() {
                                      _isScrubbing = false;
                                    });
                                    c?.seekTo(
                                      Duration(milliseconds: v.round()),
                                    );
                                    _restartHideTimer();
                                  },
                                ),
                              ),
                              Row(
                                children: [
                                  Text(
                                    '${AppFormatters.durationFromSeconds(position.inSeconds)} / ${AppFormatters.durationFromSeconds(duration.inSeconds)}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    onPressed: _toggleFullscreen,
                                    visualDensity: VisualDensity.compact,
                                    icon: Icon(
                                      isFullscreen
                                          ? Icons.fullscreen_exit_rounded
                                          : Icons.fullscreen_rounded,
                                      color: Colors.white,
                                      size: 22,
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
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildYouTubeViewport(Movie movie, bool isFullscreen) {
    final controller = _youTubeController;

    return Stack(
      alignment: Alignment.center,
      children: [
        if (controller != null)
          WebViewWidget(controller: controller)
        else
          MovieArtworkImage(
            imageUrl: _selectedEpisode?.thumbnailUrl ?? movie.backdropUrl,
            title: movie.title,
            accentColors: movie.accentColors,
            width: double.infinity,
            height: double.infinity,
          ),

        if (_isInitializing)
          const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                color: AppColors.primaryAccent,
                strokeWidth: 3,
              ),
              SizedBox(height: 10),
              Text(
                'Loading YouTube HD Stream...',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),

        if (_playerError != null)
          Container(
            color: Colors.black87,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            alignment: Alignment.center,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.wifi_off_rounded,
                    color: AppColors.primaryAccent,
                    size: 30,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _playerError!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () => _initPlaybackIfAllowed(),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(120, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Retry Stream', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),

        // Back button overlay for YouTube Viewport
        Positioned(
          top: 6,
          left: 6,
          child: SafeArea(
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                onPressed: () {
                  if (isFullscreen) {
                    _toggleFullscreen();
                  } else {
                    context.pop();
                  }
                },
              ),
            ),
          ),
        ),

        // Fullscreen Toggle overlay
        Positioned(
          top: 6,
          right: 6,
          child: SafeArea(
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: IconButton(
                icon: Icon(
                  isFullscreen
                      ? Icons.fullscreen_exit_rounded
                      : Icons.fullscreen_rounded,
                  color: Colors.white,
                  size: 22,
                ),
                onPressed: _toggleFullscreen,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLockedViewport(
    BuildContext context,
    Movie movie, {
    required bool isGuestPremium,
  }) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MovieArtworkImage(
          imageUrl: movie.backdropUrl,
          title: movie.title,
          accentColors: movie.accentColors,
        ),
        Container(
          color: Colors.black.withValues(alpha: 0.84),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          alignment: Alignment.center,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryAccentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lock_rounded,
                    color: AppColors.secondaryAccent,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isGuestPremium
                      ? 'Phone Sign-In Required'
                      : 'INDIYAFLIX Premium Required',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  isGuestPremium
                      ? 'Sign in with your phone number to watch "${movie.title}".'
                      : 'Subscribe to INDIYAFLIX Premium to watch "${movie.title}".',
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    if (isGuestPremium) {
                      context.push(
                        '/login',
                        extra:
                            'Sign in with your phone number to watch "${movie.title}".',
                      );
                    } else {
                      context.push('/my-subscription');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                  ),
                  icon: Icon(
                    isGuestPremium
                        ? Icons.phone_android_rounded
                        : Icons.workspace_premium_rounded,
                    size: 15,
                  ),
                  label: Text(
                    isGuestPremium ? 'Sign In with Phone' : 'Upgrade to Premium',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          top: 6,
          left: 6,
          child: SafeArea(
            child: Material(
              color: Colors.black.withValues(alpha: 0.55),
              shape: const CircleBorder(),
              child: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                onPressed: () => context.pop(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DetailInfoRow extends StatelessWidget {
  const _DetailInfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
          color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _ActionPill extends StatelessWidget {
  const _ActionPill({
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.activeColor,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool active;
  final Color? activeColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = active
        ? (activeColor ?? AppColors.primaryAccent).withValues(alpha: 0.15)
        : theme.colorScheme.surfaceContainerHighest;
    final fg = active
        ? (activeColor ?? AppColors.primaryAccent)
        : theme.colorScheme.onSurface;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
              border: Border.all(
                color: active
                    ? (activeColor ?? AppColors.primaryAccent)
                    : theme.colorScheme.outline.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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

/// Dedicated Series Playlist Section showing list of episodes with thumbnails & play indicators.
class _SeriesPlaylistSection extends StatelessWidget {
  const _SeriesPlaylistSection({
    required this.movie,
    required this.selectedEpisode,
    required this.onEpisodeSelected,
  });

  final Movie movie;
  final Episode? selectedEpisode;
  final ValueChanged<Episode> onEpisodeSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final episodes = movie.episodes ?? [];
    if (episodes.isEmpty) return const SizedBox.shrink();

    final activeEpisode = selectedEpisode ?? episodes.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: theme.colorScheme.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.playlist_play_rounded,
                      color: AppColors.primaryAccent,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Episodes & Playlist',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'Season 1 • ${episodes.length} Episodes available',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primaryAccent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: AppColors.primaryAccent.withValues(alpha: 0.3)),
                    ),
                    child: const Text(
                      'Season 1',
                      style: TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 10),
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: episodes.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, index) {
                  final ep = episodes[index];
                  final isSelected = activeEpisode.id == ep.id;

                  return InkWell(
                    onTap: () => onEpisodeSelected(ep),
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryAccent.withValues(alpha: 0.08)
                            : theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.5),
                        borderRadius:
                            BorderRadius.circular(AppSpacing.radiusMd),
                        border: Border.all(
                          color: isSelected
                              ? AppColors.primaryAccent
                              : theme.colorScheme.outline.withValues(alpha: 0.5),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: SizedBox(
                                  width: 80,
                                  height: 54,
                                  child: MovieArtworkImage(
                                    imageUrl:
                                        ep.thumbnailUrl ?? movie.posterUrl,
                                    title: ep.title,
                                    accentColors: movie.accentColors,
                                  ),
                                ),
                              ),
                              Container(
                                width: 80,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(
                                      alpha: isSelected ? 0.3 : 0.45),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              Icon(
                                isSelected
                                    ? Icons.graphic_eq_rounded
                                    : Icons.play_circle_fill_rounded,
                                color: isSelected
                                    ? AppColors.primaryAccent
                                    : Colors.white,
                                size: 26,
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? AppColors.primaryAccent
                                            : Colors.white24,
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        ep.episodeCode,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      ep.durationLabel,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(fontSize: 11),
                                    ),
                                    if (isSelected) ...[
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.primaryAccent,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                        ),
                                        child: const Text(
                                          'PLAYING',
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ep.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.w700,
                                    color: isSelected
                                        ? AppColors.primaryAccent
                                        : null,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  ep.description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: AppColors.secondaryText,
                                    fontSize: 11.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
