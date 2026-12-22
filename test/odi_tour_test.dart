// Tur Odi: diputar sekali saat pertama sampai di beranda, langkah demi
// langkah dengan tombol, fokus TalkBack ke ucapan Odi lalu ke Lanjut, sorotan
// elemen, putar ulang dari Profil, dan Odi di keadaan kosong.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/data/app_store.dart';
import 'package:aprevo/data/odi_tour.dart';
import 'package:aprevo/models/models.dart';
import 'package:aprevo/screens/student/student_shell.dart';
import 'package:aprevo/screens/teacher/teacher_shell.dart';
import 'package:aprevo/services/a11y_focus.dart';
import 'package:aprevo/services/pronunciation.dart';
import 'package:aprevo/services/settings.dart';
import 'package:aprevo/widgets/mascot.dart';
import 'package:aprevo/widgets/odi_tour.dart';

import 'fake_server.dart';
import 'odi_semantics.dart';

void _signIn(UserRole role, {String? email}) {
  store.currentUser = Account(
    name: role == UserRole.teacher ? 'Bu Rina' : 'Dimas',
    email:
        email ??
        (role == UserRole.teacher ? 'guru@contoh.id' : 'siswa@contoh.id'),
    role: role,
  );
  addTearDown(() => store.currentUser = null);
}

FakeServer _server() => FakeServer({
  'GET /student/subjects': (_) => {'subjects': <Object>[]},
  'GET /teacher/subjects': (_) => {'subjects': <Object>[]},
});

Widget _student() => testApp(const StudentShell(studentName: 'Dimas'));

/// Label ucapan Odi di langkah [index] tur [steps].
String _bubble(List<OdiTourStep> steps, int index) => readAloud(
  'Odi, langkah ${index + 1} dari ${steps.length}: '
  '${steps[index].title}. ${steps[index].text}',
);

Finder _button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

Rect? _hole(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is OdiSpotlightPainter,
    ),
  );
  return (paint.painter! as OdiSpotlightPainter).hole;
}

List<String> _traversal(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    node.label,
];

/// Meniru siswa yang menggeser TalkBack ke node [finder].
void _screenReaderFocusedOn(WidgetTester tester, Finder finder) {
  tester.binding.platformDispatcher.onSemanticsActionEvent!(
    ui.SemanticsActionEvent(
      type: SemanticsAction.didGainAccessibilityFocus,
      viewId: tester.view.viewId,
      nodeId: tester.getSemantics(finder).id,
    ),
  );
}

