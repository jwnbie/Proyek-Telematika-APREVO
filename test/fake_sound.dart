import 'package:aprevo/services/sound_effects.dart';

/// Mencatat bunyi yang diputar, dihentikan, dan disiapkan, tanpa plugin
/// audio. [events] berisi urutan semuanya, misalnya `stop:sounds/checking.wav`
/// lalu `play:sounds/correct.wav`.
class FakeSoundEffects extends SoundEffects {
  final played = <String>[];
  final stopped = <String>[];
  final prepared = <String>[];
  final events = <String>[];

  @override
  Future<void> play(String asset) async {
    played.add(asset);
    events.add('play:$asset');
  }

  @override
  Future<void> stop(String asset) async {
    stopped.add(asset);
    events.add('stop:$asset');
  }

  @override
  Future<void> prepare(String asset) async {
    prepared.add(asset);
    events.add('prepare:$asset');
  }
}

FakeSoundEffects get fakeSound => soundEffects as FakeSoundEffects;
