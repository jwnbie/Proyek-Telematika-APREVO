// Maskot Odi: enam pose SVG di assets/odi/, bisa dibaca flutter_svg,
// warnanya hanya ungu, putih, dan kuning, dan Odi tidak punya semantics.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/widgets/mascot.dart';

import 'odi_semantics.dart';

void main() {
  test('setiap pose punya berkas SVG dan terdaftar di pubspec', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- assets/odi/'));
    expect(MascotMood.values, hasLength(6));
    for (final mood in MascotMood.values) {
      expect(File(mood.asset).existsSync(), isTrue, reason: mood.asset);
    }
  });

  test('warna SVG hanya ungu tua, ungu muda, putih, dan kuning', () {
    const allowed = {
      '#B4A2F7', // ungu muda
      '#9C86F0', // ungu muda, garis tepi
      '#22145F', // ungu tua
      '#FFFFFF',
      '#FFC20E', // kuning
    };
    for (final mood in MascotMood.values) {
      final svg = File(mood.asset).readAsStringSync();
      final colors = RegExp(r'#[0-9A-Fa-f]{6}\b')
          .allMatches(svg)
          .map((m) => m.group(0)!.toUpperCase())
          .toSet();
      expect(colors.difference(allowed), isEmpty, reason: mood.asset);
    }
  });

  testWidgets('semua pose bisa digambar dan tanpa semantics', (tester) async {
    for (final mood in MascotMood.values) {
      final svg = File(mood.asset).readAsStringSync();
      await tester.runAsync(() => vg.loadPicture(SvgStringLoader(svg), null));
    }
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Wrap(
            children: [
              for (final mood in MascotMood.values) Mascot(mood: mood),
              const Text('Halo'),
            ],
          ),
        ),
      ),
    );
    expectOdiSilent(tester);
    expect(allSpokenTexts(tester).where((t) => t.contains('Odi')), isEmpty);
    expect(tester.takeException(), isNull);
    handle.dispose();
  });
}
