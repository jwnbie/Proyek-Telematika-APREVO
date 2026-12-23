// Pemutar efek bunyi: satu pemutar per bunyi, dibuat sekali, dan
// pengaturan khusus Android tidak menggagalkan bunyi di web.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/services/settings.dart';
import 'package:aprevo/services/sound_effects.dart';

class _Player implements SoundPlayer {
  _Player(this.id, this.log, {this.failAndroid = false});

  final int id;
  final List<String> log;
  final bool failAndroid;

  @override
  Future<void> load(String asset) async => log.add('$id load $asset');

  @override
  Future<void> play(String asset) async => log.add('$id play $asset');

  @override
  Future<void> stop() async => log.add('$id stop');

  @override
  Future<void> configureAndroid() async {
    log.add('$id android');
    if (failAndroid) throw StateError('setAudioContext gagal');
  }
}

/// [SoundEffects] asli dengan pemutar tiruan.
class _Effects extends SoundEffects {
  _Effects({this.android = false, this.failAndroid = false});

  final bool android;
  final bool failAndroid;
  final log = <String>[];
  var created = 0;

  @override
  bool get androidApp => android;

  @override
  SoundPlayer createPlayer() =>
      _Player(++created, log, failAndroid: failAndroid);
}

void main() {
  setUp(Settings.reset);

  test('tiap bunyi punya pemutar sendiri, dibuat sekali', () async {
    final effects = _Effects();
    await Future.wait([
      effects.playChecking(),
      effects.playChecking(),
      effects.playAnswer(correct: true),
      effects.playAnswer(correct: false),
    ]);
    // checking, correct, wrong: tiga pemutar walau dipanggil bersamaan.
    expect(effects.created, 3);
    await effects.playChecking();
    expect(effects.created, 3);
  });

  test(
    'bunyi hasil menghentikan bunyi memeriksa, tidak memotong dirinya',
    () async {
      final effects = _Effects();
      await effects.playChecking();
      effects.log.clear();
      await effects.playAnswer(correct: true);
      // Pemutar 1 = memeriksa, pemutar 2 = benar.
      expect(effects.log, ['1 stop', '2 play $kCorrectSound']);
    },
  );

  test('bunyi hasil berbeda untuk benar dan salah', () async {
    final effects = _Effects();
    await effects.playAnswer(correct: true);
    await effects.playAnswer(correct: false);
    expect(effects.log.where((l) => l.contains('play')), [
      '1 play $kCorrectSound',
      '2 play $kWrongSound',
    ]);
  });

  test('prepareQuiz memuat ketiga bunyi kuis lebih awal', () async {
    final effects = _Effects();
    await effects.prepareQuiz();
    expect(effects.log, [
      '1 load $kCheckingSound',
      '2 load $kCorrectSound',
      '3 load $kWrongSound',
    ]);
  });

  test('web: pengaturan Android tidak dipanggil', () async {
    final effects = _Effects();
    await effects.playAnswer(correct: true);
    expect(effects.log.where((l) => l.contains('android')), isEmpty);
    expect(effects.log, contains('1 play $kCorrectSound'));
  });

  test('Android: pengaturan gagal, bunyi tetap diputar', () async {
    final effects = _Effects(android: true, failAndroid: true);
    await effects.playAnswer(correct: false);
    expect(effects.log, ['1 android', '1 play $kWrongSound']);
  });

  test(
    'saklar Profil mati: tidak ada bunyi, memeriksa tetap dihentikan',
    () async {
      final effects = _Effects();
      await effects.playChecking();
      await Settings.setSoundEffects(false);
      effects.log.clear();
      await effects.playAnswer(correct: true);
      await effects.playChecking();
      await effects.prepareQuiz();
      expect(effects.log, ['1 stop']);
    },
  );

  test(
    'menghentikan bunyi yang belum pernah diputar tidak membuat pemutar',
    () async {
      final effects = _Effects();
      await effects.stopChecking();
      expect(effects.created, 0);
    },
  );

  test(
    'pemutar audioplayers: konteks Android hanya lewat configureAndroid',
    () {
      final code = File('lib/services/sound_effects.dart').readAsStringSync();
      // setPlayerMode dan setAudioContext hanya ada di configureAndroid, yang
      // dipanggil hanya kalau androidApp (bukan web).
      final android = code.indexOf('Future<void> configureAndroid() async {');
      expect(code.indexOf('setAudioContext'), greaterThan(android));
      expect(code.indexOf('setPlayerMode'), greaterThan(android));
      expect(code, contains('!kIsWeb && defaultTargetPlatform'));
      },
  );
}
