// Laporan uji coba web (Chrome Android + TalkBack): TalkBack membaca
// "pixel" dan format teks, dan beberapa node tergabung terlalu panjang.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/data/app_store.dart';
import 'package:aprevo/models/models.dart';
import 'package:aprevo/screens/choose_role_screen.dart';
import 'package:aprevo/screens/login_screen.dart';
import 'package:aprevo/screens/register_screen.dart';
import 'package:aprevo/screens/student/student_shell.dart';
import 'package:aprevo/screens/teacher/teacher_home_screen.dart';
import 'package:aprevo/screens/teacher/teacher_shell.dart';
import 'package:aprevo/screens/welcome_screen.dart';

import 'fake_server.dart';
import 'odi_semantics.dart';

/// Pemeriksaan semantics untuk satu layar:
/// * node gambar dan tombol selalu berlabel;
/// * judul (header) hanya satu baris, tidak menggabungkan teks lain;
/// * tidak ada kata teknis (pixel, font, dll).
void expectCleanSemantics(WidgetTester tester, String screen) {
  for (final node in allSemanticsNodes(tester)) {
    final flags = node.flagsCollection;
    final named =
        node.label.trim().isNotEmpty ||
        node.value.trim().isNotEmpty ||
        node.tooltip.trim().isNotEmpty;
    if (flags.isImage) {
      expect(named, isTrue, reason: '$screen: gambar tanpa label $node');
    }
    if (flags.isButton) {
      expect(named, isTrue, reason: '$screen: tombol tanpa label $node');
    }
    if (flags.isHeader) {
      expect(
        node.label.contains('\n'),
        isFalse,
        reason: '$screen: judul tergabung dengan teks lain: "${node.label}"',
      );
      expect(node.label.trim(), isNotEmpty, reason: '$screen: judul kosong');
    }
  }
  expect(
    allSpokenTexts(tester).where(kTechnicalWords.hasMatch),
    isEmpty,
    reason: '$screen: ada kata teknis',
  );
}

FakeServer _server() => FakeServer({
  'GET /student/subjects': (_) => {'subjects': <Object>[]},
  'GET /teacher/subjects': (_) => {
    'subjects': [
      {'id': 's1', 'name': 'IPA Kelas 5', 'access_code': 'KXPRTA'},
    ],
  },
});

void _signIn(UserRole role) {
  store.currentUser = Account(
    name: 'Bu Sari',
    email: 'sari@contoh.id',
    role: role,
  );
  addTearDown(() => store.currentUser = null);
}

void main() {
  group('web/index.html', () {
    final html = File('web/index.html')
        .readAsStringSync()
        .replaceAll('\r\n', '\n');

    test('format teks semantics disamakan sebelum Flutter dimuat', () {
      final style = html.indexOf('<style>');
      expect(style, greaterThan(0));
      expect(style, lessThan(html.indexOf('flutter_bootstrap.js')));
      final css = html.substring(style, html.indexOf('</style>'));
      expect(
        css,
        contains(
          'flt-semantics-host,\n'
          '    flt-semantics-host *:not(input):not(textarea) {',
        ),
      );
      for (final rule in [
        'font-family: sans-serif !important;',
        'font-size: 16px !important;',
        'font-weight: 400 !important;',
        'font-style: normal !important;',
        'text-decoration: none !important;',
      ]) {
        expect(css, contains(rule));
      }
      // Posisi dan ukuran kotak node tetap diatur engine: CSS ini tidak
      // menyentuh posisi, ukuran kotak, atau transform.
      final semanticsRules = css.substring(0, css.indexOf('#aprevo-loading'));
      for (final property in [
        'position',
        'width',
        'height',
        'transform',
        'display',
      ]) {
        expect(semanticsRules, isNot(contains('$property:')));
      }
    });

    test('teks status selama Flutter dimuat, dihapus di frame pertama', () {
      expect(
        html,
        contains(
          '<p id="aprevo-loading" role="status" aria-live="polite">'
          'APREVO sedang dimuat, mohon tunggu</p>',
        ),
      );
      expect(html, contains("addEventListener('flutter-first-frame'"));
      expect(html, contains('loading.remove()'));
      // Teks status ada sebelum skrip Flutter dimuat.
      expect(
        html.indexOf('aprevo-loading'),
        lessThan(html.indexOf('flutter_bootstrap.js"')),
      );
    });
  });

  testWidgets('beranda guru: judul hanya nama guru, teks lain terpisah', (
    tester,
  ) async {
    _server().install();
    _signIn(UserRole.teacher);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(testApp(const TeacherHomeScreen()));
    await tester.pumpAndSettle();

    final headers = [
      for (final node in allSemanticsNodes(tester))
        if (node.flagsCollection.isHeader) node.label,
    ];
    expect(headers, contains('Bu Sari'));
    for (final header in headers) {
      expect(header, isNot(contains('Selamat datang')));
      expect(header, isNot(contains('1 kelas')));
      expect(header, isNot(contains('kode akses')));
    }
    // Teks lain tetap terbaca, tetapi bukan sebagai judul.
    expect(
      allSpokenTexts(tester).any((t) => t.contains('Selamat datang kembali')),
      isTrue,
    );
    expectCleanSemantics(tester, 'beranda guru');
    handle.dispose();
  });

  final screens = <String, Widget Function()>{
    'sambutan': () => const WelcomeScreen(),
    'masuk': () => const LoginScreen(),
    'daftar': () => const RegisterScreen(),
    'pilih peran': () => const ChooseRoleScreen(),
  };
  for (final entry in screens.entries) {
    testWidgets('${entry.key}: node berlabel dan judul tidak tergabung', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(testApp(entry.value()));
      await tester.pumpAndSettle();
      expectCleanSemantics(tester, entry.key);
      handle.dispose();
    });
  }

  for (final role in [UserRole.teacher, UserRole.student]) {
    testWidgets('semua tab ${role.label}: node berlabel dan judul pendek', (
      tester,
    ) async {
      tallScreen(tester);
      _server().install();
      _signIn(role);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        testApp(
          role == UserRole.teacher
              ? const TeacherShell()
              : const StudentShell(studentName: 'Bu Sari'),
        ),
      );
      await tester.pumpAndSettle();
      final tabs = role == UserRole.teacher
          ? ['Kelas', 'Siswa', 'Hasil', 'Profil']
          : ['Belajar', 'Tanya AI', 'Progres', 'Profil'];
      for (final tab in tabs) {
        await tester.tap(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(tab),
          ),
        );
        await tester.pumpAndSettle();
        expectCleanSemantics(tester, '${role.label} tab $tab');
      }
      handle.dispose();
    });
  }
}
