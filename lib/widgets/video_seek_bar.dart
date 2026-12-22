import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

// The position, slider and duration of a video
class VideoSeekBar extends StatefulWidget {

  final VideoPlayerController controller;
  final VoidCallback? onDragStart;
  final VoidCallback? onDragEnd;

  const VideoSeekBar({
    super.key,
    required this.controller,
    this.onDragStart,
    this.onDragEnd
  });

  @override
  State<VideoSeekBar> createState() => _VideoSeekBarState();

}

class _VideoSeekBarState extends State<VideoSeekBar> {

  // Set while dragging, so playback doesn't move the slider
  double? _dragValue;

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return "${twoDigits(duration.inMinutes)}:${twoDigits(duration.inSeconds.remainder(60))}";
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.controller,
      builder: (context, VideoPlayerValue playerValue, child) {
        final duration = playerValue.duration;
        final sliderValue = _dragValue ?? playerValue.position.inMilliseconds.toDouble();
        return Row(
          children: [
            Text(
              _formatDuration(Duration(milliseconds: sliderValue.round())),
              style: const TextStyle(color: Colors.white),
            ),
            Expanded(
              child: Slider(
                value: min(sliderValue, duration.inMilliseconds.toDouble()),
                max: duration.inMilliseconds.toDouble(),
                inactiveColor: Theme.of(context).colorScheme.primary.withAlpha(100),
                onChangeStart: (value) {
                  setState(() => _dragValue = value);
                  widget.onDragStart?.call();
                },
                onChanged: (value) => setState(() => _dragValue = value),
                onChangeEnd: (value) async {
                  widget.onDragEnd?.call();
                  await widget.controller.seekTo(Duration(milliseconds: value.toInt()));
                  if (mounted) {
                    setState(() => _dragValue = null);
                  }
                }
              )
            ),
            Text(
              _formatDuration(duration),
              style: const TextStyle(color: Colors.white),
            ),
          ],
        );
      }
    );
  }

}
