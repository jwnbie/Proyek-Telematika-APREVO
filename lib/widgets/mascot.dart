import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_theme.dart';
import 'common.dart';
import 'playful.dart';

/// Pose Odi. Tiap pose punya satu berkas SVG di `assets/odi/`.
enum MascotMood {
  /// Melambai: layar awal dan sapaan tur Odi.
  wave('melambai'),

  /// Membaca: tab Belajar, materi, langkah tur tentang materi.
  reading('membaca'),

  /// Bingung: Tanya AI saat kosong atau error, pesan error umum.
  confused('bingung'),

  /// Memeriksa: jawaban kuis sedang diperiksa, memuat, mencari.
  checking('memeriksa'),

  /// Merayakan: jawaban benar, kuis selesai, progres dan bintang.
  cheer('merayakan'),

  /// Tidur: keadaan kosong (belum ada kelas atau materi).
  sleep('tidur');

  const MascotMood(this.file);

  final String file;

  String get asset => 'assets/odi/odi_$file.svg';
}

/// Odi, maskot APREVO: gurita kecil ungu muda dengan headphone kuning.
///
/// Odi SELALU hiasan: tidak punya node semantics sama sekali (tanpa label,
/// tanpa peran gambar). Isi yang penting selalu ada di teks di sebelahnya.
/// Node berperan gambar tanpa teks bisa membuat TalkBack menebak isinya
/// sendiri ("pixel", "font", "warna ..."), jadi Odi tidak boleh punya node.
///
/// Odi bergoyang pelan naik-turun; pose [MascotMood.wave] juga bergoyang ke
/// samping. Kalau animasi dimatikan, Odi diam.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 120, this.mood = MascotMood.reading});

  final double size;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) {
    final picture = SvgPicture.asset(
      mood.asset,
      width: size,
      height: size,
      excludeFromSemantics: true,
    );
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Loop(
          duration: const Duration(milliseconds: 2600),
          builder: (context, t) {
            final wave = math.sin(t * 2 * math.pi);
            return Transform.translate(
              offset: Offset(0, wave * size * 0.035),
              child: mood == MascotMood.wave
                  ? Transform.rotate(angle: wave * 0.06, child: picture)
                  : picture,
            );
          },
        ),
      ),
    );
  }
}

/// Odi dengan balon ucapan. Teks di balon adalah isi yang dibaca TalkBack;
/// Odi di sebelahnya hanya hiasan.
class MascotBubble extends StatelessWidget {
  const MascotBubble({
    super.key,
    required this.text,
    this.mood = MascotMood.reading,
    this.color = AppColors.highlight,
  });

  final String text;
  final MascotMood mood;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final card = AppCard(
      color: color,
      borderColor: AppColors.ink,
      child: Text(text, style: AppType.bodyLarge),
    );
    // Huruf sangat besar: Odi tidak ditampilkan supaya balon selebar layar.
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    if (scale >= 1.6) return FadeSlideIn(child: card);
    final narrow = MediaQuery.sizeOf(context).width < 400 || scale > 1.2;
    return FadeSlideIn(
      child: Row(
        children: [
          Mascot(size: narrow ? 60 : 84, mood: mood),
          const SizedBox(width: 10),
          Expanded(child: card),
        ],
      ),
    );
  }
}

/// Keadaan kosong dengan Odi (misalnya belum ada kelas): Odi kecil di atas,
/// lalu pesannya. Odi hiasan; TalkBack hanya membaca pesannya, diawali
/// "Odi:" supaya jelas siapa yang bicara.
class OdiEmptyState extends StatelessWidget {
  const OdiEmptyState({
    super.key,
    required this.message,
    this.mood = MascotMood.sleep,
  });

  final String message;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          Mascot(size: 110, mood: mood),
          const SizedBox(height: 8),
          Semantics(
            container: true,
            label: 'Odi: $message',
            excludeSemantics: true,
            child: AppCard(
              color: AppColors.highlight,
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: AppType.bodyLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
