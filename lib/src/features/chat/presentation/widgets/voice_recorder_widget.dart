import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:fit_flex_club/src/core/common/widgets/platform_dialog.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';

/// WhatsApp-style voice message recorder widget
/// Features:
/// - Long press to record
/// - Slide left to cancel
/// - Slide up to lock (hands-free recording)
/// - Visual feedback with timer and waveform
class VoiceRecorderWidget extends StatefulWidget {
  final Function(Uint8List audioBytes)? onAudioRecorded;
  final VoidCallback? onRecordingStarted;
  final VoidCallback? onRecordingEnded;

  const VoiceRecorderWidget({
    super.key,
    this.onAudioRecorded,
    this.onRecordingStarted,
    this.onRecordingEnded,
  });

  @override
  State<VoiceRecorderWidget> createState() => _VoiceRecorderWidgetState();
}

class _VoiceRecorderWidgetState extends State<VoiceRecorderWidget>
    with TickerProviderStateMixin {
  // Animation controllers
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  // Recording state
  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  bool _isLocked = false;
  bool _isCancelled = false;
  String? _recordedFilePath;

  // Gesture tracking
  double _dragOffsetX = 0.0;
  double _dragOffsetY = 0.0;
  final double _cancelThreshold = -80.0;
  final double _lockThreshold = -60.0;

  // Timer
  Timer? _timer;
  Duration _recordingDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.3).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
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

  Future<bool> _ensureMicPermission() async {
    var status = await Permission.microphone.status;

    // Ask for permission if it hasn't been granted yet.
    if (!status.isGranted && !status.isPermanentlyDenied) {
      status = await Permission.microphone.request();
    }

    if (status.isGranted) return true;

    if (!mounted) return false;

    // Denied or permanently denied: recording must not start, and the user
    // needs a clear way to recover. iOS only shows the system prompt once, so
    // a plain denial there is effectively permanent — route both to Settings.
    if (status.isPermanentlyDenied ||
        status.isRestricted ||
        (Platform.isIOS && status.isDenied)) {
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Microphone Permission",
        message:
            "Microphone access is required to record voice messages. "
            "Enable it in Settings to continue.",
        confirmText: "Open Settings",
        cancelText: "Cancel",
        onConfirm: openAppSettings,
        onCancel: () => Navigator.of(context).pop(),
      );
    } else {
      // Plain denial where the system can still re-prompt next time.
      PlatformDialog.showAlertDialog(
        context: context,
        title: "Microphone Permission",
        message:
            "Microphone access is needed to record voice messages. "
            "Please allow it when prompted.",
        confirmText: "OK",
        onConfirm: () => Navigator.of(context).pop(),
      );
    }
    return false;
  }

  Future<bool> _startRecording() async {
    // Recording must not start without microphone permission on any platform.
    final hasPermission = await _ensureMicPermission();
    if (!hasPermission) return false;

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
      await _recorder.start(config, path: path);
      _recordedFilePath = path;

      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() => _recordingDuration += const Duration(seconds: 1));
        }
      });

      _pulseController.repeat(reverse: true);
      widget.onRecordingStarted?.call();

      setState(() => _isRecording = true);
      return true;
    } catch (e) {
      debugPrint("Recording error: $e");
      return false;
    }
  }

  Future<void> _stopAndSend() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _pulseController.reset();
    _timer?.cancel();

    try {
      await _recorder.stop();
      if (_recordedFilePath != null && File(_recordedFilePath!).existsSync()) {
        final bytes = await File(_recordedFilePath!).readAsBytes();
        widget.onAudioRecorded?.call(bytes);
      }
    } catch (e) {
      debugPrint("Stop recording error: $e");
    }

    _resetState();
    widget.onRecordingEnded?.call();
  }

  Future<void> _cancelRecording() async {
    if (!_isRecording) return;

    _pulseController.stop();
    _pulseController.reset();
    _timer?.cancel();

    try {
      await _recorder.cancel();
    } catch (e) {
      debugPrint("Cancel error: $e");
    }

    _resetState();
    widget.onRecordingEnded?.call();
  }

  void _resetState() {
    setState(() {
      _isRecording = false;
      _isLocked = false;
      _isCancelled = false;
      _dragOffsetX = 0;
      _dragOffsetY = 0;
      _recordingDuration = Duration.zero;
      _recordedFilePath = null;
    });
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString();
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return "$minutes:$seconds";
  }

  void _onLongPressStart(LongPressStartDetails details) async {
    final started = await _startRecording();
    if (!started) return;
  }

  void _onLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!_isRecording || _isLocked) return;

    setState(() {
      _dragOffsetX = details.offsetFromOrigin.dx.clamp(_cancelThreshold * 2, 0);
      _dragOffsetY = details.offsetFromOrigin.dy.clamp(_lockThreshold * 2, 0);
    });

    // Check for lock (slide up)
    if (_dragOffsetY <= _lockThreshold && !_isLocked) {
      setState(() => _isLocked = true);
    }

    // Check for cancel (slide left)
    if (_dragOffsetX <= _cancelThreshold && !_isCancelled) {
      _isCancelled = true;
      _cancelRecording();
    }
  }

  void _onLongPressEnd(LongPressEndDetails details) async {
    if (_isLocked) return; // Keep recording if locked
    if (!_isCancelled && _isRecording) {
      await _stopAndSend();
    }
  }

  @override
  Widget build(BuildContext context) {
    // When recording, show the full recording bar
    if (_isRecording) {
      return _buildRecordingBar();
    }

    // Normal state - just show mic button
    return _buildMicButton();
  }

  Widget _buildMicButton() {
    return GestureDetector(
      onLongPressStart: _onLongPressStart,
      onLongPressMoveUpdate: _onLongPressMoveUpdate,
      onLongPressEnd: _onLongPressEnd,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: FitFlexTokens.ink,
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.mic, size: 24, color: Colors.white),
      ),
    );
  }

  Widget _buildRecordingBar() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Recording bar container
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: FitFlexTokens.surface,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Delete button (when locked)
              if (_isLocked)
                GestureDetector(
                  onTap: _cancelRecording,
                  child: Icon(
                    Icons.delete_outline,
                    color: Colors.red.shade400,
                    size: 22,
                  ),
                )
              else
                // Slide to cancel text
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.chevron_left,
                      color: FitFlexTokens.ink.withValues(alpha: 0.4),
                      size: 18,
                    ),
                    Text(
                      'Slide',
                      style: TextStyle(
                        color:
                            FitFlexTokens.ink.withValues(alpha: 0.4),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),

              const SizedBox(width: 12),

              // Pulsing red dot
              AnimatedBuilder(
                animation: _pulseAnimation,
                builder: (context, _) => Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: Colors.red
                        .withValues(alpha: _pulseAnimation.value - 0.3),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 6),

              // Timer
              Text(
                _formatDuration(_recordingDuration),
                style: TextStyle(
                  color: FitFlexTokens.ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),

        const SizedBox(width: 8),

        // Send or Mic button
        if (_isLocked)
          GestureDetector(
            onTap: _stopAndSend,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: FitFlexTokens.peach,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.send, color: Colors.white, size: 20),
            ),
          )
        else
          GestureDetector(
            onLongPressStart: _onLongPressStart,
            onLongPressMoveUpdate: _onLongPressMoveUpdate,
            onLongPressEnd: _onLongPressEnd,
            child: AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, _) => Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.red,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.red.withValues(alpha: 0.3),
                      blurRadius: 6 * _pulseAnimation.value,
                      spreadRadius: 1,
                    ),
                  ],
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 22),
              ),
            ),
          ),
      ],
    );
  }
}
