import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../progress/progress_controller.dart';

/// المؤثرات الصوتية (ملفات WAV أصلية في assets/sounds).
enum SoundEffect {
  correct('sounds/correct.wav'),
  complete('sounds/complete.wav');

  const SoundEffect(this.asset);
  final String asset;
}

/// واجهة التشغيل. تُستبدل في الاختبارات بنسخة وهمية.
abstract class SoundService {
  Future<void> play(SoundEffect effect);
}

class AudioPlayersSoundService implements SoundService {
  final _player = AudioPlayer()..setReleaseMode(ReleaseMode.stop);

  @override
  Future<void> play(SoundEffect effect) async {
    try {
      await _player.stop();
      await _player.play(AssetSource(effect.asset), volume: 0.7);
    } catch (e) {
      debugPrint('تعذّر تشغيل الصوت: $e'); // الصوت إضافة، ما نكسر الدرس عشانه
    }
  }
}

/// ما يسوّي شي (الاختبارات وحالة الصوت المطفي).
class SilentSoundService implements SoundService {
  @override
  Future<void> play(SoundEffect effect) async {}
}

/// الخدمة الفعلية. في الاختبارات الافتراضي صامت، وmain.dart يعطيه AudioPlayers.
final rawSoundServiceProvider = Provider<SoundService>((ref) => SilentSoundService());

/// يحترم إعداد «مؤثرات صوتية»: لو مطفي ما يشغّل شي.
class _SettingsAwareSound implements SoundService {
  _SettingsAwareSound(this._ref);
  final Ref _ref;

  @override
  Future<void> play(SoundEffect effect) async {
    if (!_ref.read(settingsProvider).soundEnabled) return;
    await _ref.read(rawSoundServiceProvider).play(effect);
  }
}

final soundServiceProvider = Provider<SoundService>((ref) => _SettingsAwareSound(ref));