void main() {
  setUp(() {
    Settings.reset();
    Settings.offerTour = true;
  });
  tearDown(() => Settings.offerTour = false);

  testWidgets('siswa: tur muncul sekali, fokus ke Odi lalu ke Lanjut', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    final handle = tester.ensureSemantics();
    final reader = watchScreenReader(tester);
    await tester.pumpWidget(_student());
    await tester.pump();
    await tester.pump();

    final first = _bubble(studentTour, 0);
    expect(find.bySemanticsLabel(first), findsOneWidget);
    expect(reader.focusedOn(tester, find.bySemanticsLabel(first)), isTrue);
    expect(Settings.tourSeen('siswa@contoh.id'), isTrue);

    // Kembali tidak aktif di langkah pertama.
    expect(tester.widget<ButtonStyleButton>(_button('Kembali')).enabled, false);

    // Setelah ucapan dibacakan, fokus pindah ke Lanjut.
    await tester.pump(screenReaderReadingTime(first));
    await tester.pump();
    expect(reader.focusedOn(tester, find.text('Lanjut')), isTrue);

    // Layar di bawah tur tidak terbaca TalkBack selama tur.
    expect(_traversal(tester), isNot(contains('Gabung')));
    expect(_traversal(tester), contains('Lewati panduan'));

    // Langkah 2 menyorot kolom kode kelas.
    await tester.tap(_button('Lanjut'));
    await tester.pumpAndSettle();
    final second = _bubble(studentTour, 1);
    expect(find.bySemanticsLabel(second), findsOneWidget);
    expect(reader.focusedOn(tester, find.bySemanticsLabel(second)), isTrue);
    expect(_hole(tester), isNotNull);

    // Lewati panduan: tur hilang, diumumkan, beranda terbaca lagi.
    await tester.tap(_button('Lewati panduan'));
    await tester.pumpAndSettle();
    expect(find.byType(OdiTourOverlay), findsNothing);
    expect(reader.said.last, kTourSkippedMessage);
    expect(_traversal(tester), contains('Gabung'));

    // Dibuka lagi: tidak diputar otomatis lagi.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();
    expect(find.byType(OdiTourOverlay), findsNothing);
    handle.dispose();
  });

  testWidgets('fokus tidak direbut kalau siswa menggeser sendiri', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    final handle = tester.ensureSemantics();
    final reader = watchScreenReader(tester);
    await tester.pumpWidget(_student());
    await tester.pump();
    await tester.pump();

    // Lewat masa tenggang, siswa memindahkan fokus ke Lewati panduan.
    await tester.pump(kTourFocusGrace + const Duration(milliseconds: 100));
    _screenReaderFocusedOn(tester, find.text('Lewati panduan'));
    reader.focused.clear();
    await tester.pump(const Duration(seconds: 10));
    expect(reader.focused, isEmpty);
    handle.dispose();
  });

  testWidgets('tur: tidak ada teks teknis terbaca dan Odi tanpa semantics', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();

    for (var i = 0; i < studentTour.length; i++) {
      expect(find.bySemanticsLabel(_bubble(studentTour, i)), findsOneWidget);
      final spoken = allSpokenTexts(tester);
      expect(
        spoken.where(kTechnicalWords.hasMatch),
        isEmpty,
        reason: 'langkah ${i + 1}',
      );
      expectOdiSilent(tester);
      // Yang terbaca di tur hanya ucapan Odi, elemen yang disorot, dan
      // tombol-tombol tur.
      final traversal = _traversal(tester).where((l) => l.isNotEmpty);
      for (final label in traversal) {
        expect(
          label == _bubble(studentTour, i) ||
              label.endsWith(readAloud(kExplainingSuffix)) ||
              label == 'Panduan Odi' ||
              const [
                'Lanjut',
                'Selesai',
                kTryNowLabel,
                'Kembali',
                'Lewati panduan',
              ].contains(label),
          isTrue,
          reason: 'label tak terduga di langkah ${i + 1}: $label',
        );
      }
      if (i < studentTour.length - 1) {
        await tester.tap(_button('Lanjut'));
        await tester.pumpAndSettle();
      }
    }
    expect(find.byType(Mascot), findsWidgets);
    handle.dispose();
  });

  testWidgets('Coba sekarang memindahkan fokus ke elemen yang disorot', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    final handle = tester.ensureSemantics();
    final reader = watchScreenReader(tester);
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();

    // Langkah pertama tanpa sorotan: tanpa Coba sekarang.
    expect(_button(kTryNowLabel), findsNothing);

    // Langkah 2: kolom kode kelas.
    await tester.tap(_button('Lanjut'));
    await tester.pumpAndSettle();
    expect(_button(kTryNowLabel), findsOneWidget);
    expect(find.bySemanticsLabel(kTryNowLabel), findsOneWidget);
    final field = readAloud('Kolom Kode kelas$kExplainingSuffix');
    expect(find.bySemanticsLabel(field), findsOneWidget);
    // Node pengganti tepat di atas kolom yang disorot.
    expect(
      _hole(tester)!.contains(
        tester.getCenter(find.widgetWithText(TextField, 'Kode kelas')),
      ),
      isTrue,
    );

    await tester.tap(_button(kTryNowLabel));
    await tester.pump();
    await tester.pump();
    expect(reader.focusedOn(tester, find.bySemanticsLabel(field)), isTrue);

    // Langkah 3 dan 4: tab di bilah bawah. Mengetuk elemen yang disorot
    // menjalankan aksinya (pindah tab) dan tur lanjut.
    await tester.tap(_button('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(_button('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(_bubble(studentTour, 3)), findsOneWidget);
    final chatTab = readAloud(
      'Tab Tanya AI, di bilah bawah, tab 2 dari 4$kExplainingSuffix',
    );
    expect(find.bySemanticsLabel(chatTab), findsOneWidget);
    final node = tester.getSemantics(find.bySemanticsLabel(chatTab));
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(
      node.id,
      SemanticsAction.tap,
    );
    await tester.pumpAndSettle();
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 1);
    expect(find.bySemanticsLabel(_bubble(studentTour, 4)), findsOneWidget);
    handle.dispose();
  });

  for (final scale in const [1.0, 1.3, 2.0]) {
    testWidgets('balon tidak menutupi sorotan di 360 dp, huruf x$scale', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      for (final role in UserRole.values) {
        _server().install();
        _signIn(role);
        Settings.reset();
        Settings.offerTour = true;
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          role == UserRole.teacher ? testApp(const TeacherShell()) : _student(),
        );
        await tester.pumpAndSettle();
        final steps = tourFor(role);
        for (var i = 0; i < steps.length; i++) {
          final hole = _hole(tester);
          if (steps[i].target != null) {
            expect(hole, isNotNull, reason: '$role langkah ${i + 1}');
          }
          final card = tester.getRect(
            find.descendant(
              of: find.byType(OdiTourOverlay),
              matching: find.byType(SingleChildScrollView),
            ),
          );
          if (hole != null) {
            expect(
              card.overlaps(hole.inflate(6)),
              isFalse,
              reason: '$role langkah ${i + 1}: $card menimpa $hole',
            );
          }
          if (i < steps.length - 1) {
            await tester.ensureVisible(_button('Lanjut'));
            await tester.tap(_button('Lanjut'));
            await tester.pumpAndSettle();
          }
        }
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('guru: semua langkah sampai Selesai, Kembali mundur', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.teacher);
    final handle = tester.ensureSemantics();
    final reader = watchScreenReader(tester);
    await tester.pumpWidget(testApp(const TeacherShell()));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel(_bubble(teacherTour, 0)), findsOneWidget);
    await tester.tap(_button('Lanjut'));
    await tester.pumpAndSettle();
    // Langkah Buat kelas menyorot tombol Buat Kelas.
    expect(find.bySemanticsLabel(_bubble(teacherTour, 1)), findsOneWidget);
    expect(_hole(tester), isNotNull);

    await tester.tap(_button('Kembali'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(_bubble(teacherTour, 0)), findsOneWidget);

    for (var i = 1; i < teacherTour.length; i++) {
      await tester.tap(_button('Lanjut'));
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel(_bubble(teacherTour, i)), findsOneWidget);
    }
    // Langkah terakhir menyorot tab Profil di menu bawah.
    expect(_hole(tester), isNotNull);
    expect(_button('Lanjut'), findsNothing);
    await tester.tap(_button('Selesai'));
    await tester.pumpAndSettle();
    expect(find.byType(OdiTourOverlay), findsNothing);
    expect(reader.said.last, kTourDoneMessage);
    handle.dispose();
  });

  testWidgets('Putar ulang panduan Odi di Profil memulai tur lagi', (
    tester,
  ) async {
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    await Settings.markTourSeen('siswa@contoh.id');
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();
    expect(find.byType(OdiTourOverlay), findsNothing);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Profil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Putar ulang panduan Odi'));
    await tester.tap(find.text('Putar ulang panduan Odi'));
    await tester.pumpAndSettle();

    expect(find.byType(OdiTourOverlay), findsOneWidget);
    expect(find.text(studentTour.first.text), findsOneWidget);
    // Kembali ke tab Belajar supaya yang disorot terlihat.
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
  });

  testWidgets('tidak diputar otomatis kalau dimatikan', (tester) async {
    Settings.offerTour = false;
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student, email: 'lain@contoh.id');
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();
    expect(find.byType(OdiTourOverlay), findsNothing);
  });

  testWidgets('Odi menyapa di keadaan kosong beranda siswa dan guru', (
    tester,
  ) async {
    Settings.offerTour = false;
    tallScreen(tester);
    _server().install();
    _signIn(UserRole.student);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_student());
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Odi: Belum ada kelas. Minta kode ke gurumu, lalu ketik di kolom '
        'Kode kelas di atas.',
      ),
      findsOneWidget,
    );

    store.currentUser = Account(
      name: 'Bu Rina',
      email: 'guru@contoh.id',
      role: UserRole.teacher,
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(testApp(const TeacherShell()));
    await tester.pumpAndSettle();
    expect(
      find.bySemanticsLabel(
        'Odi: Belum ada kelas. Tekan Buat Kelas di atas, lalu bagikan '
        'kodenya ke siswa.',
      ),
      findsOneWidget,
    );
    handle.dispose();
  });
}
