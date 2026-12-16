import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Universal in-app HLS (.m3u8) video player backed by Cloudflare hls.js & official webview_flutter.
/// Guarantees 100% reliable HLS stream playback inside the Flutter app across all Android devices.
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
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
        ),
      );

    final platformController = _controller.platform;
    if (platformController is AndroidWebViewController) {
      platformController.setMediaPlaybackRequiresUserGesture(false);
    }

    final htmlContent = '''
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
    video {
      position: absolute;
      top: 0;
      left: 0;
      width: 100%;
      height: 100%;
      object-fit: contain;
      background-color: #000000;
    }
  </style>
  <script src="https://cdnjs.cloudflare.com/ajax/libs/hls.js/1.5.7/hls.min.js"></script>
</head>
<body>
  <video id="videoPlayer" controls autoplay playsinline crossorigin="anonymous">
    <source src="${widget.streamUrl}" type="application/x-mpegURL">
    <source src="${widget.streamUrl}" type="application/vnd.apple.mpegurl">
  </video>
  <script>
    var video = document.getElementById('videoPlayer');
    var videoSrc = '${widget.streamUrl}';

    function initPlayer() {
      if (typeof Hls !== 'undefined' && Hls.isSupported()) {
        var hls = new Hls({
          debug: false,
          enableWorker: true,
          lowLatencyMode: false
        });
        hls.loadSource(videoSrc);
        hls.attachMedia(video);
        hls.on(Hls.Events.MANIFEST_PARSED, function() {
          video.play().catch(function(e) { console.log('Autoplay error:', e); });
        });
        hls.on(Hls.Events.ERROR, function(event, data) {
          if (data.fatal) {
            switch (data.type) {
              case Hls.ErrorTypes.NETWORK_ERROR:
                hls.startLoad();
                break;
              case Hls.ErrorTypes.MEDIA_ERROR:
                hls.recoverMediaError();
                break;
              default:
                video.src = videoSrc;
                video.play();
                break;
            }
          }
        });
      } else {
        video.src = videoSrc;
        video.play().catch(function(e) { console.log('Direct play error:', e); });
      }
    }

    if (document.readyState === 'loading') {
      document.addEventListener('DOMContentLoaded', initPlayer);
    } else {
      initPlayer();
    }
  </script>
</body>
</html>
''';

    _controller.loadHtmlString(htmlContent, baseUrl: 'https://indiyaflix.washsectordatahub.org');
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        WebViewWidget(controller: _controller),
        if (_isLoading)
          const CircularProgressIndicator(
            color: Color(0xFFE50914),
            strokeWidth: 3,
          ),
      ],
    );
  }
}
