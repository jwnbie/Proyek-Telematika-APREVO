import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

/// Meminta TalkBack memindahkan fokusnya ke widget dengan [key] setelah frame
/// berikutnya, misalnya ke judul halaman baru, soal baru, atau kartu hasil
/// yang baru muncul.
///
/// `FocusNode.requestFocus` hanya memindahkan fokus keyboard; TalkBack tidak
/// selalu mengikutinya. Widget tujuan sebaiknya `Semantics(container: true)`
/// supaya punya node sendiri. Kalau widgetnya tidak ada, tidak terjadi apa-apa.
void moveScreenReaderFocus(GlobalKey key) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final context = key.currentContext;
    if (context == null || !context.mounted) return;
    context.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());
  });
}

/// Waktu kira-kira TalkBack membacakan [text]. Dipakai sebelum memindahkan
/// fokus ke tombol berikutnya, karena pindah fokus memotong pembacaan.
Duration screenReaderReadingTime(String text) =>
    Duration(milliseconds: (600 + 60 * text.length).clamp(1200, 8000).toInt());

/// Memberi tahu saat pengguna sendiri memindahkan fokus screen reader
/// (geser TalkBack, sentuh layar, atau NVDA), supaya perpindahan fokus
/// otomatis yang sedang menunggu bisa dibatalkan: aplikasi tidak merebut
/// fokus dari siswa.
///
/// TalkBack mengirim `didGainAccessibilityFocus` ke Flutter setiap kali
/// fokusnya pindah ke node mana pun. Aksi itu disadap di
/// `PlatformDispatcher.onSemanticsActionEvent` lalu diteruskan ke penangan
/// asli Flutter tanpa diubah.
class ScreenReaderFocusWatch {
  ScreenReaderFocusWatch._();

  static final _listeners = <VoidCallback>{};
  static ui.SemanticsActionEventCallback? _wrapped;

  static void addListener(VoidCallback listener) {
    _install();
    _listeners.add(listener);
  }

  static void removeListener(VoidCallback listener) =>
      _listeners.remove(listener);

  static void _install() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final current = dispatcher.onSemanticsActionEvent;
    // Sudah terpasang (penangan sekarang adalah sadapan ini).
    if (current != null && identical(current, _wrapped)) return;
    void handler(ui.SemanticsActionEvent event) {
      if (event.type == ui.SemanticsAction.didGainAccessibilityFocus) {
        for (final listener in List.of(_listeners)) {
          listener();
        }
      }
      current?.call(event);
    }

    _wrapped = handler;
    dispatcher.onSemanticsActionEvent = handler;
  }
}

/// Judul layar yang menerima fokus TalkBack saat layar itu tiba tanpa
/// ketukan siswa, misalnya setelah halaman web dimuat ulang sesudah login
/// Google. Dipasang di judul `aprevoAppBar`, judul form masuk, dan judul
/// Pilih peran.
///
/// [request] dipanggil sebelum pindah layar. Judul pertama yang dibangun di
/// rute yang sedang tampil (bukan tab tersembunyi) memakai permintaan itu
/// sekali: setelah [delay], supaya pengumuman sebelumnya selesai dibacakan,
/// fokus TalkBack pindah ke judul itu. Kalau selama jeda siswa sendiri
/// memindahkan fokus, perpindahan dibatalkan.
class ArrivalFocus extends StatefulWidget {
  const ArrivalFocus({super.key, required this.child});

  final Widget child;

  static Duration? _pending;

  /// Judul layar berikutnya menerima fokus setelah [delay].
  static void request({Duration delay = Duration.zero}) => _pending = delay;

  /// Masih ada permintaan yang belum dipakai.
  static bool get pending => _pending != null;

  /// Membatalkan permintaan yang belum dipakai (dipakai tes).
  static void clear() => _pending = null;

  @override
  State<ArrivalFocus> createState() => _ArrivalFocusState();
}

class _ArrivalFocusState extends State<ArrivalFocus> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (ArrivalFocus._pending == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _claim());
  }

  void _claim() {
    final delay = ArrivalFocus._pending;
    if (delay == null || !mounted) return;
    // Tab tersembunyi di IndexedStack atau rute di bawah layar lain tidak
    // mengambil permintaan.
    if (!TickerMode.valuesOf(context).enabled) return;
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    ArrivalFocus._pending = null;
    ScreenReaderFocusWatch.addListener(_cancel);
    _timer = Timer(delay, () {
      _cancel();
      if (!mounted) return;
      context.findRenderObject()?.sendSemanticsEvent(
        const FocusSemanticEvent(),
      );
    });
  }

  void _cancel() {
    _timer?.cancel();
    _timer = null;
    ScreenReaderFocusWatch.removeListener(_cancel);
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }

  // Tanpa node sendiri: peristiwa fokus dikirim ke node judul yang memuat
  // widget ini (judul AppBar, atau judul dengan `container: true`).
  @override
  Widget build(BuildContext context) => widget.child;
}
