import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../game/world.dart';

/// Efeitos sonoros (gerados por tools/sfx.ts — sem arquivos de terceiros). Os sons
/// misturam com a música do jogador e respeitam o modo silencioso do iPhone.
class Sfx {
  Sfx();

  static const _files = <String, (String, int, double)>{
    // nome: (arquivo, vozes simultâneas, volume)
    'shot': ('sfx/shot.wav', 3, 0.22),
    'hit': ('sfx/hit.wav', 3, 0.35),
    'explode': ('sfx/explode.wav', 4, 0.6),
    'big': ('sfx/big_explode.wav', 2, 0.8),
    'power': ('sfx/power.wav', 2, 0.7),
    'coin': ('sfx/coin.wav', 4, 0.45),
    'shield': ('sfx/shield.wav', 1, 0.7),
    'playerHit': ('sfx/player_hit.wav', 1, 0.9),
    'warning': ('sfx/warning.wav', 1, 0.8),
    'nova': ('sfx/nova.wav', 1, 0.9),
    'victory': ('sfx/victory.wav', 1, 0.8),
    'defeat': ('sfx/defeat.wav', 1, 0.8),
    'click': ('sfx/click.wav', 2, 0.5),
  };

  final _pools = <String, AudioPool>{};
  final _volumes = <String, double>{};
  final _lastPlayed = <String, int>{};
  bool enabled = true;
  bool haptics = true;
  bool _loading = false;

  Future<void> load() async {
    if (_loading) return;
    _loading = true;
    try {
      await AudioPlayer.global.setAudioContext(AudioContextConfig(
        focus: AudioContextConfigFocus.mixWithOthers,
        respectSilence: true,
      ).build());
    } catch (_) {}
    for (final entry in _files.entries) {
      final (path, voices, volume) = entry.value;
      try {
        _pools[entry.key] = await AudioPool.createFromAsset(
          path: path,
          maxPlayers: voices,
          playerMode: kIsWeb ? PlayerMode.mediaPlayer : PlayerMode.lowLatency,
        );
        _volumes[entry.key] = volume;
      } catch (e) {
        debugPrint('sfx $path: $e');
      }
    }
  }

  /// Toca um som; [minGapMs] evita metralhar o mesmo som várias vezes no mesmo instante.
  void play(String name, {int minGapMs = 40}) {
    if (!enabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - (_lastPlayed[name] ?? 0) < minGapMs) return;
    _lastPlayed[name] = now;
    final pool = _pools[name];
    if (pool == null) return;
    unawaited(pool.start(volume: _volumes[name] ?? 1).then((_) {}, onError: (_) {}));
  }

  void click() {
    play('click');
    if (haptics) HapticFeedback.selectionClick();
  }

  /// Sons e vibrações dos eventos de um quadro da partida.
  void handle(List<GameEvent> events) {
    for (final e in events) {
      switch (e) {
        case GameEvent.shot:
          play('shot', minGapMs: 110);
        case GameEvent.hit:
          play('hit', minGapMs: 70);
        case GameEvent.explode:
          play('explode', minGapMs: 50);
        case GameEvent.bigExplode:
          play('big', minGapMs: 90);
          _vibrate(HapticFeedback.lightImpact);
        case GameEvent.power:
        case GameEvent.drones:
          play('power');
          _vibrate(HapticFeedback.selectionClick);
        case GameEvent.coin:
          play('coin', minGapMs: 45);
        case GameEvent.shield:
          play('shield');
        case GameEvent.shieldBreak:
          play('hit');
          _vibrate(HapticFeedback.mediumImpact);
        case GameEvent.playerHit:
          play('playerHit');
          _vibrate(HapticFeedback.heavyImpact);
        case GameEvent.warning:
          play('warning');
          _vibrate(HapticFeedback.mediumImpact);
        case GameEvent.bossDown:
          play('big');
          play('victory');
          _vibrate(HapticFeedback.heavyImpact);
        case GameEvent.nova:
          play('nova');
          _vibrate(HapticFeedback.heavyImpact);
        case GameEvent.victory:
          play('victory', minGapMs: 1500);
        case GameEvent.defeat:
          play('defeat');
      }
    }
  }

  void _vibrate(Future<void> Function() fn) {
    if (haptics && !kIsWeb) fn();
  }
}
