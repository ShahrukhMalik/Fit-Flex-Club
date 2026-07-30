import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/widgets.dart';

class ManagedAudioPlayer {
  final String id;
  final AudioPlayer player;

  ManagedAudioPlayer({required this.id, required this.player});
}

class AudioPlayerManager {
  static final AudioPlayerManager _instance = AudioPlayerManager._internal();
  factory AudioPlayerManager() => _instance;
  AudioPlayerManager._internal();

  ManagedAudioPlayer? _currentPlayer;

  ManagedAudioPlayer createManagedPlayer({
    required void Function() onCompleted,
    required void Function(bool isPlaying) onStateChanged,
    String? widgetKey,
  }) {
    final player = AudioPlayer();
    final id = widgetKey ?? UniqueKey().toString();

    // Listen to player state changes
    player.onPlayerStateChanged.listen((state) {
      final isPlaying = state == PlayerState.playing;
      onStateChanged(isPlaying);
    });

    // Listen to completion
    player.onPlayerComplete.listen((_) {
      player.seek(Duration.zero);
      player.stop();
      onStateChanged(false);
      onCompleted();
      unregisterPlayer(id);
    });

    final managed = ManagedAudioPlayer(id: id, player: player);
    return managed;
  }

  Future<void> registerPlayer(ManagedAudioPlayer managed) async {
    if (_currentPlayer != null && _currentPlayer!.id != managed.id) {
      try {
        await _currentPlayer!.player.pause();
      } catch (e) {
        // Ignore pause errors
      }
    }
    _currentPlayer = managed;
  }

  void unregisterPlayer(String playerId) {
    if (_currentPlayer?.id == playerId) {
      _currentPlayer = null;
    }
  }

  /// Pauses the currently playing audio (e.g. when the app is backgrounded)
  /// while keeping it registered so it can be resumed.
  Future<void> pauseCurrent() async {
    try {
      await _currentPlayer?.player.pause();
    } catch (_) {
      // Ignore pause errors
    }
  }

  /// Stops the currently playing audio and clears it (e.g. when the chat
  /// screen is left) so nothing keeps playing in the background.
  Future<void> stopCurrent() async {
    final current = _currentPlayer;
    _currentPlayer = null;
    if (current != null) {
      try {
        await current.player.stop();
      } catch (_) {
        // Ignore stop errors
      }
    }
  }

  bool isCurrentPlayer(String playerId) => _currentPlayer?.id == playerId;
}
