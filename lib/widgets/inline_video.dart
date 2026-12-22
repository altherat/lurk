import 'dart:async';
import 'dart:developer' as dev;
import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:lurk/core/constants.dart';
import 'package:lurk/core/extensions.dart';
import 'package:lurk/models/platform_context.dart';
import 'package:lurk/screens/video_viewer.dart';
import 'package:lurk/services/settings.dart';
import 'package:lurk/widgets/custom_progress_indicators.dart';
import 'package:lurk/widgets/video_seek_bar.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

// Plays a video within a comment. It only loads and plays while it's on screen.
class InlineVideo extends StatefulWidget {

  final PlatformContext platformContext;
  final String url;
  final Size? size;

  const InlineVideo({
    super.key,
    required this.platformContext,
    required this.url,
    this.size
  });

  @override
  State<InlineVideo> createState() => _InlineVideoState();

}

class _InlineVideoState extends State<InlineVideo> {

  // Keeps the sizes of videos that didn't come with one, so they don't change size again when scrolled back to
  static final Map<String, double> _loadedAspectRatios = {};

  final _boxKey = GlobalKey();
  VideoPlayerController? _controller;
  ScrollPosition? _scrollPosition;
  Timer? _hideControlsTimer;
  bool _hasError = false;
  bool _isEnabled = true;
  bool _showControls = false;
  late bool _shouldPlay = Settings.autoplayVideos.value;
  late bool _isMuted = _shouldPlay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Tickers are disabled when another screen covers this one
    _isEnabled = TickerMode.valuesOf(context).enabled;
    final scrollPosition = Scrollable.maybeOf(context)?.position;
    if (scrollPosition != _scrollPosition) {
      _removeScrollListeners();
      _scrollPosition = scrollPosition;
      _scrollPosition?.addListener(_updatePlayback);
      _scrollPosition?.isScrollingNotifier.addListener(_updatePlayback);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _updatePlayback());
  }

  @override
  void dispose() {
    _removeScrollListeners();
    _hideControlsTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _removeScrollListeners() {
    _scrollPosition?.removeListener(_updatePlayback);
    _scrollPosition?.isScrollingNotifier.removeListener(_updatePlayback);
  }

  // True if the center of the video is on screen
  bool _isOnScreen() {
    final box = _boxKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) {
      return false;
    }
    final center = box.localToGlobal(box.size.center(Offset.zero));
    return (Offset.zero & MediaQuery.sizeOf(context)).contains(center);
  }

  void _updatePlayback() {
    if (!mounted) {
      return;
    }
    // The scroll position can change during layout, when it's too early to call setState
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _updatePlayback());
      return;
    }
    final controller = _controller;
    if (!_shouldPlay || !_isEnabled || !_isOnScreen()) {
      if (controller != null && controller.value.isPlaying) {
        controller.pause();
      }
    }
    // Wait for scrolling to stop, so videos that are scrolled past don't load
    else if (_scrollPosition?.isScrollingNotifier.value != true) {
      if (controller == null) {
        if (!_hasError) {
          _load();
        }
      }
      else if (controller.value.isInitialized && !controller.value.isPlaying) {
        controller.play();
      }
    }
  }

  Future<void> _load() async {
    final controller = VideoPlayerController.networkUrl(
      Uri.parse('${widget.url}/DASHPlaylist.mpd'),
      formatHint: VideoFormat.dash,
      httpHeaders: {'User-Agent': widget.platformContext.platform.savedOrDefaultUserAgent},
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true), // Otherwise autoplay stops the user's music
    );
    setState(() {
      _controller = controller;
      _hasError = false;
    });
    try {
      await controller.initialize();
      if (mounted) {
        setState(() => _loadedAspectRatios[widget.url] = controller.value.aspectRatio);
        await controller.setLooping(true);
        await controller.setVolume(_isMuted ? 0 : 1);
        _updatePlayback();
      }
    }
    catch (error, stackTrace) {
      dev.log('[InlineVideo] Failed to load ${widget.url}', error: error, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _controller = null;
          _hasError = true;
        });
        controller.dispose();
      }
    }
  }

  void _onTap() {
    if (_controller == null) {
      setState(() {
        _hasError = false;
        _shouldPlay = true;
      });
      _updatePlayback();
    }
    else {
      setState(() => _showControls = !_showControls);
      _restartHideControlsTimer();
    }
  }

  void _togglePlay() {
    setState(() => _shouldPlay = !_shouldPlay);
    _updatePlayback();
    _restartHideControlsTimer();
  }

  void _toggleMute() {
    setState(() => _isMuted = !_isMuted);
    _controller?.setVolume(_isMuted ? 0 : 1);
    _restartHideControlsTimer();
  }

  // The controls stay visible while the video is paused
  void _restartHideControlsTimer() {
    _hideControlsTimer?.cancel();
    if (_showControls && _shouldPlay) {
      _hideControlsTimer = Timer(hideControlsAfterDuration, () => setState(() => _showControls = false));
    }
  }

  void _openViewer() {
    context.push(() {
      return VideoViewerScreen(
        platformContext: widget.platformContext,
        url: widget.url,
      );
    });
  }

  Widget _buildContent() {
    final controller = _controller;
    if (controller == null && (_hasError || !_shouldPlay)) {
      return Icon(
        _hasError ? Icons.error_outline_rounded : Icons.play_circle_outline_rounded,
        color: Colors.white,
        size: 48,
      );
    }
    const progressIndicator = CustomCircularProgressIndicator(size: 32);
    if (controller == null) {
      return progressIndicator;
    }
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, child) {
        if (!value.isInitialized) {
          return progressIndicator;
        }
        return AspectRatio(
          aspectRatio: value.aspectRatio,
          child: child,
        );
      },
      child: VideoPlayer(controller),
    );
  }

  Widget _buildControls() {
    final controller = _controller;
    return IgnorePointer(
      ignoring: !_showControls,
      child: AnimatedOpacity(
        opacity: _showControls ? 1 : 0,
        duration: const Duration(milliseconds: 200),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(color: Colors.black38),
              ),
            ),
            IconButton(
              icon: Icon(_shouldPlay ? Icons.pause_rounded : Icons.play_arrow_rounded),
              color: Colors.white,
              iconSize: 48,
              tooltip: _shouldPlay ? 'Pause' : 'Play',
              onPressed: _togglePlay,
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(_isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
                        color: Colors.white,
                        tooltip: _isMuted ? 'Unmute' : 'Mute',
                        onPressed: _toggleMute,
                      ),
                      IconButton(
                        icon: const Icon(Icons.fullscreen_rounded),
                        color: Colors.white,
                        tooltip: 'Fullscreen',
                        onPressed: _openViewer,
                      ),
                    ],
                  ),
                  if (controller != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: VideoSeekBar(
                        controller: controller,
                        onDragStart: () => _hideControlsTimer?.cancel(),
                        onDragEnd: _restartHideControlsTimer,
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

  // Shown until the size of the video is known, like an image of unknown size
  Widget _buildUnsizedPlaceholder() {
    return Align(
      alignment: Alignment.topLeft,
      child: InkWell(
        key: _boxKey,
        onTap: _controller == null ? _onTap : null,
        child: _controller != null
          ? const CustomCircularProgressIndicator(
            padding: EdgeInsets.symmetric(horizontal: 2, vertical: 8),
          )
          : Icon(
            _hasError ? Icons.error_outline_rounded : Icons.play_circle_outline_rounded,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            size: 32,
          ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.sizeOf(context);
    final size = widget.size;
    final aspectRatio = size != null && !size.isEmpty ? size.aspectRatio : _loadedAspectRatios[widget.url];
    if (aspectRatio == null) {
      return _buildUnsizedPlaceholder();
    }
    final maxHeight = screenSize.height * 0.3;
    return Align(
      alignment: Alignment.topLeft,
      child: Container(
        key: _boxKey,
        width: min(screenSize.width, maxHeight * aspectRatio),
        decoration: BoxDecoration(
          color: Colors.black,
          border: Border.all(color: Constants.commentIndentColor)
        ),
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _buildContent(),
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(onTap: _onTap),
                ),
              ),
              Positioned.fill(child: _buildControls()),
            ],
          ),
        ),
      ),
    );
  }

}
