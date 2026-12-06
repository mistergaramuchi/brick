import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

enum BrickPlacementFeedback { normal, milestone, foundation }

class BrickFeedbackService {
  const BrickFeedbackService._();

  static final AudioPlayer _player = AudioPlayer(playerId: 'brick_place');
  static Future<Uint8List>? _soundBytes;

  static Future<void> brickPlaced({
    BrickPlacementFeedback feedback = BrickPlacementFeedback.normal,
  }) {
    switch (feedback) {
      case BrickPlacementFeedback.normal:
        unawaited(HapticFeedback.lightImpact());
        break;
      case BrickPlacementFeedback.milestone:
        unawaited(HapticFeedback.mediumImpact());
        break;
      case BrickPlacementFeedback.foundation:
        unawaited(HapticFeedback.heavyImpact());
        unawaited(
          Future<void>.delayed(
            const Duration(milliseconds: 140),
            HapticFeedback.selectionClick,
          ),
        );
        break;
    }
    unawaited(playBrickPlacedSound());
    return Future.value();
  }

  static Future<void> playBrickPlacedSound() async {
    try {
      await _player.stop();
      await _player.play(BytesSource(await _loadSoundBytes()));
    } catch (_) {
      await SystemSound.play(SystemSoundType.click);
    }
  }

  static Future<Uint8List> _loadSoundBytes() {
    return _soundBytes ??= rootBundle.load('lib/other/brick.wav').then((data) {
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    });
  }
}
