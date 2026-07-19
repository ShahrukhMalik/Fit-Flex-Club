import 'dart:io';
import 'dart:typed_data';
import 'dart:ui';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/record_indicator_widget.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

// class DragExpandMic extends StatefulWidget {
//   const DragExpandMic({super.key});

//   @override
//   _DragExpandMicState createState() => _DragExpandMicState();
// }

// class _DragExpandMicState extends State<DragExpandMic>
//     with SingleTickerProviderStateMixin {
//   double _scale = 1.0;
//   double _offsetX = 0.0;
//   bool _isPressed = false;

//   final double _maxDrag = -150.0;

//   void _onLongPressStart(_) {
//     setState(() {
//       _scale = 1.5;
//       _isPressed = true;
//     });
//   }

//   void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
//     if (_isPressed) {
//       setState(() {
//         _offsetX = details.offsetFromOrigin.dx.clamp(_maxDrag, 0.0);
//       });
//     }
//   }

//   void _onLongPressEnd(_) {
//     setState(() {
//       _scale = 1.0;
//       _offsetX = 0.0;
//       _isPressed = false;
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onLongPressStart: _onLongPressStart,
//       onLongPressMoveUpdate: _onLongPressMoveUpdate,
//       onLongPressEnd: _onLongPressEnd,
//       child: AnimatedContainer(
//         duration: Duration(milliseconds: 200),
//         transform: Matrix4.identity()
//           ..translate(_offsetX)
//           ..scale(_scale),
//         alignment: Alignment.topLeft,
//         child: Container(
//           padding: EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: Colors.green,
//             shape: BoxShape.circle,
//           ),
//           child: Icon(
//             Icons.mic,
//             size: 30,
//             color: Colors.white,
//           ),
//         ),
//       ),
//     );
//   }
// }

// class DragExpandMic extends StatefulWidget {
//   @override
//   _DragExpandMicState createState() => _DragExpandMicState();
// }

// class _DragExpandMicState extends State<DragExpandMic>
//     with SingleTickerProviderStateMixin {
//   late AnimationController _controller;
//   late Animation<double> _scaleAnimation;
//   double _dragOffset = 0.0;
//   final double _maxDrag = -150.0;
//   bool _isPressed = false;

//   @override
//   void initState() {
//     super.initState();
//     _controller = AnimationController(
//       vsync: this,
//       duration: Duration(milliseconds: 200),
//     );
//     _scaleAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
//       CurvedAnimation(parent: _controller, curve: Curves.easeOut),
//     );
//   }

//   void _onLongPressStart(_) {
//     _controller.forward();
//     setState(() => _isPressed = true);
//   }

//   void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
//     if (_isPressed) {
//       setState(() {
//         _dragOffset = details.offsetFromOrigin.dx.clamp(_maxDrag, 0.0);
//       });
//     }
//   }

//   void _onLongPressEnd(_) {
//     _controller.reverse();
//     setState(() {
//       _dragOffset = 0.0;
//       _isPressed = false;
//     });
//   }

//   @override
//   void dispose() {
//     _controller.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return GestureDetector(
//       onLongPressStart: _onLongPressStart,
//       onLongPressMoveUpdate: _onLongPressMoveUpdate,
//       onLongPressEnd: _onLongPressEnd,
//       child: AnimatedBuilder(
//         animation: _controller,
//         builder: (context, child) {
//           return Transform.translate(
//             offset: Offset(_dragOffset, 0),
//             child: Transform.scale(
//               scale: _scaleAnimation.value,
//               alignment: Alignment.bottomRight,
//               child: child,
//             ),
//           );
//         },
//         child: Container(
//           padding: EdgeInsets.all(10),
//           decoration: BoxDecoration(
//             color: Colors.green,
//             shape: BoxShape.circle,
//           ),
//           child: Icon(Icons.mic, size: 30, color: Colors.white),
//         ),
//       ),
//     );
//   }
// }

class DragExpandMic extends StatefulWidget {
  final Function(Uint8List audioBytes)? onAudioRecorded;
  const DragExpandMic({super.key, this.onAudioRecorded});

  @override
  _DragExpandMicState createState() => _DragExpandMicState();
}

