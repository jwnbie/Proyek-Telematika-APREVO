import 'package:flutter/widgets.dart';

/// Menandai elemen yang bisa disorot tur Odi, dengan nama dari `OdiTargets`.
/// Tidak mengubah tampilan atau semantics anaknya.
///
/// Selama tur, layar di bawahnya tertutup dari TalkBack. Supaya elemen yang
/// sedang dijelaskan tetap bisa difokus, tur memasang node pengganti tepat di
/// atas elemen ini, berlabel [label] ditambah ", sedang dijelaskan Odi".
/// Mengetuk node itu menjalankan [onActivate] (kalau ada), lalu tur lanjut.
///
/// Elemen mendaftar sendiri saat dibangun dan keluar saat dibuang, jadi tidak
/// perlu `GlobalKey` bersama yang bisa bentrok kalau layar dibangun dua kali.
class OdiTarget extends StatefulWidget {
  const OdiTarget({
    super.key,
    required this.id,
    required this.label,
    this.onActivate,
    required this.child,
  });

  final String id;

  /// Nama elemen untuk TalkBack, misalnya "Tab Belajar, tab 1 dari 4".
  final String label;

  /// Aksi elemen saat diketuk lewat tur (misalnya pindah tab). `null`: tur
  /// hanya lanjut ke langkah berikutnya.
  final VoidCallback? onActivate;

  final Widget child;

  static final Map<String, _OdiTargetState> _live = {};

  /// Konteks elemen [id] yang sedang tampil, atau `null`.
  static BuildContext? contextOf(String id) {
    final state = _live[id];
    if (state == null || !state.mounted) return null;
    return state.context;
  }

  /// Label TalkBack elemen [id] yang sedang tampil, atau `null`.
  static String? labelOf(String id) {
    final state = _live[id];
    if (state == null || !state.mounted) return null;
    return state.widget.label;
  }

  /// Menjalankan aksi elemen [id], kalau elemennya tampil dan punya aksi.
  static void activate(String id) {
    final state = _live[id];
    if (state == null || !state.mounted) return;
    state.widget.onActivate?.call();
  }

  /// Kotak elemen [id] di koordinat [ancestor], atau `null` kalau elemen
  /// tidak ada atau belum ditata.
  static Rect? rectOf(String id, RenderBox ancestor) {
    final box = contextOf(id)?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    if (!ancestor.attached) return null;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: ancestor);
    return topLeft & box.size;
  }

  @override
  State<OdiTarget> createState() => _OdiTargetState();
}

class _OdiTargetState extends State<OdiTarget> {
  @override
  void initState() {
    super.initState();
    OdiTarget._live[widget.id] = this;
  }

  @override
  void didUpdateWidget(OdiTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.id != widget.id) {
      if (identical(OdiTarget._live[oldWidget.id], this)) {
        OdiTarget._live.remove(oldWidget.id);
      }
      OdiTarget._live[widget.id] = this;
    }
  }

  @override
  void dispose() {
    if (identical(OdiTarget._live[widget.id], this)) {
      OdiTarget._live.remove(widget.id);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
