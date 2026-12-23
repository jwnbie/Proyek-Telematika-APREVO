import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'settings.dart';

/// Bunyi jawaban benar: "cling" tinggi.
const String kCorrectSound = 'sounds/correct.wav';

/// Bunyi jawaban salah: dua nada rendah turun.
const String kWrongSound = 'sounds/wrong.wav';

/// Ketukan lembut selama jawaban diperiksa server.
const String kCheckingSound = 'sounds/checking.wav';

/// Desis kertas saat membalik halaman panduan.
const String kPageSound = 'sounds/page.wav';

/// Jeda antara bunyi hasil dan kartu hasil (liveRegion) yang dibacakan
/// TalkBack, supaya bunyinya terdengar jelas dulu dan tidak tertimpa suara.
const Duration kResultSoundLead = Duration(milliseconds: 350);

/// Efek bunyi pendek, bukan suara bicara: jawaban benar dan salah, tanda
/// jawaban sedang diperiksa, dan membalik halaman panduan.
///
/// Pengumuman TalkBack tetap ada; bunyi ini hanya tambahan supaya siswa
/// langsung tahu hasilnya. Bisa dimatikan di Profil ([Settings.soundEffects]).
/// Di tes, [soundEffects] diganti tiruan yang hanya mencatat.
///
/// Tiap bunyi punya pemutarnya sendiri, jadi bunyi memeriksa dan bunyi hasil
/// tidak saling memotong. Pemutar dibuat sekali (permintaan bersamaan
/// menunggu pemutar yang sama) dan bisa disiapkan lebih awal dengan
/// [prepareQuiz].
class SoundEffects {
  SoundEffects();

  final Map<String, Future<SoundPlayer?>> _players = {};

  /// Menyiapkan pemutar dan memuat bunyi kuis sebelum dibutuhkan, supaya
  /// bunyi pertama tidak terlambat. Dipanggil saat layar kuis dibuka.
  Future<void> prepareQuiz() async {
    if (!Settings.soundEffects) return;
    await Future.wait([
      for (final asset in [kCheckingSound, kCorrectSound, kWrongSound])
        prepare(asset),
    ]);
  }

  /// Bunyi untuk jawaban [correct]. Bunyi memeriksa dihentikan dulu supaya
  /// bunyi hasil terdengar jelas. Tidak berbunyi kalau dimatikan di Profil.
  Future<void> playAnswer({required bool correct}) async {
    await stop(kCheckingSound);
    if (!Settings.soundEffects) return;
    await play(correct ? kCorrectSound : kWrongSound);
  }

  /// Desis kertas 0,3 detik saat membalik halaman panduan. Ikut saklar efek
  /// bunyi yang sama.
  Future<void> playPageTurn() async {
    if (!Settings.soundEffects) return;
    await play(kPageSound);
  }

  /// Ketukan lembut saat jawaban sedang diperiksa server, sebagai tanda
  /// aplikasi masih bekerja. Ikut saklar efek bunyi yang sama.
  Future<void> playChecking() async {
    if (!Settings.soundEffects) return;
    await play(kCheckingSound);
  }

  /// Menghentikan bunyi memeriksa, misalnya saat terjadi error.
  Future<void> stopChecking() => stop(kCheckingSound);

  /// Memutar [asset] dari awal di pemutarnya sendiri. Kegagalan (misalnya
  /// browser memblokir audio) diabaikan.
  @protected
  Future<void> play(String asset) async {
    try {
      await (await _playerFor(asset))?.play(asset);
    } catch (error) {
      debugPrint('Efek bunyi gagal diputar: $error');
    }
  }

  /// Menghentikan [asset] kalau sedang berbunyi. Tidak membuat pemutar baru.
  @protected
  Future<void> stop(String asset) async {
    final pending = _players[asset];
    if (pending == null) return;
    try {
      await (await pending)?.stop();
    } catch (error) {
      debugPrint('Efek bunyi gagal dihentikan: $error');
    }
  }

  /// Membuat pemutar [asset] dan memuat bunyinya.
  @protected
  Future<void> prepare(String asset) async {
    try {
      await (await _playerFor(asset))?.load(asset);
    } catch (error) {
      debugPrint('Efek bunyi gagal disiapkan: $error');
    }
  }

  /// Satu pemutar per bunyi. Future-nya disimpan, jadi permintaan yang
  /// datang bersamaan memakai pemutar yang sama.
  Future<SoundPlayer?> _playerFor(String asset) => _players[asset] ??= _setUp();

  Future<SoundPlayer?> _setUp() async {
    final SoundPlayer player;
    try {
      player = createPlayer();
    } catch (error) {
      debugPrint('Pemutar bunyi tidak tersedia: $error');
      return null;
    }
    // Hanya aplikasi Android. Kalau gagal, bunyi tetap diputar dengan
    // pengaturan bawaan.
    if (androidApp) {
      try {
        await player.configureAndroid();
      } catch (error) {
        debugPrint('Pengaturan audio Android gagal: $error');
      }
    }
    return player;
  }

  /// Pemutar baru. Diganti di tes.
  @protected
  SoundPlayer createPlayer() => AudioPlayersSound();

  /// Aplikasi Android, bukan web (termasuk Chrome Android).
  @protected
  bool get androidApp =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
}

/// Satu pemutar untuk satu bunyi.
abstract class SoundPlayer {
  /// Memuat [asset] supaya pemutaran pertama tidak terlambat.
  Future<void> load(String asset);

  /// Memutar [asset] dari awal.
  Future<void> play(String asset);

  Future<void> stop();

  /// Pengaturan khusus aplikasi Android. Tidak dipanggil di web.
  Future<void> configureAndroid();
}

/// [SoundPlayer] dengan paket audioplayers.
class AudioPlayersSound implements SoundPlayer {
  final AudioPlayer _player = AudioPlayer();

  @override
  Future<void> load(String asset) => _player.setSource(AssetSource(asset));

  @override
  Future<void> play(String asset) async {
    await _player.stop();
    await _player.play(AssetSource(asset));
  }

  @override
  Future<void> stop() => _player.stop();

  @override
  Future<void> configureAndroid() async {
    try {
      await _player.setPlayerMode(PlayerMode.lowLatency);
    } finally {
      // Bunyi sistem untuk aksesibilitas, tanpa meminta fokus audio: suara
      // TalkBack tidak dipotong atau dipelankan. Tetap dipasang walau mode
      // cepat gagal.
      await _player.setAudioContext(
        AudioContext(
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.assistanceSonification,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
    }
  }
}

/// Dipakai layar soal. Diganti di tes.
SoundEffects soundEffects = SoundEffects();
