import 'package:material_ui/material_ui.dart';
import 'package:flutter_hls_video_player/controller/flutter_hls_video_controls.dart';
import 'package:flutter_hls_video_player/controller/flutter_hls_video_player_controller.dart';
import 'package:flutter_hls_video_player/controller/flutter_hls_video_player_state.dart';
import 'package:flutter_hls_video_player/view/flutter_hls_video_player.dart';

/// Customized, efficient HLS (.m3u8) video player powered by [flutter_hls_video_player].
/// Supports adaptive bitrate streaming, resolution quality switching (Auto, 360p, 720p, 1080p),
/// fullscreen toggling, and interactive controls.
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

  void _showQualityMenu(BuildContext mContext) {
    final RenderBox? overlay =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    final videoState = _hlsController.initialState;
    final qualities = videoState.availableQualities ?? [];
    if (qualities.isEmpty || overlay == null) return;

    showMenu<int>(
      context: mContext,
      position: RelativeRect.fromLTRB(overlay.size.width - 150, 100, 10, 0),
      items: List.generate(qualities.length, (index) {
        final q = qualities[index];
        final label = q['height'] == 'Auto' ? 'Auto Quality' : '${q['height']}P';
        final isSelected = videoState.currentQuality == index;
        return PopupMenuItem<int>(
          value: index,
          child: Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected ? const Color(0xFFE50914) : null,
                ),
              ),
              if (isSelected) const Spacer(),
              if (isSelected)
                const Icon(Icons.check_rounded, color: Color(0xFFE50914), size: 18),
            ],
          ),
        );
      }),
    ).then((selectedIndex) {
      if (selectedIndex != null) {
        _hlsController.changeQuality(selectedIndex == 0 ? -1 : selectedIndex);
      }
    });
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
      child: StreamBuilder<FlutterHLSVideoPlayerState>(
        stream: _hlsController.stateStream,
        builder: (mContext, snapshot) {
          return Stack(
            alignment: Alignment.center,
            children: [
              FlutterHLSVideoPlayer(
                controller: _hlsController,
                controls: FlutterHLSVideoPlayerControls(
                  hideBackArrowWidget: true,
                  onTapArrowBack: () {},
                  onTapSetting: () => _showQualityMenu(mContext),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
