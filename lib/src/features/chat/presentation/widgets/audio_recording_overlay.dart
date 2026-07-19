import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// Full-screen audio recording overlay with elegant waveform animation,
/// pause/resume, delete, and send controls.
class AudioRecordingOverlay extends StatefulWidget {
  final VoidCallback onClose;
  final Function(Uint8List audioBytes) onSend;

  const AudioRecordingOverlay({
    super.key,
    required this.onClose,
    required this.onSend,
  });

  @override
  State<AudioRecordingOverlay> createState() => _AudioRecordingOverlayState();
}

class _AudioRecordingOverlayState extends State<AudioRecordingOverlay>
    with TickerProviderStateMixin {
  // Animation
  late AnimationController _waveController;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Recording state
  static const Duration _maxDuration = Duration(minutes: 5);
  final AudioRecorder _recorder = AudioRecorder();
  bool _hasStarted = false;
  bool _isPaused = false;
  String? _filePath;
  Timer? _timer;
  Duration _duration = Duration.zero;

  @override
  void initState() {
    super.initState();

    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _startRecording();
  }

  @override
  void dispose() {
    _waveController.dispose();
    _pulseController.dispose();
    _timer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<String> _getFilePath() async {
    final dir = await getApplicationDocumentsDirectory();
    // Use AAC format for both platforms (consistent)
    const ext = 'aac';
    return "${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.$ext";
  }

  Future<void> _startRecording() async {
    // Skip permission on iOS simulator
    if (!Platform.isIOS) {
      var status = await Permission.microphone.status;
      if (!status.isGranted) {
        status = await Permission.microphone.request();
        if (!status.isGranted) {
          if (status.isPermanentlyDenied && mounted) {
            PlatformDialog.showAlertDialog(
              context: context,
              title: "Microphone Permission",
              message: "Enable microphone in settings to record audio.",
              confirmText: "Settings",
              cancelText: "Cancel",
              onConfirm: openAppSettings,
              onCancel: () {
                Navigator.of(context).pop();
                widget.onClose();
              },
            );
          } else {
            widget.onClose();
          }
          return;
        }
      }
    }

    try {
      _filePath = await _getFilePath();
      // Configure RecordConfig for Android MediaPlayer compatibility
      // Use AAC-LC encoder with consistent settings for both platforms
      final config = RecordConfig(
        encoder: AudioEncoder.aacLc, // AAC-LC encoder
        bitRate: 96000, // 96 kbps - good quality and compatibility
        sampleRate: 44100, // 44.1 kHz - standard sample rate
        numChannels: 1, // Mono for voice
      );
      await _recorder.start(config, path: _filePath!);

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_isPaused) {
          setState(() => _duration += const Duration(seconds: 1));
          // Auto-send when max duration reached
          if (_duration >= _maxDuration) {
            _sendRecording();
          }
        }
      });

      setState(() => _hasStarted = true);
    } catch (e) {
      debugPrint("Recording error: $e");
      widget.onClose();
    }
  }

  Future<void> _togglePause() async {
    if (_isPaused) {
      await _recorder.resume();
      _waveController.repeat();
    } else {
      await _recorder.pause();
      _waveController.stop();
    }
    setState(() => _isPaused = !_isPaused);
  }

  Future<void> _deleteRecording() async {
    _timer?.cancel();
    try {
      await _recorder.cancel();
    } catch (_) {}
    widget.onClose();
  }

  Future<void> _sendRecording() async {
    _timer?.cancel();
    try {
      await _recorder.stop();
      if (_filePath != null && File(_filePath!).existsSync()) {
        final bytes = await File(_filePath!).readAsBytes();
        widget.onSend(bytes);
      }
    } catch (e) {
      debugPrint("Send error: $e");
    }
    widget.onClose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString();
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.85),
      child: SafeArea(
        child: Column(
          children: [
            // Close button at top
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                onPressed: _deleteRecording,
                icon: const Icon(Icons.close, color: Colors.white54, size: 28),
              ),
            ),

            const Spacer(),

            // Waveform visualization
            AnimatedBuilder(
              animation: _waveController,
              builder: (context, _) => CustomPaint(
                size: const Size(280, 100),
                painter: _WaveformPainter(
                  progress: _waveController.value,
                  isPaused: _isPaused,
                  color: globalColorScheme.primary,
                ),
              ),
            ),

            const SizedBox(height: 40),

            // Timer with pulsing animation
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, _) => Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Recording indicator dot
                  if (!_isPaused)
                    Container(
                      width: 12,
                      height: 12,
                      margin: const EdgeInsets.only(right: 12),
                      decoration: BoxDecoration(
                        color:
                            Colors.red.withValues(alpha: _pulseAnimation.value),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.red.withValues(alpha: 0.3),
                            blurRadius: 8,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                    )
                  else
                    Container(
                      margin: const EdgeInsets.only(right: 12),
                      child: const Icon(
                        Icons.pause,
                        color: Colors.orange,
                        size: 20,
                      ),
                    ),
                  Text(
                    _formatDuration(_duration),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 48,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 2,
                    ),
                  ),
                ],
              ),
            ),

            const Spacer(),

            // Control buttons
            Padding(
              padding: const EdgeInsets.only(bottom: 60),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Delete button
                  _buildControlButton(
                    icon: Icons.delete_outline,
                    color: Colors.red.shade400,
                    onTap: _deleteRecording,
                    label: 'Delete',
                  ),

                  // Pause/Resume button
                  _buildControlButton(
                    icon: _isPaused ? Icons.play_arrow : Icons.pause,
                    color: Colors.orange,
                    onTap: _togglePause,
                    label: _isPaused ? 'Resume' : 'Pause',
                    size: 70,
                  ),

                  // Send button
                  _buildControlButton(
                    icon: Icons.send,
                    color: globalColorScheme.primary,
                    onTap: _sendRecording,
                    label: 'Send',
                  ),
                ],
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
    required String label,
    double size = 56,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: 0.5), width: 2),
            ),
            child: Icon(icon, color: color, size: size * 0.45),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.8),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

/// Custom painter for elegant sinusoidal waveform
class _WaveformPainter extends CustomPainter {
  final double progress;
  final bool isPaused;
  final Color color;

  _WaveformPainter({
    required this.progress,
    required this.isPaused,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;
    const barCount = 40;
    final barWidth = size.width / barCount;

    for (int i = 0; i < barCount; i++) {
      final x = i * barWidth + barWidth / 2;

      // Create wave effect with multiple sine waves
      final wave1 = sin((i / barCount * 4 * pi) + (progress * 2 * pi));
      final wave2 = sin((i / barCount * 2 * pi) + (progress * 2 * pi) + pi / 3);
      final combined = (wave1 + wave2) / 2;

      // Height varies based on wave + some randomness for organic feel
      double height;
      if (isPaused) {
        height = 4; // Flat line when paused
      } else {
        final baseHeight = size.height * 0.35;
        height = baseHeight * (0.3 + 0.7 * ((combined + 1) / 2));
      }

      // Gradient opacity from center
      final distFromCenter = (i - barCount / 2).abs() / (barCount / 2);
      paint.color = color.withValues(alpha: 1.0 - distFromCenter * 0.5);

      canvas.drawLine(
        Offset(x, centerY - height / 2),
        Offset(x, centerY + height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      progress != oldDelegate.progress || isPaused != oldDelegate.isPaused;
}
