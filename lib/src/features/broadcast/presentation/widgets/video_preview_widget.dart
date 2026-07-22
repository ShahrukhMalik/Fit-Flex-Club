// ignore_for_file: depend_on_referenced_packages

import 'dart:io';
import 'dart:typed_data';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_announcements_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_trainer_hub_page.dart';
import 'package:fit_flex_club/src/features/broadcast/presentation/pages/fit_flex_view_video_page.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:video_player/video_player.dart';
import 'package:path_provider/path_provider.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Ensures at most one feed video plays at a time. When a preview starts
/// playback it claims the coordinator, which pauses whichever preview was
/// previously active. Without this, several partly-visible videos autoplay at
/// once while the client scrolls (reported on Android).
class VideoPlaybackCoordinator {
  VideoPlaybackCoordinator._();
  static final VideoPlaybackCoordinator instance =
      VideoPlaybackCoordinator._();

  VoidCallback? _pauseActive;

  /// The caller is about to play. Pause the previously-active preview (if any
  /// and different) and record [pauseActive] as the new active player.
  void requestPlay(VoidCallback pauseActive) {
    if (_pauseActive != pauseActive) {
      _pauseActive?.call();
      _pauseActive = pauseActive;
    }
  }

  /// Clear the active slot if [pauseActive] currently owns it.
  void release(VoidCallback pauseActive) {
    if (_pauseActive == pauseActive) {
      _pauseActive = null;
    }
  }
}

/// YouTube-style video preview widget with auto-play/pause and clean design
class VideoPreview extends StatefulWidget {
  final String? filePath;
  final String? networkUrl;
  final String? assetPath;
  final Uint8List? bytes;
  final bool isTrainer;
  final double? maxAspectRatio; // Min AR (e.g. 4/5 = 0.8 for portrait cap)

  const VideoPreview({
    super.key,
    this.filePath,
    this.networkUrl,
    this.assetPath,
    this.bytes,
    this.isTrainer = false,
    this.maxAspectRatio,
  });

  @override
  State<VideoPreview> createState() => _VideoPreviewState();
}

class _VideoPreviewState extends State<VideoPreview> {
  VideoPlayerController? _controller;
  bool _isError = false;
  bool _isLoading = false;
  bool _isInitialized = false;
  bool _showControls = false;
  double _videoAspectRatio = 16 / 9;
  bool _isVisible = false; // Track visibility state
  bool _wasManuallyPaused = false; // Track explicit pause intention
  final String _visibilityKey = UniqueKey().toString();

  // ValueNotifiers for localized rebuilds
  final ValueNotifier<bool> _isPlayingNotifier = ValueNotifier(false);
  final ValueNotifier<Duration> _positionNotifier =
      ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _durationNotifier =
      ValueNotifier(Duration.zero);

  @override
  void dispose() {
    _disposeController();
    _isPlayingNotifier.dispose();
    _positionNotifier.dispose();
    _durationNotifier.dispose();
    super.dispose();
  }

  /// Start playback and claim the single-active-video slot so any other
  /// currently-playing preview is paused.
  void _play() {
    if (_controller == null) return;
    VideoPlaybackCoordinator.instance.requestPlay(_pauseSelf);
    _controller!.play();
    _isPlayingNotifier.value = true;
  }

  /// Pause callback the coordinator invokes when another preview claims
  /// playback. Kept as a stable instance tear-off so it compares equal across
  /// calls. Does not set [_wasManuallyPaused] — this is an automatic pause.
  void _pauseSelf() {
    _controller?.pause();
    _isPlayingNotifier.value = false;
  }

  Future<void> _disposeController() async {
    VideoPlaybackCoordinator.instance.release(_pauseSelf);
    if (_controller != null) {
      final oldController = _controller;
      _controller = null;
      _isInitialized = false;
      _isPlayingNotifier.value = false;
      _positionNotifier.value = Duration.zero;
      await oldController?.dispose();
    }
  }