class _DragExpandMicState extends State<DragExpandMic>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  double _dragOffset = 0.0;
  final double _maxDrag = -150.0;
  bool _isPressed = false;

  final AudioRecorder _record = AudioRecorder();
  String? _recordedFilePath;
  bool _isRecording = false;
  bool _isCancelled = false;

  Future<String> _getFilePath() async {
    final dir = await getApplicationDocumentsDirectory();
    // Use AAC format for both platforms (consistent)
    const extension = 'aac';
    return "${dir.path}/recording_${DateTime.now().millisecondsSinceEpoch}.$extension";
  }

  /// Returns true if recording started successfully
  Future<bool> _startRecording() async {
    // Skip permission check on iOS (simulator doesn't handle it well)
    if (!Platform.isIOS) {
      // Check permission first (Android only)
      var permissionStatus = await Permission.microphone.status;

      if (!permissionStatus.isGranted) {
        // Request permission
        permissionStatus = await Permission.microphone.request();

        if (!permissionStatus.isGranted) {
          // Permission denied or permanently denied
          if (permissionStatus.isPermanentlyDenied && mounted) {
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Microphone Permission Needed",
              message:
                  "Please enable microphone permission from settings to record audio.",
              confirmText: "Open Settings",
              cancelText: "Cancel",
              onConfirm: openAppSettings,
              onCancel: () => Navigator.of(context).pop(),
            );
          }
          return false;
        }
      }
    }

    // Permission granted - start recording
    try {
      final path = await _getFilePath();
      // Configure RecordConfig for Android MediaPlayer compatibility
      // Use AAC-LC encoder with consistent settings for both platforms
      final config = RecordConfig(
        encoder: AudioEncoder.aacLc, // AAC-LC encoder
        bitRate: 96000, // 96 kbps - good quality and compatibility
        sampleRate: 44100, // 44.1 kHz - standard sample rate
        numChannels: 1, // Mono for voice
      );
      await _record.start(config, path: path);
      _recordedFilePath = path;
      if (mounted) {
        setState(() => _isRecording = true);
        _pulseController.repeat(reverse: true);
      }
      return true;
    } catch (e) {
      debugPrint("Error starting recording: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to start recording: $e")),
        );
      }
      return false;
    }
  }

  Future<void> _stopRecording() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _pulseController.reset();

    try {
      await _record.stop();
      if (mounted) {
        setState(() => _isRecording = false);
      }
      await _sendAudio(_recordedFilePath);
    } catch (e) {
      debugPrint("Error stopping recording: $e");
    }
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _pulseController.reset();

    try {
      await _record.cancel();
      _recordedFilePath = null;
      if (mounted) {
        setState(() => _isRecording = false);
      }
    } catch (e) {
      debugPrint("Error canceling recording: $e");
    }
  }

  Future<void> _sendAudio(String? path) async {
    if (path == null || !File(path).existsSync()) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Audio recording failed")),
        );
      }
      return;
    }

    try {
      debugPrint("Audio sent: $path");
      final bytes = await File(path).readAsBytes();
      widget.onAudioRecorded?.call(bytes);
    } catch (e) {
      debugPrint("Error sending audio: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to send audio: $e")),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();

    // Scale animation for button press
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeOut),
    );

    // Pulse animation for recording glow
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.5).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  Future<void> _onLongPressStart(_) async {
    // Try to start recording first
    final started = await _startRecording();

    if (started && mounted) {
      // Only animate if recording actually started
      _scaleController.forward();
      setState(() => _isPressed = true);
    }
  }

  Future<void> _onLongPressMoveUpdate(
      LongPressMoveUpdateDetails details) async {
    if (!_isPressed || !_isRecording) return;

    setState(() {
      _dragOffset = details.offsetFromOrigin.dx.clamp(_maxDrag, 0.0);
    });

    if (_dragOffset == _maxDrag && !_isCancelled) {
      await _cancelRecording();
      debugPrint("Cancelled Recording");
      setState(() => _isCancelled = true);
    }
  }

  Future<void> _onLongPressEnd(_) async {
    if (!_isPressed) return;

    _scaleController.reverse();

    if (!_isCancelled && _isRecording) {
      await _stopRecording();
    }

    setState(() {
      _isRecording = false;
      _dragOffset = 0.0;
      _isPressed = false;
      _isCancelled = false;
    });
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _pulseController.dispose();
    _record.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPressStart: _onLongPressStart,
      onLongPressMoveUpdate: _onLongPressMoveUpdate,
      onLongPressEnd: _onLongPressEnd,
      child: AnimatedBuilder(
        animation: Listenable.merge([_scaleController, _pulseController]),
        builder: (context, child) {
          return Stack(
            clipBehavior: Clip.none,
            children: [
              // Recording bar that slides in from right
              if (_isPressed)
                Positioned(
                  right: 60,
                  bottom: 0,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: globalColorScheme.surface,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Recording indicator with timer and wave
                        const SizedBox(width: 4),
                        RecordingIndicator(),
                        const SizedBox(width: 16),
                        // Slide to cancel
                        Transform.translate(
                          offset: Offset(_dragOffset / 3, 0),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.chevron_left,
                                color: globalColorScheme.onSurface
                                    .withValues(alpha: 0.5),
                                size: 20,
                              ),
                              Text(
                                'Slide to cancel',
                                style: TextStyle(
                                  color: globalColorScheme.onSurface
                                      .withValues(alpha: 0.5),
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Mic button
              Transform.translate(
                offset: Offset(_dragOffset, 0),
                child: Transform.scale(
                  scale: _scaleAnimation.value,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _isRecording
                          ? Colors.red
                          : globalColorScheme.onPrimaryContainer,
                      shape: BoxShape.circle,
                      boxShadow: _isRecording
                          ? [
                              BoxShadow(
                                color: Colors.red.withValues(
                                    alpha: 0.3 + 0.2 * _pulseAnimation.value),
                                blurRadius: 8 + 4 * _pulseAnimation.value,
                                spreadRadius: 1 + 2 * _pulseAnimation.value,
                              ),
                            ]
                          : null,
                    ),
                    child: Icon(
                      _isRecording ? Icons.mic : Icons.mic_none,
                      size: 26,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
