import 'package:fit_flex_club/src/core/common/theme/app_tokens.dart';
import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:fit_flex_club/src/core/common/services/service_locator.dart';
import 'package:fit_flex_club/src/core/util/api/api_service.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_manager.dart';
import 'package:flutter/foundation.dart';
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

class _AudioMessagePlayerWidgetState extends State<AudioMessagePlayerWidget>
    with WidgetsBindingObserver {
  ManagedAudioPlayer? _managedPlayer;
  Source? _currentSource; // Store the source so we can replay it
  final ValueNotifier<Duration> _duration = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> _position = ValueNotifier(Duration.zero);
  final ValueNotifier<bool> _isPlaying = ValueNotifier(false);
  final ValueNotifier<bool> _loadError = ValueNotifier(false);
  final ValueNotifier<bool> _isInitialized = ValueNotifier(false);
  final ValueNotifier<bool> _isLoading = ValueNotifier(false);
  final ValueNotifier<bool> _isPreparingToPlay = ValueNotifier(false);
  StreamSubscription<Duration>? _positionSubscription;
  StreamSubscription<Duration?>? _durationSubscription;

  @override
  void initState() {
    super.initState();
    // Observe app lifecycle so playback is paused when the app is backgrounded.
    WidgetsBinding.instance.addObserver(this);
    // Lazy initialization: Do not create player here.
    // Player will be created when user taps Play.
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pause audio when the app leaves the foreground so it doesn't keep
    // playing in the background.
    if (state != AppLifecycleState.resumed && _isPlaying.value) {
      AudioPlayerManager().pauseCurrent();
    }
    super.didChangeAppLifecycleState(state);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _durationSubscription?.cancel();
    _durationSubscription = null;

    _duration.dispose();
    _position.dispose();
    _isPlaying.dispose();
    _loadError.dispose();
    _isInitialized.dispose();
    _isLoading.dispose();
    _isPreparingToPlay.dispose();

    if (_managedPlayer != null) {
      try {
        final player = _managedPlayer!.player;
        AudioPlayerManager().unregisterPlayer(_managedPlayer!.id);
        // Stop and release the native session BEFORE disposing. Disposing an
        // audioplayers player without stopping first can leave the audio
        // playing in the background after the widget/page is gone.
        player.stop();
        player.release();
        player.dispose();
      } catch (e) {
        // Ignore dispose errors
      }
      _managedPlayer = null;
    }
    super.dispose();
  }

  void _showErrorSnackbar(String message) {
    // Use debugPrint which can work in release mode if configured
    debugPrint('🔴 Audio Error: $message');

    if (mounted) {
      try {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: Duration(seconds: 4),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'OK',
              textColor: Colors.white,
              onPressed: () {},
            ),
          ),
        );
      } catch (e) {
        // Fallback if ScaffoldMessenger fails
        debugPrint('Failed to show snackbar: $e');
      }
    }
  }

  /// Picks a temp-file extension that matches the *actual* audio container so
  /// iOS AVPlayer can infer the format correctly.
  ///
  /// The recorder produces AAC inside an MP4 container (an `ftyp` box), which
  /// must be `.m4a`. Writing it as `.aac` tells AVFoundation to expect a raw
  /// ADTS elementary stream and fails with
  /// `AVPlayerItem.Status.failed on setSourceUrl` (DarwinAudioError).
  String _extensionForAudio(Uint8List bytes) {
    if (bytes.length >= 8) {
      final header = String.fromCharCodes(bytes.sublist(4, 8));
      if (header == 'ftyp' || header == 'mdat') return 'm4a';
    }
    // Raw ADTS AAC begins with a 0xFFFx sync word.
    if (bytes.length >= 2 && bytes[0] == 0xFF && (bytes[1] & 0xF0) == 0xF0) {
      return 'aac';
    }
    // Default to the MP4 container, which is what this app records.
    return 'm4a';
  }

  Future<File> writeBytesToTempFile(Uint8List bytes, String filename) async {
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$filename');

    debugPrint('📝 Writing audio file: ${file.path}, ${bytes.length} bytes');

    // Write bytes with proper error handling
    try {
      await file.writeAsBytes(bytes, flush: true);
    } catch (e) {
      debugPrint('❌ Error writing bytes to file: $e');
      throw Exception('Failed to write audio file: $e');
    }

    // Verify file was written and is readable
    if (!await file.exists()) {
      throw Exception('Failed to create audio file - file does not exist');
    }

    final fileSize = await file.length();
    if (fileSize == 0) {
      throw Exception('Audio file is empty after writing');
    }

    if (fileSize != bytes.length) {
      debugPrint(
          '⚠️ File size mismatch: expected ${bytes.length}, got $fileSize');
    }

    debugPrint('✅ Audio file created: ${file.path}, size: $fileSize bytes');

    // Verify file is readable and has valid audio header
    try {
      final testBytes = await file.readAsBytes();
      if (testBytes.isEmpty) {
        throw Exception('File is not readable');
      }

      // Check for valid m4a/M4A file header (ftyp box)
      // M4A files start with ftyp box: bytes 4-8 should be "ftyp"
      if (testBytes.length >= 12) {
        final header = String.fromCharCodes(testBytes.sublist(4, 8));
        debugPrint(
            '📋 File header: $header (first 12 bytes: ${testBytes.sublist(0, 12).map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ')})');

        // M4A files should have "ftyp" at offset 4
        if (header != 'ftyp' && header != 'mdat') {
          debugPrint('⚠️ File might not be a valid m4a file - header: $header');
        }
      }
    } catch (e) {
      debugPrint('❌ File is not readable: $e');
      throw Exception('Audio file is not readable: $e');
    }

    return file;
  }

  Future<void> _createAndInitializePlayer() async {
    if (_isLoading.value || _isInitialized.value) return;

    _isLoading.value = true;
    _loadError.value = false;

    try {
      // Create player
      _managedPlayer = AudioPlayerManager().createManagedPlayer(
        widgetKey: widget.key?.toString(),
        onCompleted: () {
          if (mounted) {
            _position.value = Duration.zero;
            _isPlaying.value = false;
            _isPreparingToPlay.value = false;
          }
        },
        onStateChanged: (isPlaying) {
          if (mounted) {
            _isPlaying.value = isPlaying;
            // Clear preparing state when playback actually starts
            if (isPlaying) {
              // Clear any error state since playback is working
              _loadError.value = false;
              // Wait a moment to ensure playback has actually started
              // This prevents the loader from disappearing before audio plays
              Future.delayed(Duration(milliseconds: 200), () {
                if (mounted && _isPlaying.value) {
                  _isPreparingToPlay.value = false;
                  // Ensure error is cleared
                  _loadError.value = false;
                  if (kDebugMode) {
                    print('✅ Playback started, clearing loading indicator');
                  }
                }
              });
            }
          }
        },
      );

      final player = _managedPlayer!.player;
      String? audioPath;
      bool loadedFromBytes = false;

      // Prefer mediaBytes from local DB (faster, works offline, already cached)
      debugPrint(
          '🔍 Audio source check: mediaBytes=${widget.mediaBytes?.length ?? 0} bytes, mediaUrl=${widget.mediaUrl != null ? "available" : "null"}');

      // Check if mediaBytes are actually valid before using them
      if (widget.mediaBytes != null && widget.mediaBytes!.isNotEmpty) {
        // Validate mediaBytes header
        if (widget.mediaBytes!.length >= 12) {
          final header = String.fromCharCodes(widget.mediaBytes!.sublist(4, 8));
          debugPrint('📋 mediaBytes header: $header');
          if (header != 'ftyp' && header != 'mdat') {
            debugPrint(
                '⚠️ Warning: mediaBytes might not be valid m4a - header: $header');
            // Still try to use it, but log the warning
          }
        }
        try {
          loadedFromBytes = true;
          debugPrint(
              '📦 Loading audio from bytes (local DB - preferred), size: ${widget.mediaBytes!.length} bytes');

          // Validate bytes are not empty
          if (widget.mediaBytes!.isEmpty) {
            throw Exception('Audio bytes are empty');
          }

          // Match the extension to the real container (AAC-in-MP4 → .m4a) so
          // iOS AVPlayer can decode it.
          final audioFile = await writeBytesToTempFile(
            widget.mediaBytes!,
            'chat_audio_${DateTime.now().millisecondsSinceEpoch}.${_extensionForAudio(widget.mediaBytes!)}',
          );
          audioPath = audioFile.path;

          debugPrint('📁 Setting audio file path: $audioPath');
          if (!await File(audioPath).exists()) {
            throw Exception('Audio file does not exist at path: $audioPath');
          }

          final fileSize = await File(audioPath).length();
          if (fileSize == 0) {
            throw Exception('Audio file is empty');
          }

          debugPrint('✅ File verified: exists=true, size=$fileSize bytes');

          // Set the file source using audioplayers (uses ExoPlayer on Android - better codec support)
          // Add delay to ensure file system is ready
          await Future.delayed(Duration(milliseconds: 100));

          try {
            // Use UrlSource with file:// URI for local files
            _currentSource = UrlSource(Uri.file(audioPath).toString());
            await player.setSource(_currentSource!);
            debugPrint('✅ File path set successfully: $audioPath');
          } catch (error) {
            debugPrint('❌ Error setting file source: $error');
            throw Exception('Failed to set audio file path: $error');
          }
        } catch (e) {
          debugPrint('❌ Error writing/loading audio file from bytes: $e');
          debugPrint('🔄 Falling back to URL if available...');
          loadedFromBytes = false;
          // Continue to URL loading below
        }
      }

      // Fallback to URL if mediaBytes not available or failed
      if (!loadedFromBytes &&
          widget.mediaUrl != null &&
          widget.mediaUrl!.isNotEmpty) {
        try {
          audioPath = widget.mediaUrl!;
          debugPrint('🌐 Loading audio from URL (fallback): $audioPath');

          // Download URL to temp file first (more reliable than streaming on Android)
          try {
            debugPrint('📥 Downloading audio from URL to temp file...');
            final apiService = getIt<ApiService>();
            final bytes =
                await apiService.getUint8ListFromNetworkUrl(audioPath);

            if (bytes == null || bytes.isEmpty) {
              throw Exception('Downloaded audio bytes are empty');
            }

            debugPrint(
                '✅ Downloaded ${bytes.length} bytes, writing to temp file...');

            // Validate downloaded bytes before writing
            if (bytes.length < 12) {
              throw Exception(
                  'Downloaded audio file is too small (${bytes.length} bytes)');
            }

            // Check file header to verify it's a valid audio file
            final header = String.fromCharCodes(bytes.sublist(4, 8));
            final firstBytes = bytes
                .sublist(0, 12)
                .map((b) => b.toRadixString(16).padLeft(2, '0'))
                .join(' ');
            debugPrint('📋 Downloaded file header: $header, hex: $firstBytes');

            if (header != 'ftyp' && header != 'mdat') {
              debugPrint(
                  '⚠️ Warning: Downloaded file might not be a valid m4a file - header: $header');
              // Continue anyway - might still work
            }

            // Match the extension to the real container (AAC-in-MP4 → .m4a) so
            // iOS AVPlayer can decode it.
            final audioFile = await writeBytesToTempFile(
              bytes,
              'chat_audio_url_${DateTime.now().millisecondsSinceEpoch}.${_extensionForAudio(bytes)}',
            );
            audioPath = audioFile.path;

            debugPrint('📁 Setting downloaded audio file path: $audioPath');

            // Verify file exists and is readable
            if (!await File(audioPath).exists()) {
              throw Exception(
                  'Downloaded audio file does not exist at path: $audioPath');
            }

            final fileSize = await File(audioPath).length();
            if (fileSize == 0) {
              throw Exception('Downloaded audio file is empty');
            }

            if (fileSize != bytes.length) {
              debugPrint(
                  '⚠️ File size mismatch: expected ${bytes.length}, got $fileSize');
            }

            debugPrint(
                '✅ Downloaded file verified: exists=true, size=$fileSize bytes');

            // Verify file is actually readable and has valid content
            final verifyBytes = await File(audioPath).readAsBytes();
            if (verifyBytes.isEmpty || verifyBytes.length != bytes.length) {
              throw Exception(
                  'Downloaded file verification failed - file corrupted');
            }

            // Add delay to ensure file system is ready
            await Future.delayed(Duration(milliseconds: 200));

            // Set source using audioplayers (uses ExoPlayer on Android - better codec support)
            try {
              // Use UrlSource with file:// URI for local files
              _currentSource = UrlSource(Uri.file(audioPath).toString());
              await player.setSource(_currentSource!);
              debugPrint('✅ Downloaded file path set successfully: $audioPath');
            } catch (error) {
              debugPrint('❌ Error setting downloaded file source: $error');

              // Fallback: try direct URL streaming
              debugPrint('🔄 Trying direct URL streaming as fallback...');
              try {
                _currentSource = UrlSource(widget.mediaUrl!);
                await player.setSource(_currentSource!);
                debugPrint('✅ URL streaming set successfully');
              } catch (urlError) {
                debugPrint(
                    '❌ All methods failed. File: $error, URL: $urlError');
                throw Exception(
                    'Failed to load audio from URL. All methods failed.');
              }
            }
          } catch (downloadError) {
            debugPrint(
                '❌ Error downloading/setting audio from URL: $downloadError');
            rethrow;
          }
        } catch (urlError) {
          debugPrint('❌ Error loading from URL: $urlError');
          if (mounted) {
            _isLoading.value = false;
            _showErrorSnackbar('Failed to load audio: ${urlError.toString()}');
          }
          return;
        }
      } else if (!loadedFromBytes) {
        // No mediaBytes and no URL available
        debugPrint('❌ No audio source available (no mediaBytes or mediaUrl)');
        if (mounted) {
          _isLoading.value = false;
          _showErrorSnackbar('No audio source available');
        }
        return;
      }

      // Wait for duration to be available (audioplayers loads async)
      Duration duration = Duration.zero;
      try {
        final fetchedDuration = await player.getDuration();
        if (fetchedDuration != null) {
          duration = fetchedDuration;
        } else {
          // Wait a bit for duration to load
          await Future.delayed(Duration(milliseconds: 500));
          final retryDuration = await player.getDuration();
          if (retryDuration != null) {
            duration = retryDuration;
          }
        }
      } catch (e) {
        debugPrint('⚠️ Could not get duration immediately: $e');
        duration = Duration.zero;
      }

      if (mounted) {
        _duration.value = duration;
        _isInitialized.value = true;
        _isLoading.value = false;
        // Clear any error state when successfully initialized
        _loadError.value = false;

        // Cancel previous subscriptions if any
        await _positionSubscription?.cancel();
        await _durationSubscription?.cancel();

        // Listen to position updates
        _positionSubscription = player.onPositionChanged.listen((pos) {
          if (mounted) _position.value = pos;
        });

        // Listen to duration updates
        _durationSubscription = player.onDurationChanged.listen((d) {
          if (mounted && d != _duration.value) {
            _duration.value = d;
          }
        });

        // Register player first (this will pause any currently playing audio)
        final manager = AudioPlayerManager();
        await manager.registerPlayer(_managedPlayer!);

        // With audioplayers, source is already set, so we can play/resume
        // Play will be triggered in _togglePlayback when user taps play button
        // No need to auto-play here
      }
    } catch (e, stackTrace) {
      debugPrint('🔴 Error loading audio: $e');
      debugPrint('🔴 Stack trace: $stackTrace');
      debugPrint('🔴 MediaBytes: ${widget.mediaBytes?.length ?? 0} bytes');
      debugPrint('🔴 MediaUrl: ${widget.mediaUrl ?? "null"}');
      debugPrint('🔴 Player state: ${_managedPlayer?.player.state ?? "null"}');

      if (mounted) {
        _isLoading.value = false;
        _isInitialized.value = false;
        _showErrorSnackbar('Failed to load audio: ${e.toString()}');
        // Cleanup on error
        if (_managedPlayer != null) {
          try {
            AudioPlayerManager().unregisterPlayer(_managedPlayer!.id);
            await _managedPlayer!.player.dispose();
          } catch (_) {}
          _managedPlayer = null;
        }
      }
    }
  }

  Future<void> _togglePlayback() async {
    // If not initialized, create and initialize the player (lazy loading)
    // Then automatically play after initialization completes
    if (!_isInitialized.value) {
      if (!_isLoading.value) {
        // Show loading indicator immediately
        if (mounted) {
          _isPreparingToPlay.value = true;
        }
        // Wait for initialization to complete
        await _createAndInitializePlayer();
        // After initialization, proceed to play logic below
        // Don't return here - let it fall through to play
      } else {
        // Already loading, just return
        return;
      }
    }

    if (_managedPlayer == null || _currentSource == null) {
      _isPreparingToPlay.value = false;
      return;
    }

    final manager = AudioPlayerManager();
    final player = _managedPlayer!.player;

    if (_isPlaying.value) {
      // Pause playback
      try {
        await player.pause();
      } catch (e) {
        debugPrint('Error pausing audio: $e');
      }
      manager.unregisterPlayer(_managedPlayer!.id);
    } else {
      // Play playback
      // Show loading indicator when preparing to play (if not already shown)
      if (mounted && !_isPreparingToPlay.value) {
        _isPreparingToPlay.value = true;
      }

      try {
        // Register player first (pauses any currently playing audio)
        await manager.registerPlayer(_managedPlayer!);

        // Play the audio - use play() with the stored source to ensure it starts
        if (mounted) {
          try {
            await player.play(_currentSource!);
            // Wait briefly to ensure playback actually starts before clearing loader
            await Future.delayed(Duration(milliseconds: 200));
            // If playback didn't start, clear loading anyway
            if (mounted && !_isPlaying.value) {
              _isPreparingToPlay.value = false;
            }
          } catch (e) {
            debugPrint('Error playing audio: $e');
            if (mounted) {
              _isPreparingToPlay.value = false;
              // Check if playback actually failed and show snackbar
              Future.delayed(Duration(milliseconds: 300), () {
                if (mounted && !_isPlaying.value) {
                  _showErrorSnackbar('Failed to play audio: ${e.toString()}');
                }
              });
            }
          }
        }

        // Set a timeout fallback to clear loading if playback doesn't start
        Future.delayed(Duration(seconds: 3), () {
          if (mounted && _isPreparingToPlay.value && !_isPlaying.value) {
            // Playback didn't start, clear loading indicator
            _isPreparingToPlay.value = false;
          }
        });
      } catch (e) {
        // Outer catch - show error snackbar for critical failures
        debugPrint('Error in _togglePlayback: $e');
        if (mounted) {
          _isPreparingToPlay.value = false;
          // Check if playback is actually working
          // The onStateChanged callback will handle clearing the loader if playback succeeds
          Future.delayed(Duration(milliseconds: 500), () {
            if (mounted && !_isPlaying.value && !_isPreparingToPlay.value) {
              // Show error snackbar if playback definitely didn't start
              _showErrorSnackbar('Failed to start playback: ${e.toString()}');
            }
          });
        }
      }
    }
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
        ? FitFlexTokens.peach.withValues(alpha: 0.8)
        : FitFlexTokens.ink.withValues(alpha: 0.7);
    final iconColor = widget.isCurrentUser
        ? FitFlexTokens.ink
        : FitFlexTokens.ink;
    final sliderActiveColor = widget.isCurrentUser
        ? FitFlexTokens.ink
        : FitFlexTokens.onStrong;
    final sliderInactiveColor = widget.isCurrentUser
        ? FitFlexTokens.ink.withValues(alpha: 0.3)
        : FitFlexTokens.onStrong.withValues(alpha: 0.3);
    final timestampColor = widget.isCurrentUser
        ? FitFlexTokens.ink.withValues(alpha: 0.8)
        : FitFlexTokens.surface.withValues(alpha: 0.7);

    // Don't show error widget - always show the player UI
    // Errors will be shown via snackbars instead

    // Show play button when not initialized (lazy loading)
    // Show loading indicator only when actively loading
    return ValueListenableBuilder<bool>(
      valueListenable: _isInitialized,
      builder: (context, isInitialized, _) {
        if (!isInitialized) {
          return ValueListenableBuilder<bool>(
            valueListenable: _isLoading,
            builder: (context, isLoading, _) {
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
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Play/Loading Button
                    GestureDetector(
                      onTap: isLoading ? null : _togglePlayback,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: iconColor,
                          shape: BoxShape.circle,
                        ),
                        child: isLoading
                            ? Center(
                                child: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.play_arrow,
                                color: Colors.white,
                                size: 24,
                              ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Placeholder waveform
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            height: 32,
                            child: CustomPaint(
                              size: const Size(double.infinity, 32),
                              painter: WaveformPainter(
                                progress: 0.0,
                                activeColor: sliderActiveColor,
                                inactiveColor: sliderInactiveColor,
                                barCount: 30,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '--:--',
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
            },
          );
        }

        // Initialized state - show full player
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
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 2,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Play/Pause Button
              ValueListenableBuilder<bool>(
                valueListenable: _isPreparingToPlay,
                builder: (context, isPreparingToPlay, _) {
                  return ValueListenableBuilder<bool>(
                    valueListenable: _isPlaying,
                    builder: (context, isPlaying, _) {
                      return GestureDetector(
                        onTap: isPreparingToPlay ? null : _togglePlayback,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: iconColor,
                            shape: BoxShape.circle,
                          ),
                          child: isPreparingToPlay
                              ? Center(
                                  child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  ),
                                )
                              : Icon(
                                  isPlaying ? Icons.pause : Icons.play_arrow,
                                  color: Colors.white,
                                  size: 24,
                                ),
                        ),
                      );
                    },
                  );
                },
              ),
              const SizedBox(width: 8),

              // Waveform/Slider + Duration + Timestamp
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Waveform visualization with progress
                    ValueListenableBuilder<Duration>(
                      valueListenable: _duration,
                      builder: (context, duration, _) {
                        return ValueListenableBuilder<Duration>(
                          valueListenable: _position,
                          builder: (context, position, _) {
                            return ValueListenableBuilder<bool>(
                              valueListenable: _isInitialized,
                              builder: (context, isInitialized, _) {
                                return GestureDetector(
                                  onTapDown: (details) async {
                                    if (duration.inMilliseconds > 0 &&
                                        _managedPlayer != null &&
                                        isInitialized &&
                                        _isInitialized.value) {
                                      try {
                                        final box = context.findRenderObject()
                                            as RenderBox;
                                        final localX = details.localPosition.dx;
                                        final width = box.size.width -
                                            56 -
                                            8; // Account for button and padding
                                        final percent =
                                            (localX / width).clamp(0.0, 1.0);
                                        final seekPosition = Duration(
                                          milliseconds:
                                              (duration.inMilliseconds *
                                                      percent)
                                                  .toInt(),
                                        );

                                        // Ensure seek position is within valid range
                                        if (seekPosition.inMilliseconds < 0 ||
                                            seekPosition.inMilliseconds >
                                                duration.inMilliseconds) {
                                          return;
                                        }

                                        // Seek with timeout to prevent hanging
                                        await _managedPlayer!.player
                                            .seek(seekPosition)
                                            .timeout(
                                          Duration(seconds: 5),
                                          onTimeout: () {
                                            debugPrint(
                                                '⚠️ Seek operation timed out');
                                          },
                                        );
                                      } catch (e) {
                                        debugPrint('❌ Error seeking audio: $e');
                                        // Don't show error to user - just log it
                                      }
                                    }
                                  },
                                  child: SizedBox(
                                    height: 32,
                                    child: CustomPaint(
                                      size: const Size(double.infinity, 32),
                                      painter: WaveformPainter(
                                        progress: duration.inMilliseconds > 0
                                            ? position.inMilliseconds /
                                                duration.inMilliseconds
                                            : 0.0,
                                        activeColor: sliderActiveColor,
                                        inactiveColor: sliderInactiveColor,
                                        barCount: 30,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),

                    // Duration and Timestamp row
                    ValueListenableBuilder<bool>(
                      valueListenable: _isPlaying,
                      builder: (context, isPlaying, _) {
                        return ValueListenableBuilder<Duration>(
                          valueListenable: _position,
                          builder: (context, position, _) {
                            return ValueListenableBuilder<Duration>(
                              valueListenable: _duration,
                              builder: (context, duration, _) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isPlaying
                                            ? _formatDuration(position)
                                            : _formatDuration(duration),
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
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