  Future<void> _initializeController() async {
    if (_isInitialized || _isLoading) return;

    setState(() {
      _isLoading = true;
      _isError = false;
    });

    try {
      if (widget.filePath != null) {
        _controller = VideoPlayerController.file(File(widget.filePath!));
      } else if (widget.networkUrl != null) {
        _controller =
            VideoPlayerController.networkUrl(Uri.parse(widget.networkUrl!));
      } else if (widget.assetPath != null) {
        _controller = VideoPlayerController.asset(widget.assetPath!);
      } else if (widget.bytes != null) {
        final tempDir = await getTemporaryDirectory();
        final uniqueId = DateTime.now().millisecondsSinceEpoch.toString();
        final file = File('${tempDir.path}/temp_video_$uniqueId.mp4');
        await file.writeAsBytes(widget.bytes!, flush: true);
        _controller = VideoPlayerController.file(file);
      } else {
        throw Exception('No valid video source provided');
      }

      await _controller!.initialize();
      _controller!.setLooping(true);
      _durationNotifier.value = _controller!.value.duration;
      _controller!.addListener(_videoListener);

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isLoading = false;
          _videoAspectRatio = _controller!.value.aspectRatio;
        });

        // Critical fix: Only play if still visible and mounted
        if (_isVisible) {
          _play();
        } else {
          _controller!.pause();
          _isPlayingNotifier.value = false;
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isError = true;
          _isLoading = false;
        });
      }
    }
  }

  void _videoListener() {
    if (_controller == null) return;
    _isPlayingNotifier.value = _controller!.value.isPlaying;
    _positionNotifier.value = _controller!.value.position;
  }

  void _onVisibilityChanged(VisibilityInfo info) {
    _isVisible = info.visibleFraction > 0.2; // Update visibility state

    if (info.visibleFraction >= 0.3 && !_isInitialized && !_isLoading) {
      _initializeController();
    } else if (info.visibleFraction >= 0.5) {
      if (_isInitialized && !_isPlayingNotifier.value && !_wasManuallyPaused) {
        _play();
      }
    } else if (info.visibleFraction < 0.2) {
      if (_isInitialized && _isPlayingNotifier.value) {
        _controller?.pause();
        _isPlayingNotifier.value = false;
      }
      // Released so this preview no longer owns the single-active slot; also
      // clear the manual-pause intent so re-entering the viewport autoplays.
      VideoPlaybackCoordinator.instance.release(_pauseSelf);
      _wasManuallyPaused = false;
      // Removed manual disposal to prevent re-init lag/loader when scrolling back.
      // Widget.dispose() handles cleanup when ListView recycles it.
    }
  }

  void _togglePlayPause() {
    if (_controller == null) return;
    if (_isPlayingNotifier.value) {
      _controller!.pause();
      _isPlayingNotifier.value = false;
      _wasManuallyPaused = true;
      VideoPlaybackCoordinator.instance.release(_pauseSelf);
    } else {
      _wasManuallyPaused = false;
      _play();
    }
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    // Auto-hide after 3 seconds
    if (_showControls) {
      Future.delayed(const Duration(seconds: 3), () {
        if (mounted && _showControls) {
          setState(() => _showControls = false);
        }
      });
    }
  }

  void _openFullscreen() {
    // Fully release the inline controller before opening fullscreen so only one
    // player (and one audio track) is ever alive at a time. On iOS a
    // paused-but-still-alive inline controller overlapped audio with the
    // fullscreen player. The VisibilityDetector re-initialises this preview when
    // we return to the feed.
    _disposeController();
    VideoPlaybackCoordinator.instance.release(_pauseSelf);
    final route = widget.isTrainer
        ? '${FitFlexTrainerHubPage.route}/${FitFlexAnnouncementsPage.route}/${FitFlexViewVideoPage.route}'
        : '${FitFlexAnnouncementsPage.clientRoute}/${FitFlexViewVideoPage.route}';
    // push (not go) so fullscreen is a poppable overlay that returns to the
    // feed; go replaced the navigation stack and left the screen stuck on iOS.
    context.push(route,
        extra: {'mediaUrl': widget.networkUrl, 'mediaBytes': widget.bytes});
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60);
    final s = d.inSeconds.remainder(60);
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    // Clamp aspect ratio: min 4:5 (0.8) for portrait, max 16:9 for landscape
    final clampedAR = _videoAspectRatio.clamp(
      widget.maxAspectRatio ?? 0.8, // 4:5 Instagram-style max portrait
      16 / 9,
    );

    return VisibilityDetector(
      key: Key(_visibilityKey),
      onVisibilityChanged: _onVisibilityChanged,
      child: AspectRatio(
        aspectRatio: clampedAR,
        child: Container(
          color: Colors.black,
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Video or placeholder
              if (_isInitialized && _controller != null)
                VideoPlayer(_controller!)
              else if (_isLoading)
                _buildLoadingState()
              else if (_isError)
                _buildErrorState()
              else
                _buildThumbnailState(),

              // Tap detector for controls
              if (_isInitialized)
                GestureDetector(
                  onTap: _toggleControls,
                  behavior: HitTestBehavior.opaque,
                  child: Container(color: Colors.transparent),
                ),

              // YouTube-style overlay controls
              if (_isInitialized && _showControls) _buildControlsOverlay(),

              // Duration badge (bottom-right) - always visible when not showing controls
              if (_isInitialized && !_showControls) _buildDurationBadge(),

              // Progress bar (bottom edge) - thin YouTube-style
              if (_isInitialized && !_showControls) _buildProgressBar(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    final isIOS = Theme.of(context).platform == TargetPlatform.iOS;
    return Center(
      child: isIOS
          ? const CupertinoActivityIndicator(color: Colors.white)
          : const CircularProgressIndicator(
              color: Colors.white, strokeWidth: 2),
    );
  }

  Widget _buildErrorState() {
    return const Center(
      child: Icon(Icons.error_outline, color: Colors.white54, size: 48),
    );
  }

  Widget _buildThumbnailState() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.5),
          shape: BoxShape.circle,
        ),
        child:
            const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
      ),
    );
  }

  Widget _buildDurationBadge() {
    return Positioned(
      right: 8,
      bottom: 8,
      child: ValueListenableBuilder<Duration>(
        valueListenable: _durationNotifier,
        builder: (context, duration, _) {
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              _formatDuration(duration),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildProgressBar() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: ValueListenableBuilder<Duration>(
        valueListenable: _positionNotifier,
        builder: (context, position, _) {
          final duration = _durationNotifier.value;
          final progress = duration.inMilliseconds > 0
              ? position.inMilliseconds / duration.inMilliseconds
              : 0.0;
          return Container(
            height: 3,
            color: Colors.white.withValues(alpha: 0.3),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: progress.clamp(0.0, 1.0),
              child: Container(color: Colors.red),
            ),
          );
        },
      ),
    );
  }

  Widget _buildControlsOverlay() {
    return Container(
      color: Colors.black.withValues(alpha: 0.4),
      child: Column(
        children: [
          // Top bar with fullscreen
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                GestureDetector(
                  onTap: _openFullscreen,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Icon(Icons.fullscreen,
                        color: Colors.white, size: 20),
                  ),
                ),
              ],
            ),
          ),

          // Center play/pause
          Expanded(
            child: Center(
              child: ValueListenableBuilder<bool>(
                valueListenable: _isPlayingNotifier,
                builder: (context, isPlaying, _) {
                  return GestureDetector(
                    onTap: _togglePlayPause,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPlaying ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 36,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // Bottom seek bar
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            child: Column(
              children: [
                ValueListenableBuilder<Duration>(
                  valueListenable: _positionNotifier,
                  builder: (context, position, _) {
                    final duration = _durationNotifier.value;
                    final maxMs = duration.inMilliseconds.toDouble();
                    final currentMs =
                        position.inMilliseconds.toDouble().clamp(0.0, maxMs);

                    return SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 6),
                        overlayShape: SliderComponentShape.noOverlay,
                        activeTrackColor: Colors.red,
                        inactiveTrackColor: Colors.white.withValues(alpha: 0.3),
                        thumbColor: Colors.red,
                      ),
                      child: Slider(
                        value: currentMs,
                        max: maxMs > 0 ? maxMs : 1,
                        onChanged: (v) => _controller
                            ?.seekTo(Duration(milliseconds: v.toInt())),
                      ),
                    );
                  },
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ValueListenableBuilder<Duration>(
                      valueListenable: _positionNotifier,
                      builder: (context, position, _) {
                        return Text(
                          _formatDuration(position),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11),
                        );
                      },
                    ),
                    ValueListenableBuilder<Duration>(
                      valueListenable: _durationNotifier,
                      builder: (context, duration, _) {
                        return Text(
                          _formatDuration(duration),
                          style: const TextStyle(
                              color: Colors.white, fontSize: 11),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
