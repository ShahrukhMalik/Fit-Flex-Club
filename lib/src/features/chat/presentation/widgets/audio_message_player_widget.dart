import 'dart:async';
import 'dart:io';

import 'package:fit_flex_club/src/core/common/theme/basic_theme.dart';
import 'package:fit_flex_club/src/features/chat/presentation/widgets/audio_manager.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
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
  ManagedAudioPlayer? _managedPlayer;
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
    // Lazy initialization: Do not create player here.
    // Player will be created when user taps Play.
  }

  @override
  void dispose() {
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
        AudioPlayerManager().unregisterPlayer(_managedPlayer!.id);
        _managedPlayer!.player.dispose();
      } catch (e) {
        // Ignore dispose errors
      }
      _managedPlayer = null;
    }
    super.dispose();
  }

  Future<File> writeBytesToTempFile(Uint8List bytes, String filename) async {
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);
    
    // Verify file was written and is readable
    if (!await file.exists()) {
      throw Exception('Failed to create audio file');
    }
    
    final fileSize = await file.length();
    if (fileSize == 0) {
      throw Exception('Audio file is empty');
    }
    
    if (kDebugMode) {
      print('✅ Audio file created: ${file.path}, size: $fileSize bytes');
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
              // Wait a moment to ensure playback has actually started
              // This prevents the loader from disappearing before audio plays
              Future.delayed(Duration(milliseconds: 200), () {
                if (mounted && _isPlaying.value) {
                  _isPreparingToPlay.value = false;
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
      String? path;

      // Check if we have mediaBytes first (preferred - from local DB)
      if (widget.mediaBytes != null && widget.mediaBytes!.isNotEmpty) {
        try {
          if (kDebugMode) {
            print('📦 Loading audio from bytes (local DB), size: ${widget.mediaBytes!.length} bytes');
          }
          
          // Validate bytes are not empty
          if (widget.mediaBytes!.isEmpty) {
            throw Exception('Audio bytes are empty');
          }
          
          final audioFile = await writeBytesToTempFile(
            widget.mediaBytes!,
            'chat_audio_${DateTime.now().millisecondsSinceEpoch}.m4a',
          );
          path = audioFile.path;
          
          if (kDebugMode) {
            print('📁 Setting audio file path: $path');
          }
          
          // Verify file exists and is readable before setting
          if (!await File(path).exists()) {
            throw Exception('Audio file does not exist at path: $path');
          }
          
          final fileSize = await File(path).length();
          if (fileSize == 0) {
            throw Exception('Audio file is empty');
          }
          
          if (kDebugMode) {
            print('✅ File verified: exists=true, size=$fileSize bytes');
          }
          
          // Set the file path and wait for it to be set
          await player.setFilePath(path);
          
          if (kDebugMode) {
            print('✅ File path set successfully, processing state: ${player.processingState}');
          }
        } catch (e) {
          if (kDebugMode) {
            print('❌ Error writing/loading audio file: $e');
            print('🔄 Attempting fallback to URL if available...');
          }
          
          // Fallback: try loading from URL if bytes failed
          if (widget.mediaUrl != null && widget.mediaUrl!.isNotEmpty) {
            try {
              path = widget.mediaUrl!;
              if (kDebugMode) {
                print('🌐 Fallback: Loading audio from URL: $path');
              }
              await player.setUrl(path);
            } catch (urlError) {
              if (kDebugMode) {
                print('❌ Fallback URL also failed: $urlError');
              }
              if (mounted) {
                _loadError.value = true;
                _isLoading.value = false;
              }
              return;
            }
          } else {
            if (mounted) {
              _loadError.value = true;
              _isLoading.value = false;
            }
            return;
          }
        }
      } else if (widget.mediaUrl != null && widget.mediaUrl!.isNotEmpty) {
        // Fallback: Load from URL if mediaBytes not available
        path = widget.mediaUrl!;
        if (kDebugMode) {
          print('🌐 Loading audio from URL (mediaBytes not in DB): $path');
          print('⚠️ Note: This should only happen if mediaBytes were not stored in local DB');
        }
        try {
          await player.setUrl(path);
        } catch (e) {
          if (kDebugMode) {
            print('❌ Error loading audio from URL: $e');
          }
          if (mounted) {
            _loadError.value = true;
            _isLoading.value = false;
          }
          return;
        }
      } else {
        if (kDebugMode) {
          print('❌ No audio source available (mediaBytes and mediaUrl are both null)');
        }
        if (mounted) {
          _loadError.value = true;
          _isLoading.value = false;
        }
        return;
      }

      // Wait for the player to be ready before proceeding
      try {
        if (kDebugMode) {
          print('⏳ Waiting for player to be ready...');
          print('Current state: ${player.processingState}');
        }
        
        await player.playerStateStream
            .where((state) {
              if (kDebugMode) {
                print('Player state: ${state.processingState}, playing: ${state.playing}');
              }
              return state.processingState == ProcessingState.ready;
            })
            .timeout(Duration(seconds: 5))
            .first;
            
        if (kDebugMode) {
          print('✅ Player is ready');
        }
      } catch (e) {
        if (kDebugMode) {
          print('⏱️ Timeout waiting for player to be ready: $e');
          print('Current processing state: ${player.processingState}');
        }
        // Check if player is in an error state
        if (player.processingState == ProcessingState.idle) {
          if (kDebugMode) {
            print('❌ Player is idle, likely failed to load audio');
          }
          if (mounted) {
            _loadError.value = true;
            _isLoading.value = false;
            _isInitialized.value = false;
          }
          return;
        }
        // Continue anyway - player might still work
      }

      // Wait for duration to be available
      Duration? duration = player.duration;
      if (duration == null) {
        try {
          final d = await player.durationStream
              .where((d) => d != null)
              .timeout(Duration(seconds: 2))
              .first;
          duration = d;
        } catch (e) {
          duration = player.duration ?? Duration.zero;
        }
      }

      if (mounted) {
        _duration.value = duration ?? Duration.zero;
        _isInitialized.value = true;
        _isLoading.value = false;

        // Cancel previous subscriptions if any
        await _positionSubscription?.cancel();
        await _durationSubscription?.cancel();

        // Listen to position updates
        _positionSubscription = player.positionStream.listen((pos) {
          if (mounted) _position.value = pos;
        });

        // Listen to duration updates
        _durationSubscription = player.durationStream.listen((d) {
          if (d != null && mounted && d != _duration.value) {
            _duration.value = d;
          }
        });

        // Register player first (this will pause any currently playing audio)
        final manager = AudioPlayerManager();
        await manager.registerPlayer(_managedPlayer!);
        
        // Check if player is already ready
        if (player.processingState == ProcessingState.ready) {
          // Player is ready, play immediately
          if (mounted) {
            try {
              await player.play();
              // Wait a moment to ensure playback actually starts before clearing loading
              await Future.delayed(Duration(milliseconds: 150));
              // Check if playback actually started
              if (mounted && !_isPlaying.value) {
                // Playback didn't start, clear loading anyway
                _isPreparingToPlay.value = false;
              }
            } catch (e) {
              print('Error playing audio: $e');
              if (mounted) {
                _isPreparingToPlay.value = false;
                _loadError.value = true;
                _isInitialized.value = false;
              }
            }
          }
        } else {
          // Wait for player to be ready
          try {
            await player.playerStateStream
                .where((state) => 
                    state.processingState == ProcessingState.ready ||
                    state.processingState == ProcessingState.buffering)
                .timeout(Duration(seconds: 3))
                .first;
            
            // Double check it's ready before playing
            if (mounted && player.processingState == ProcessingState.ready) {
              try {
                await player.play();
              } catch (e) {
                print('Error playing audio: $e');
                if (mounted) {
                  _loadError.value = true;
                  _isInitialized.value = false;
                }
              }
            }
          } catch (e) {
            // Timeout or error - try playing anyway if player seems usable
            print('Timeout waiting for player ready, attempting to play anyway: $e');
            if (mounted) {
              try {
                final state = player.processingState;
                if (state == ProcessingState.ready || 
                    state == ProcessingState.buffering ||
                    state == ProcessingState.idle) {
                  await player.play();
                } else {
                  // Player not in a playable state
                  _loadError.value = true;
                  _isInitialized.value = false;
                }
              } catch (playError) {
                print('Error playing after timeout: $playError');
                if (mounted) {
                  _loadError.value = true;
                  _isInitialized.value = false;
                }
              }
            }
          }
        }
      }
    } catch (e) {
      print('Error loading audio: $e');
      if (mounted) {
        _loadError.value = true;
        _isLoading.value = false;
        _isInitialized.value = false;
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
    if (!_isInitialized.value) {
      if (!_isLoading.value) {
        _createAndInitializePlayer();
      }
      return;
    }

    if (_managedPlayer == null) return;

    final manager = AudioPlayerManager();
    final player = _managedPlayer!.player;

    if (_isPlaying.value) {
      try {
        await player.pause();
      } catch (e) {
        print('Error pausing audio: $e');
      }
      manager.unregisterPlayer(_managedPlayer!.id);
    } else {
      // Show loading indicator when preparing to play
      if (mounted) {
        _isPreparingToPlay.value = true;
      }

      try {
        // Register player first (pauses any currently playing audio)
        await manager.registerPlayer(_managedPlayer!);
        
        // Check if player is already ready
        if (player.processingState == ProcessingState.ready) {
          // Player is ready, play immediately
          if (mounted) {
            try {
              await player.play();
              // Wait briefly to ensure playback actually starts before clearing loader
              await Future.delayed(Duration(milliseconds: 200));
              // If playback didn't start, clear loading anyway
              if (mounted && !_isPlaying.value) {
                _isPreparingToPlay.value = false;
              }
            } catch (e) {
              print('Error playing audio: $e');
              if (mounted) {
                _isPreparingToPlay.value = false;
                _loadError.value = true;
              }
            }
          }
        } else {
          // Wait a brief moment and check again (player might become ready quickly)
          await Future.delayed(Duration(milliseconds: 100));
          
          // Check if player became ready during the brief delay
          if (player.processingState == ProcessingState.ready) {
            if (mounted) {
              try {
                await player.play();
                // Wait briefly to ensure playback actually starts
                await Future.delayed(Duration(milliseconds: 200));
                // If playback didn't start, clear loading anyway
                if (mounted && !_isPlaying.value) {
                  _isPreparingToPlay.value = false;
                }
              } catch (e) {
                print('Error playing audio: $e');
                if (mounted) {
                  _isPreparingToPlay.value = false;
                  _loadError.value = true;
                }
              }
            }
          } else {
            // Wait for player to be ready via stream, but don't fail if timeout
            try {
              await player.playerStateStream
                  .where((state) => 
                      state.processingState == ProcessingState.ready ||
                      state.processingState == ProcessingState.buffering)
                  .timeout(Duration(seconds: 2))
                  .first;
              
              // Double check it's ready before playing
              if (mounted && player.processingState == ProcessingState.ready) {
                await player.play();
                // Wait a moment to ensure playback actually starts
                await Future.delayed(Duration(milliseconds: 150));
                // Check if playback actually started
                if (mounted && !_isPlaying.value) {
                  // Playback didn't start, clear loading anyway
                  _isPreparingToPlay.value = false;
                }
              }
            } catch (e) {
              // Timeout or error - try playing anyway if player seems usable
              if (mounted) {
                try {
                  // Check if player is in a playable state
                  final state = player.processingState;
                  if (state == ProcessingState.ready || 
                      state == ProcessingState.buffering ||
                      state == ProcessingState.idle) {
                    await player.play();
                    // Wait a moment to ensure playback actually starts
                    await Future.delayed(Duration(milliseconds: 150));
                    // Check if playback actually started
                    if (mounted && !_isPlaying.value) {
                      // Playback didn't start, clear loading anyway
                      _isPreparingToPlay.value = false;
                    }
                  } else {
                    // Player not ready, clear loading
                    _isPreparingToPlay.value = false;
                  }
                } catch (playError) {
                  print('Error playing after timeout: $playError');
                  _isPreparingToPlay.value = false;
                }
              }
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
        if (mounted) {
          _isPreparingToPlay.value = false;
          _loadError.value = true;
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

    return ValueListenableBuilder<bool>(
      valueListenable: _loadError,
      builder: (context, loadError, _) {
        if (loadError) {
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
                          color: Colors.black.withOpacity(0.05),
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
                              onTapDown: (details) {
                                if (duration.inMilliseconds > 0 && 
                                    _managedPlayer != null && 
                                    isInitialized) {
                                  final box = context.findRenderObject() as RenderBox;
                                  final localX = details.localPosition.dx;
                                  final width = box.size.width -
                                      56 -
                                      8; // Account for button and padding
                                  final percent = (localX / width).clamp(0.0, 1.0);
                                  final seekPosition = Duration(
                                    milliseconds:
                                        (duration.inMilliseconds * percent).toInt(),
                                  );
                                  _managedPlayer!.player.seek(seekPosition);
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
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
