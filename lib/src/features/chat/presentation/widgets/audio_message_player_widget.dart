import 'dart:io';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_manager.dart';
import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:path_provider/path_provider.dart';

class AudioMessagePlayerWidget extends StatefulWidget {
  final Uint8List? mediaBytes;
  final String? mediaUrl;
  final String? timestamp;
  final bool isCurrentUser;

  const AudioMessagePlayerWidget({
    super.key,
    this.mediaBytes,
    this.mediaUrl,
    this.timestamp,
    this.isCurrentUser = true,
  });

  @override
  State<AudioMessagePlayerWidget> createState() =>
      _AudioMessagePlayerWidgetState();
}

class _AudioMessagePlayerWidgetState extends State<AudioMessagePlayerWidget> {
  late ManagedAudioPlayer _managedPlayer;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _isPlaying = false;
  bool _loadError = false;
  bool _isInitialized = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _managedPlayer = AudioPlayerManager().createManagedPlayer(
        widgetKey: widget.key?.toString(),
        onCompleted: () {
          if (mounted) {
            setState(() {
              _position = Duration.zero;
              _isPlaying = false;
            });
          }
        },
        onStateChanged: (isPlaying) {
          if (mounted) setState(() => _isPlaying = isPlaying);
        },
      );

      _initializePlayer();
    });
  }

  Future<File> writeBytesToTempFile(Uint8List bytes, String filename) async {
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$filename');
    return await file.writeAsBytes(bytes, flush: true);
  }

  Future<void> _initializePlayer() async {
    try {
      final player = _managedPlayer.player;
      String? path;

      if (widget.mediaBytes != null) {
        final audioFile = await writeBytesToTempFile(
          widget.mediaBytes!,
          'chat_audio_${DateTime.now().millisecondsSinceEpoch}.m4a',
        );
        path = audioFile.path;
        await player.setFilePath(path);
      } else if (widget.mediaUrl != null && widget.mediaUrl!.isNotEmpty) {
        path = widget.mediaUrl!;
        await player.setUrl(path);
      } else {
        if (mounted) setState(() => _loadError = true);
        return;
      }

      _duration = player.duration ?? Duration.zero;
      _isInitialized = true;

      player.positionStream.listen((pos) {
        if (mounted) setState(() => _position = pos);
      });
    } catch (e) {
      print('Error loading audio: $e');
      if (mounted) setState(() => _loadError = true);
    }
  }

  void _togglePlayback() {
    final manager = AudioPlayerManager();

    if (_isPlaying) {
      _managedPlayer.player.pause();
      manager.unregisterPlayer(_managedPlayer.id);
    } else {
      manager.registerPlayer(_managedPlayer);
      _managedPlayer.player.play();
    }
  }

  @override
  void dispose() {
    if (_isInitialized) {
      AudioPlayerManager().unregisterPlayer(_managedPlayer.id);
      _managedPlayer.player.dispose();
    }
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final totalSeconds = d.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(1, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    // Match colors exactly with text message bubbles
    final bubbleColor = widget.isCurrentUser
        ? globalColorScheme.primary.withOpacity(0.8)
        : globalColorScheme.onPrimaryContainer.withOpacity(0.7);
    final iconColor = widget.isCurrentUser
        ? globalColorScheme.onPrimary
        : globalColorScheme.onPrimary;
    final sliderActiveColor = widget.isCurrentUser
        ? globalColorScheme.onPrimary
        : globalColorScheme.onSecondary;
    final sliderInactiveColor = widget.isCurrentUser
        ? globalColorScheme.onPrimary.withOpacity(0.3)
        : globalColorScheme.onSecondary.withOpacity(0.3);
    final timestampColor = widget.isCurrentUser
        ? globalColorScheme.onPrimaryContainer.withOpacity(0.8)
        : globalColorScheme.surface.withOpacity(0.7);

    if (_loadError) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: Colors.grey.shade600, size: 20),
            const SizedBox(width: 8),
            Text(
              'Audio unavailable',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
          ],
        ),
      );
    }

    // Show loading indicator while audio is initializing
    if (!_isInitialized) {
      return Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Loading audio...',
              style: TextStyle(color: iconColor, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return Container(
      constraints: BoxConstraints(
        maxWidth: MediaQuery.of(context).size.width * 0.75,
      ),
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: bubbleColor,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Play/Pause Button
          GestureDetector(
            onTap: _togglePlayback,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: iconColor,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause : Icons.play_arrow,
                color: Colors.white,
                size: 24,
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Waveform/Slider + Duration + Timestamp
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Waveform visualization with progress
                GestureDetector(
                  onTapDown: (details) {
                    if (_duration.inMilliseconds > 0) {
                      final box = context.findRenderObject() as RenderBox;
                      final localX = details.localPosition.dx;
                      final width = box.size.width -
                          56 -
                          8; // Account for button and padding
                      final percent = (localX / width).clamp(0.0, 1.0);
                      final position = Duration(
                        milliseconds:
                            (_duration.inMilliseconds * percent).toInt(),
                      );
                      _managedPlayer.player.seek(position);
                    }
                  },
                  child: SizedBox(
                    height: 32,
                    child: CustomPaint(
                      size: const Size(double.infinity, 32),
                      painter: WaveformPainter(
                        progress: _duration.inMilliseconds > 0
                            ? _position.inMilliseconds /
                                _duration.inMilliseconds
                            : 0.0,
                        activeColor: sliderActiveColor,
                        inactiveColor: sliderInactiveColor,
                        barCount: 30,
                      ),
                    ),
                  ),
                ),

                // Duration and Timestamp row
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _isPlaying
                            ? _formatDuration(_position)
                            : _formatDuration(_duration),
                        style: TextStyle(
                          fontSize: 11,
                          color: timestampColor,
                        ),
                      ),
                      if (widget.timestamp != null)
                        Text(
                          widget.timestamp!,
                          style: TextStyle(
                            fontSize: 11,
                            color: timestampColor,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom painter for audio waveform visualization
class WaveformPainter extends CustomPainter {
  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final int barCount;

  WaveformPainter({
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    this.barCount = 30,
  });

  // Generate pseudo-random heights for waveform bars based on bar index
  double _getBarHeight(int index, double maxHeight) {
    // Create a varied but consistent pattern
    final pattern = [0.3, 0.6, 0.8, 0.5, 0.9, 0.4, 0.7, 0.55, 0.85, 0.45];
    return maxHeight * pattern[index % pattern.length];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final barWidth = 3.0;
    final barSpacing = (size.width - barCount * barWidth) / (barCount - 1);
    final maxBarHeight = size.height * 0.8;

    for (int i = 0; i < barCount; i++) {
      final x = i * (barWidth + barSpacing);
      final barHeight = _getBarHeight(i, maxBarHeight);
      final y = (size.height - barHeight) / 2;

      // Determine if this bar is "played" (active)
      final barProgress = (i + 1) / barCount;
      final isActive = barProgress <= progress;

      final paint = Paint()
        ..color = isActive ? activeColor : inactiveColor
        ..style = PaintingStyle.fill;

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barWidth, barHeight),
        const Radius.circular(2),
      );
      canvas.drawRRect(rect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.inactiveColor != inactiveColor;
  }
}

// class AudioMessagePlayerWidget extends StatefulWidget {
//   final String audioUrl;

//   const AudioMessagePlayerWidget({super.key, required this.audioUrl});

//   @override
//   State<AudioMessagePlayerWidget> createState() =>
//       _AudioMessagePlayerWidgetState();
// }

// class _AudioMessagePlayerWidgetState extends State<AudioMessagePlayerWidget> {
//   late AudioPlayer _player;
//   Duration _duration = Duration.zero;
//   Duration _position = Duration.zero;
//   bool _isPlaying = false;

//   @override
//   void initState() {
//     super.initState();
//     _player = AudioPlayer();

//     _initializePlayer();
//   }

//   Future<void> _initializePlayer() async {
//     try {
//       await _player.setUrl(widget.audioUrl);
//       _duration = _player.duration ?? Duration.zero;

//       _player.positionStream.listen((pos) {
//         setState(() {
//           _position = pos;
//         });
//       });

//       _player.playerStateStream.listen((state) {
//         setState(() {
//           _isPlaying = state.playing;
//         });
//       });
//     } catch (e) {
//       print('Error loading audio: $e');
//     }
//   }

//   @override
//   void dispose() {
//     _player.dispose();
//     super.dispose();
//   }

//   void _togglePlayback() {
//     _isPlaying ? _player.pause() : _player.play();
//   }

//   String _formatDuration(Duration d) {
//     return d.toString().split('.').first.substring(2);
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Container(
//       padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//       margin: EdgeInsets.symmetric(vertical: 8),
//       decoration: BoxDecoration(
//         color: Colors.green.shade100,
//         borderRadius: BorderRadius.circular(16),
//       ),
//       child: Row(
//         mainAxisSize: MainAxisSize.min,
//         children: [
//           // Play/pause button
//           IconButton(
//             icon: Icon(
//               _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
//               size: 32,
//               color: Colors.green.shade800,
//             ),
//             onPressed: _togglePlayback,
//           ),
//           SizedBox(width: 10),

//           // Waveform + Slider
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 AudioFileWaveforms(
//                   size: Size(double.infinity, 30),
//                   playerController: PlayerController(),
//                   playerWaveStyle: const PlayerWaveStyle(
//                     fixedWaveColor: Colors.green,
//                     liveWaveColor: Colors.greenAccent,
//                     showSeekLine: false,
//                   ),
//                   enableSeekGesture: false,
//                 ),
//                 Slider(
//                   value: _position.inMilliseconds
//                       .toDouble()
//                       .clamp(0.0, _duration.inMilliseconds.toDouble()),
//                   min: 0,
//                   max: _duration.inMilliseconds.toDouble(),
//                   activeColor: Colors.green.shade800,
//                   inactiveColor: Colors.green.shade300,
//                   onChanged: (value) async {
//                     await _player.seek(Duration(milliseconds: value.toInt()));
//                   },
//                 ),
//               ],
//             ),
//           ),

//           // Time
//           Text(
//             _formatDuration(_duration - _position),
//             style: TextStyle(fontSize: 13, color: Colors.green.shade900),
//           ),
//         ],
//       ),
//     );
//   }
// }
