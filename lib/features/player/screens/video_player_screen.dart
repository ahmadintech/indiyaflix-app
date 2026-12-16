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
import '../../../core/widgets/movie_image.dart';
import '../../../core/widgets/primary_button.dart';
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

/// Full-featured INDIYAFLIX in-app video streaming player supporting direct MP4/HLS streams,
/// embedded YouTube Indian-Hausa films, and Series Playlist Episode selection with interactive modal bottom sheets.
class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({
    super.key,
    required this.movieId,
  });

  final String movieId;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  VideoPlayerController? _controller;
  WebViewController? _youTubeController;
  bool _isYouTubeMode = false;
  bool _isInitializing = true;
  String? _errorMessage;
  bool _showControls = true;
  bool _isFullscreen = false;
  double _volume = 1.0;
  bool _isMuted = false;
  double _playbackSpeed = 1.0;
  String _selectedQuality = '1080p Full HD';
  String _selectedSubtitle = 'Off';
  bool _requiresLogin = false;
  bool _hasAccess = true;
  bool _isScrubbing = false;
  double _scrubValue = 0.0;

  Timer? _hideControlsTimer;
  Timer? _progressSaveTimer;
  Movie? _movie;
  Episode? _currentEpisode;

  static const List<double> _speedOptions = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _setupPlayer());
  }

  Future<void> _setupPlayer() async {
    final movieProvider = context.read<MovieProvider>();
    final authProvider = context.read<AuthProvider>();
    final subProvider = context.read<SubscriptionProvider>();
    final movie = movieProvider.getById(widget.movieId);

    if (movie == null) {
      setState(() {
        _isInitializing = false;
        _errorMessage = 'Movie could not be found.';
      });
      return;
    }

    _movie = movie;
    if (movie.isSeries) {
      _currentEpisode ??= movie.episodes!.first;
    }

    _selectedQuality =
        movie.qualityOptions.isNotEmpty ? movie.qualityOptions.last : '1080p';

    if (movie.isPremium && !authProvider.isAuthenticated) {
      setState(() {
        _requiresLogin = true;
        _hasAccess = false;
        _isInitializing = false;
      });
      return;
    }

    final allowed = subProvider.canWatchMovie(isMoviePremium: movie.isPremium);
    if (!allowed) {
      setState(() {
        _requiresLogin = false;
        _hasAccess = false;
        _isInitializing = false;
      });
      return;
    }

    _requiresLogin = false;
    _hasAccess = true;

    final targetYouTubeId = _currentEpisode?.youtubeVideoId ?? movie.youtubeVideoId;
    final targetVideoUrl = _currentEpisode?.videoUrl ?? movie.videoUrl;

    if (targetYouTubeId != null) {
      await _initializeYouTubePlayer(movie, targetYouTubeId);
    } else {
      await _initializeController(movie, targetVideoUrl);
    }
  }

  Future<void> _initializeYouTubePlayer(Movie movie, String videoId) async {
    setState(() {
      _isYouTubeMode = true;
      _isInitializing = true;
      _errorMessage = null;
    });

    if (mounted) {
      final totalSec = (_currentEpisode?.durationMinutes ?? movie.durationMinutes) * 60;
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
                  _errorMessage =
                      'Unable to load YouTube stream. Check your connection and tap Retry.';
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

  Future<void> _initializeController(Movie movie, String videoUrl) async {
    setState(() {
      _isYouTubeMode = false;
      _isInitializing = true;
      _errorMessage = null;
    });

    try {
      await _controller?.dispose();
      _controller = null;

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

      String targetStreamUrl = videoUrl;
      if (videoUrl.contains('/stream/') || videoUrl.endsWith('/stream')) {
        final streamService = StreamService(apiClient: context.read<ApiClient>());
        final authData = await streamService.authorizeStream(movie.id);
        if (authData != null && authData['stream_url'] != null) {
          targetStreamUrl = authData['stream_url'].toString();
        }
      }

      final isHls = targetStreamUrl.contains('.m3u8') || targetStreamUrl.contains('/hls/');

      VideoPlayerController controller;
      if (localPath != null && File(localPath).existsSync()) {
        controller = VideoPlayerController.file(File(localPath));
      } else {
        controller = VideoPlayerController.networkUrl(
          Uri.parse(targetStreamUrl),
          formatHint: isHls ? VideoFormat.hls : null,
          httpHeaders: headers,
        );
      }

      _controller = controller;

      try {
        await controller.initialize();
      } catch (e) {
        debugPrint('Video Player Initialization Error: $e');
        if (mounted) {
          setState(() {
            _isInitializing = false;
            _errorMessage = 'Player Error: $e';
          });
        }
        return;
      }

      if (mounted) {
        final saved =
            context.read<UserActivityProvider>().getWatchProgress(movie.id);
        if (saved != null &&
            saved.watchedSeconds > 5 &&
            _controller!.value.duration.inSeconds > 15) {
          final targetSeconds = saved.watchedSeconds
              .clamp(0, _controller!.value.duration.inSeconds - 5);
          await _controller!.seekTo(Duration(seconds: targetSeconds));
        }
      }

      await _controller!.setVolume(_volume);
      await _controller!.setPlaybackSpeed(_playbackSpeed);
      await _controller!.play();

      _controller!.addListener(_onPlayerTick);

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
          _errorMessage =
              'Unable to start stream. Check your internet connection and tap Retry.';
        });
      }
    }
  }

  void _onPlayerTick() {
    if (mounted) setState(() {});
  }

  void _persistWatchProgress() {
    final c = _controller;
    final m = _movie;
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
    if (_controller?.value.isPlaying == true) {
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
    final c = _controller;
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
    final c = _controller;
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

  void _setVolume(double value) {
    setState(() {
      _volume = value;
      _isMuted = value == 0;
    });
    _controller?.setVolume(value);
    _restartHideTimer();
  }

  void _toggleMute() {
    if (_isMuted) {
      _setVolume(_volume > 0 ? _volume : 0.8);
    } else {
      setState(() => _isMuted = true);
      _controller?.setVolume(0);
    }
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
                  _controller?.setPlaybackSpeed(speed);
                  Navigator.of(ctx).pop();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQualitySheet() {
    final options =
        _movie?.qualityOptions ?? ['360p', '720p HD', '1080p Full HD'];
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
                'Video Quality',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
            ...options.map(
              (q) => ListTile(
                title: Text(q),
                subtitle: Text(
                  q.contains('4K')
                      ? 'Ultra crisp streaming • Higher data usage'
                      : 'Adaptive INDIYAFLIX streaming',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: _selectedQuality == q
                    ? const Icon(
                        Icons.check_rounded,
                        color: AppColors.primaryAccent,
                      )
                    : null,
                onTap: () {
                  setState(() => _selectedQuality = q);
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Stream quality set to $q')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSubtitlesSheet() {
    final options = ['Off', ...(_movie?.subtitles ?? ['English'])];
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
                'Subtitles & Captions',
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

  void _showPlaylistSheet() {
    final episodes = _movie?.episodes ?? [];
    if (episodes.isEmpty) return;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.playlist_play_rounded,
                    color: AppColors.primaryAccent,
                    size: 24,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${_movie?.title} • Episodes',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${episodes.length} Episodes',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: episodes.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (ctx, index) {
                  final ep = episodes[index];
                  final isSelected = (_currentEpisode?.id == ep.id) ||
                      (_currentEpisode == null && index == 0);
                  return ListTile(
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppColors.primaryAccent
                            : Theme.of(ctx).colorScheme.surfaceContainerHighest,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: isSelected
                          ? const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 22)
                          : Text(
                              'E${ep.episodeNumber}',
                              style: TextStyle(
                                color: Theme.of(ctx).colorScheme.onSurface,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                    ),
                    title: Text(
                      ep.title,
                      style: TextStyle(
                        color: isSelected ? AppColors.primaryAccent : null,
                        fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      '${ep.episodeCode} • ${ep.durationLabel}',
                      style: const TextStyle(
                        fontSize: 12,
                      ),
                    ),
                    trailing: isSelected
                        ? const Icon(Icons.graphic_eq_rounded, color: AppColors.primaryAccent)
                        : null,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _switchEpisode(ep);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _switchEpisode(Episode ep) async {
    _persistWatchProgress();
    _hideControlsTimer?.cancel();
    _progressSaveTimer?.cancel();
    _controller?.removeListener(_onPlayerTick);
    await _controller?.dispose();
    _controller = null;
    _youTubeController = null;

    setState(() {
      _currentEpisode = ep;
      _isInitializing = true;
      _errorMessage = null;
    });

    await _setupPlayer();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Now Playing: ${ep.episodeCode} - ${ep.title}'),
          backgroundColor: AppColors.primaryAccent,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _persistWatchProgress();
    _hideControlsTimer?.cancel();
    _progressSaveTimer?.cancel();
    _controller?.removeListener(_onPlayerTick);
    _controller?.dispose();
    _restorePortraitSystemUi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_requiresLogin && _movie != null) {
      return _PhoneLoginGate(
        movie: _movie!,
        onSignedIn: _setupPlayer,
      );
    }

    if (!_hasAccess && _movie != null) {
      return _PremiumAccessGate(movie: _movie!);
    }

    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    if (_isYouTubeMode && _movie != null) {
      return _buildYouTubeScaffold(context, _movie!, isLandscape);
    }

    final c = _controller;
    final initialized = c != null && c.value.isInitialized;
    final isPlaying = initialized && c.value.isPlaying;
    final isBuffering = initialized && c.value.isBuffering;
    final position = initialized ? c.value.position : Duration.zero;
    final duration =
        initialized ? c.value.duration : const Duration(seconds: 1);
    final totalMs = duration.inMilliseconds.clamp(1, 1 << 31);
    final currentMs = position.inMilliseconds.clamp(0, totalMs);

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        top: !_isFullscreen && !isLandscape,
        bottom: !_isFullscreen && !isLandscape,
        child: Column(
          children: [
            // Video Viewport
            Expanded(
              flex: isLandscape || _isFullscreen ? 1 : 0,
              child: AspectRatio(
                aspectRatio: isLandscape || _isFullscreen
                    ? MediaQuery.of(context).size.aspectRatio
                    : 16 / 9,
                child: GestureDetector(
                  onTap: _toggleControls,
                  child: Container(
                    color: Colors.black,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (initialized)
                          Center(
                            child: AspectRatio(
                              aspectRatio: c.value.aspectRatio > 0
                                  ? c.value.aspectRatio
                                  : 16 / 9,
                              child: VideoPlayer(c),
                            ),
                          )
                        else if (_movie != null)
                          Opacity(
                            opacity: 0.45,
                            child: MovieArtworkImage(
                              imageUrl: _currentEpisode?.thumbnailUrl ?? _movie!.backdropUrl,
                              title: _movie!.title,
                              accentColors: _movie!.accentColors,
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
                                  '[$_selectedSubtitle Captions Active] — Streaming ${_currentEpisode != null ? '${_movie?.title}: ${_currentEpisode!.episodeCode}' : _movie?.title ?? ''}',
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

                        if (_errorMessage != null)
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
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                ElevatedButton.icon(
                                  onPressed: _setupPlayer,
                                  style: ElevatedButton.styleFrom(
                                    minimumSize: const Size(140, 40),
                                  ),
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('Retry Stream'),
                                ),
                                const SizedBox(height: 8),
                                ElevatedButton.icon(
                                  onPressed: () {
                                    final url = _currentEpisode?.videoUrl ?? _movie?.videoUrl ?? '';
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

                        if (_errorMessage == null)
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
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
                                              if (_isFullscreen) {
                                                _toggleFullscreen();
                                              } else {
                                                context.pop();
                                              }
                                            },
                                          ),
                                          Expanded(
                                            child: Text(
                                              _currentEpisode != null
                                                  ? '${_movie?.title}: ${_currentEpisode!.episodeCode}'
                                                  : _movie?.title ??
                                                      'INDIYAFLIX Player',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          if (_movie?.isSeries == true)
                                            IconButton(
                                              icon: const Icon(
                                                Icons.playlist_play_rounded,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                              tooltip: 'Episodes Playlist',
                                              onPressed: _showPlaylistSheet,
                                            ),
                                          _MiniPlayerPill(
                                            label: _selectedQuality
                                                .split(' ')
                                                .first,
                                            onTap: _showQualitySheet,
                                          ),
                                          IconButton(
                                            icon: Icon(
                                              _selectedSubtitle == 'Off'
                                                  ? Icons.subtitles_off_outlined
                                                  : Icons.subtitles_rounded,
                                              color: _selectedSubtitle == 'Off'
                                                  ? Colors.white70
                                                  : AppColors.secondaryAccent,
                                              size: 20,
                                            ),
                                            tooltip: 'Subtitles',
                                            onPressed: _showSubtitlesSheet,
                                          ),
                                        ],
                                      ),
                                    ),

                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        IconButton(
                                          onPressed: () => _seekRelative(-10),
                                          iconSize: 34,
                                          color: Colors.white,
                                          icon: const Icon(
                                            Icons.replay_10_rounded,
                                          ),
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
                                          icon: const Icon(
                                            Icons.forward_10_rounded,
                                          ),
                                        ),
                                      ],
                                    ),

                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        12,
                                        0,
                                        12,
                                        6,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SliderTheme(
                                            data: SliderTheme.of(context)
                                                .copyWith(
                                              trackHeight: 3.5,
                                              thumbShape:
                                                  const RoundSliderThumbShape(
                                                enabledThumbRadius: 6,
                                              ),
                                              overlayShape:
                                                  const RoundSliderOverlayShape(
                                                overlayRadius: 12,
                                              ),
                                              activeTrackColor:
                                                  AppColors.primaryAccent,
                                              inactiveTrackColor:
                                                  Colors.white24,
                                              thumbColor:
                                                  AppColors.primaryAccent,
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
                                                  Duration(
                                                    milliseconds: v.round(),
                                                  ),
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
                                                onPressed: _toggleMute,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: Icon(
                                                  _isMuted || _volume == 0
                                                      ? Icons.volume_off_rounded
                                                      : Icons.volume_up_rounded,
                                                  color: Colors.white,
                                                  size: 20,
                                                ),
                                              ),
                                              _MiniPlayerPill(
                                                label: '${_playbackSpeed}x',
                                                onTap: _showSpeedSheet,
                                              ),
                                              const SizedBox(width: 4),
                                              IconButton(
                                                onPressed: _toggleFullscreen,
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: Icon(
                                                  _isFullscreen
                                                      ? Icons
                                                          .fullscreen_exit_rounded
                                                      : Icons
                                                          .fullscreen_rounded,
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
                ),
              ),
            ),

            // Portrait Companion Controls & Movie/Series Details Panel
            if (!isLandscape && !_isFullscreen && _movie != null)
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: AppColors.primaryBg,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.pagePadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [

                        Text(
                          _currentEpisode != null
                              ? '${_movie!.title}: ${_currentEpisode!.episodeCode} - ${_currentEpisode!.title}'
                              : _movie!.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${_movie!.fassararLabel}  •  ${_movie!.releaseYear}  •  ${_currentEpisode != null ? _currentEpisode!.durationLabel : AppFormatters.movieDuration(_movie!.durationMinutes)}  •  ${_movie!.genreLabel}',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Volume Control Bar
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardBg,
                            borderRadius:
                                BorderRadius.circular(AppSpacing.radiusMd),
                            border: Border.all(color: AppColors.borderDark),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: _toggleMute,
                                visualDensity: VisualDensity.compact,
                                icon: Icon(
                                  _isMuted || _volume == 0
                                      ? Icons.volume_off_rounded
                                      : Icons.volume_up_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                              Expanded(
                                child: Slider(
                                  value: _isMuted ? 0 : _volume,
                                  activeColor: AppColors.primaryAccent,
                                  inactiveColor: Colors.white24,
                                  onChanged: _setVolume,
                                ),
                              ),
                              Text(
                                '${((_isMuted ? 0 : _volume) * 100).round()}%',
                                style: const TextStyle(
                                  color: AppColors.secondaryText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),

                        // Quick Settings Chips
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            if (_movie!.isSeries)
                              _ControlChipButton(
                                icon: Icons.playlist_play_rounded,
                                label: 'Episodes (${_movie!.totalEpisodes})',
                                onTap: _showPlaylistSheet,
                              ),
                            _ControlChipButton(
                              icon: Icons.hd_outlined,
                              label: _selectedQuality,
                              onTap: _showQualitySheet,
                            ),
                            _ControlChipButton(
                              icon: Icons.speed_rounded,
                              label: 'Speed ${_playbackSpeed}x',
                              onTap: _showSpeedSheet,
                            ),
                            _ControlChipButton(
                              icon: Icons.subtitles_outlined,
                              label: 'Subtitles: $_selectedSubtitle',
                              onTap: _showSubtitlesSheet,
                            ),
                            _ControlChipButton(
                              icon: Icons.screen_rotation_rounded,
                              label: 'Fullscreen Landscape',
                              onTap: _toggleFullscreen,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          _currentEpisode?.description ?? _movie!.description,
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 13.5,
                            height: 1.5,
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

  Widget _buildYouTubeScaffold(
    BuildContext context,
    Movie movie,
    bool isLandscape,
  ) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        top: !_isFullscreen && !isLandscape,
        bottom: !_isFullscreen && !isLandscape,
        child: Column(
          children: [
            if (!isLandscape && !_isFullscreen)
              Container(
                color: Colors.black,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.arrow_back_ios_new_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                      onPressed: () => context.pop(),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentEpisode != null
                                ? '${movie.title}: ${_currentEpisode!.episodeCode}'
                                : movie.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            '${movie.fassararLabel} • YouTube HD Stream',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (movie.isSeries)
                      IconButton(
                        icon: const Icon(
                          Icons.playlist_play_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        tooltip: 'Episodes Playlist',
                        onPressed: _showPlaylistSheet,
                      ),
                    IconButton(
                      icon: const Icon(
                        Icons.refresh_rounded,
                        color: Colors.white70,
                        size: 20,
                      ),
                      tooltip: 'Reload Stream',
                      onPressed: _setupPlayer,
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.fullscreen_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                      tooltip: 'Fullscreen Landscape',
                      onPressed: _toggleFullscreen,
                    ),
                  ],
                ),
              ),

            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_youTubeController != null)
                    WebViewWidget(controller: _youTubeController!)
                  else
                    MovieArtworkImage(
                      imageUrl: _currentEpisode?.thumbnailUrl ?? movie.backdropUrl,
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
                          'Loading Stream...',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),

                  if (_errorMessage != null)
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
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _setupPlayer,
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(140, 40),
                            ),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 18,
                            ),
                            label: const Text('Retry Stream'),
                          ),
                        ],
                      ),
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

class _MiniPlayerPill extends StatelessWidget {
  const _MiniPlayerPill({
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.white24),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _ControlChipButton extends StatelessWidget {
  const _ControlChipButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        side: const BorderSide(color: AppColors.borderDark),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusFull),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 16),
              const SizedBox(width: 6),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PhoneLoginGate extends StatelessWidget {
  const _PhoneLoginGate({
    required this.movie,
    required this.onSignedIn,
  });

  final Movie movie;
  final VoidCallback onSignedIn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.primaryAccentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.phone_android_rounded,
                  size: 40,
                  color: AppColors.secondaryAccent,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Phone Sign-In Required',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                'Sign in with your phone number to stream "${movie.title}" and access all premium features.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Sign In with Phone',
                icon: Icons.login_rounded,
                onPressed: () async {
                  await context.push(
                    '/login',
                    extra:
                        'Sign in with your phone number to stream "${movie.title}".',
                  );
                  if (context.mounted) onSignedIn();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PremiumAccessGate extends StatelessWidget {
  const _PremiumAccessGate({required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.pagePadding),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.primaryAccentSoft,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_rounded,
                  size: 44,
                  color: AppColors.secondaryAccent,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'INDIYAFLIX Premium Required',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                '"${movie.title}" is an exclusive Premium title. Upgrade your plan to unlock unlimited HD streaming.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 14,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 28),
              PrimaryButton(
                label: 'Upgrade to Premium',
                icon: Icons.card_membership_rounded,
                onPressed: () => context.push('/my-subscription'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
