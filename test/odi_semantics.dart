// Pemeriksaan bersama: Odi selalu hiasan dan tidak ada teks teknis yang
// terbaca TalkBack.
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/widgets/mascot.dart';

/// Semua node semantics yang sedang ada di layar.
List<SemanticsNode> allSemanticsNodes(WidgetTester tester) {
  final owner = tester.binding.renderViews.first.owner!.semanticsOwner!;
  final out = <SemanticsNode>[];
  void visit(SemanticsNode node) {
    out.add(node);
    node.visitChildren((child) {
      visit(child);
      return true;
    });
  }

  visit(owner.rootSemanticsNode!);
  return out;
}

/// Semua teks yang bisa dibacakan TalkBack: label, nilai, hint, tooltip.
List<String> allSpokenTexts(WidgetTester tester) => [
  for (final node in allSemanticsNodes(tester))
    for (final text in [
      node.label,
      node.value,
      node.hint,
      node.tooltip,
      node.getSemanticsData().tooltip,
    ])
      if (text.isNotEmpty) text,
];

/// Kata teknis yang tidak boleh terbaca (asal laporan uji coba web).
final RegExp kTechnicalWords = RegExp(
  r'pixel|piksel|font|merah|overflow|\bpx\b|RenderFlex',
  caseSensitive: false,
);

/// Setiap Odi di layar dibungkus `ExcludeSemantics` dan tidak ada node
/// berperan gambar tanpa makna di layar.
void expectOdiSilent(WidgetTester tester) {
  final odis = find.byType(Mascot);
  expect(odis, findsWidgets);
  for (var i = 0; i < odis.evaluate().length; i++) {
    expect(
      find.descendant(
        of: odis.at(i),
        matching: find.byWidgetPredicate(
          (w) => w is ExcludeSemantics && w.excluding,
        ),
      ),
      findsWidgets,
    );
  }
  for (final node in allSemanticsNodes(tester)) {
    expect(
      node.label,
      isNot(contains('maskot')),
      reason: 'Odi tidak boleh punya deskripsi',
    );
  }
}
