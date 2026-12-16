import 'package:material_ui/material_ui.dart';
import 'package:native_video_player/native_video_player.dart';

/// Native HLS & Network Video Player backed by [native_video_player].
///
/// Uses Android's native [MediaPlayer] + [VideoView] on Android and [AVPlayer] + [AVPlayerLayer] on iOS
/// for 100% hardware-accelerated video playback inside the Flutter widget tree.
class HlsInAppWebViewPlayer extends StatefulWidget {
  const HlsInAppWebViewPlayer({
    super.key,
    required this.streamUrl,
  });

  final String streamUrl;

  @override
  State<HlsInAppWebViewPlayer> createState() => _HlsInAppWebViewPlayerState();
}

class _HlsInAppWebViewPlayerState extends State<HlsInAppWebViewPlayer> {
  NativeVideoPlayerController? _controller;
  bool _isLoading = true;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Stack(
        alignment: Alignment.center,
        children: [
          NativeVideoPlayerView(
            onViewReady: (controller) async {
              _controller = controller;
              try {
                await controller.loadVideo(
                  VideoSource(
                    path: widget.streamUrl,
                    type: VideoSourceType.network,
                  ),
                );
                await controller.play();
              } catch (_) {}
              if (mounted) setState(() => _isLoading = false);
            },
          ),
          if (_isLoading)
            const CircularProgressIndicator(
              color: Color(0xFFE50914),
              strokeWidth: 3,
            ),
        ],
      ),
    );
  }
}
