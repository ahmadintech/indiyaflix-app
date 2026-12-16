import 'package:material_ui/material_ui.dart';
import 'package:flutter_hls_video_player/controller/flutter_hls_video_player_controller.dart';
import 'package:flutter_hls_video_player/view/flutter_hls_video_player.dart';

/// Dedicated HLS (.m3u8) video player widget backed by the official
/// [flutter_hls_video_player] package.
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
  late final FlutterHLSVideoPlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = FlutterHLSVideoPlayerController();
    _controller.loadHlsVideo(widget.streamUrl);
    _controller.play();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Center(
        child: FlutterHLSVideoPlayer(
          controller: _controller,
        ),
      ),
    );
  }
}
