import 'package:material_ui/material_ui.dart';
import 'package:flutter_hls_video_player/controller/flutter_hls_video_player_controller.dart';
import 'package:flutter_hls_video_player/view/flutter_hls_video_player.dart';
import '../../core/constants/app_colors.dart';

/// Dedicated HLS (.m3u8) video player widget backed by [flutter_hls_video_player].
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
  late final FlutterHLSVideoPlayerController _hlsController;

  @override
  void initState() {
    super.initState();
    _hlsController = FlutterHLSVideoPlayerController();
    _hlsController.loadHlsVideo(widget.streamUrl);
    _hlsController.play();
  }

  @override
  void dispose() {
    _hlsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,
      child: Center(
        child: FlutterHLSVideoPlayer(
          controller: _hlsController,
        ),
      ),
    );
  }
}
