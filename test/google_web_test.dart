// Login Google di versi web: tombol terbaca TalkBack, dan hasilnya tetap
// diumumkan walau halaman dimuat ulang.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

import 'package:aprevo/data/app_store.dart';
import 'package:aprevo/models/models.dart';
import 'package:aprevo/screens/auth_flow.dart';
import 'package:aprevo/screens/choose_role_screen.dart';
import 'package:aprevo/screens/login_screen.dart';
import 'package:aprevo/screens/splash_screen.dart';
import 'package:aprevo/screens/teacher/teacher_shell.dart';
import 'package:aprevo/screens/welcome_screen.dart';
import 'package:aprevo/services/a11y_focus.dart';
import 'package:aprevo/services/google_auth.dart';
import 'package:aprevo/services/settings.dart';

import 'fake_server.dart';

/// Google tiruan. [reloadsPage] `true` meniru versi web.
class _WebGoogleAuth extends GoogleAuth {
  _WebGoogleAuth({this.web = true, this.opens = true});

  final bool web;
  final bool opens;
  int opened = 0;

  /// Penanda sudah tersimpan saat halaman Google dibuka.
  bool? pendingWhenOpened;

  @override
  bool get reloadsPage => web;

  @override
  Future<bool> open() async {
    opened++;
    // Dibaca tanpa dihapus: salinan nilai sebelum dibuka.
    pendingWhenOpened = Settings.takeGooglePending(DateTime.now());
    if (pendingWhenOpened!) await Settings.markGooglePending(DateTime.now());
    return opens;
  }

  @override
  Stream<User> get signedIn => const Stream.empty();
}

_WebGoogleAuth _install({bool web = true, bool opens = true}) {
  final previous = store.googleAuth;
  final fake = _WebGoogleAuth(web: web, opens: opens);
  store.googleAuth = fake;
  store.online = true;
  addTearDown(() {
    store.googleAuth = previous;
    store.online = false;
    store.currentUser = null;
    Settings.clearGooglePending();
    ArrivalFocus.clear();
  });
  return fake;
}

Finder get _googleButton => find.bySemanticsLabel(kGoogleButtonLabel);

void main() {
  group('tombol Masuk dengan Google', () {
    testWidgets('satu node tombol berlabel, bisa difokus dan diketuk', (
      tester,
    ) async {
      final fake = _install();
      final handle = tester.ensureSemantics();
      // Dengan animasi menyala, seperti di web: FadeSlideIn dan Bouncy
      // tidak boleh memecah atau menyembunyikan node tombol.
      await tester.pumpWidget(MaterialApp(home: const LoginScreen()));
      await tester.pumpAndSettle();

      expect(_googleButton, findsOneWidget);
      expect(
        tester.getSemantics(_googleButton),
        matchesSemantics(
          label: kGoogleButtonLabel,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
        ),
      );
      // Ikon dan teks di dalamnya tidak membuat node sendiri.
      final node = tester.getSemantics(_googleButton);
      var children = 0;
      node.visitChildren((_) {
        children++;
        return true;
      });
      expect(children, 0);

      // Ketuk dua kali TalkBack = aksi tap pada node itu.
      tester.semantics.tap(find.semantics.byLabel(kGoogleButtonLabel));
      await tester.pump();
      expect(fake.opened, 1);
      handle.dispose();
    });
  });

  group('penanda login web', () {
    test('berlaku sekali dan hanya 15 menit', () async {
      final now = DateTime(2026, 12, 23, 10);
      await Settings.markGooglePending(now);
      expect(
        Settings.takeGooglePending(now.add(const Duration(minutes: 2))),
        isTrue,
      );
      // Sudah dipakai: tidak diumumkan dua kali.
      expect(Settings.takeGooglePending(now), isFalse);

      await Settings.markGooglePending(now);
      expect(
        Settings.takeGooglePending(now.add(kGooglePendingLifetime)),
        isFalse,
      );
      expect(Settings.takeGooglePending(now), isFalse);
    });

    testWidgets('web: penanda disimpan sebelum halaman Google dibuka', (
      tester,
    ) async {
      final fake = _install();
      await tester.pumpWidget(testApp(const LoginScreen()));
      await tapAndPump(tester, find.text(kGoogleButtonLabel));
      await tester.pump();
      expect(fake.pendingWhenOpened, isTrue);
      expect(Settings.takeGooglePending(DateTime.now()), isTrue);
    });

    testWidgets('web: browser gagal dibuka, penanda dihapus', (tester) async {
      _install(opens: false);
      await tester.pumpWidget(testApp(const LoginScreen()));
      await tapAndPump(tester, find.text(kGoogleButtonLabel));
      await tester.pump();
      expect(Settings.takeGooglePending(DateTime.now()), isFalse);
    });

    testWidgets('Android: tidak ada penanda, alurnya tetap', (tester) async {
      final fake = _install(web: false);
      await tester.pumpWidget(testApp(const LoginScreen()));
      await tapAndPump(tester, find.text(kGoogleButtonLabel));
      await tester.pump();
      expect(fake.opened, 1);
      expect(fake.pendingWhenOpened, isFalse);
    });
  });

  group('hasil dari URL saat halaman dimuat ulang', () {
    final page = Uri.parse(
      'https://jwnbie.github.io/Proyek-Telematika-APREVO/',
    );

    test('berhasil: ada penanda dan sesi', () {
      expect(
        googleReturnFrom(url: page, pending: true, hasSession: true),
        GoogleReturn.signedIn,
      );
    });

    test('tanpa penanda dan tanpa error: bukan login Google', () {
      expect(
        googleReturnFrom(url: page, pending: false, hasSession: true),
        GoogleReturn.none,
      );
    });

    test('ada penanda tanpa sesi: dibatalkan (tombol kembali browser)', () {
      expect(
        googleReturnFrom(url: page, pending: true, hasSession: false),
        GoogleReturn.cancelled,
      );
    });

    test('error access_denied di query atau fragmen: dibatalkan', () {
      for (final url in [
        page.replace(
          queryParameters: {
            'error': 'access_denied',
            'error_description': 'The user denied access',
          },
        ),
        Uri.parse('$page#error=access_denied&error_code=403'),
        Uri.parse('$page#/?error=access_denied'),
      ]) {
        expect(
          googleReturnFrom(url: url, pending: false, hasSession: false),
          GoogleReturn.cancelled,
          reason: '$url',
        );
      }
    });

    test('error lain: gagal, walau penandanya hilang', () {
      final url = page.replace(
        queryParameters: {
          'error': 'server_error',
          'error_description': 'Unable to exchange external code',
        },
      );
      expect(
        googleReturnFrom(url: url, pending: false, hasSession: false),
        GoogleReturn.failed,
      );
    });
  });

  group('setelah kembali dari Google', () {
    testWidgets('berhasil: diumumkan sekali, lalu fokus ke judul beranda', (
      tester,
    ) async {
      _install();
      FakeServer({
        'GET /teacher/subjects': (_) => {'subjects': <Object>[]},
      }).install();
      final account = Account(
        name: 'Bu Sari',
        email: 'sari@contoh.id',
        role: UserRole.teacher,
      );
      store.currentUser = account;
      final handle = tester.ensureSemantics();
      final reader = watchScreenReader(tester);
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  finishGoogleReturn(context, GoogleReturn.signedIn, account),
              child: const Text('mulai'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('mulai'));
      await tester.pumpAndSettle();

      expect(find.byType(TeacherShell), findsOneWidget);
      // Pesan memuat dari tab beranda menyusul sesudahnya.
      expect(reader.said.first, 'Berhasil masuk dengan Google');
      // Fokus menunggu pengumuman selesai dibacakan.
      expect(reader.focused, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(
        reader.focusedOn(
          tester,
          find.descendant(
            of: find.byType(AppBar),
            matching: find.text('Kelas Saya'),
          ),
        ),
        isTrue,
      );
      expect(
        reader.said.where((m) => m == 'Berhasil masuk dengan Google'),
        hasLength(1),
      );
      expect(ArrivalFocus.pending, isFalse);
      handle.dispose();
    });

    testWidgets('akun Google baru: fokus ke judul Pilih peran', (tester) async {
      _install();
      final account = Account(
        name: 'Budi',
        email: 'budi@contoh.id',
        role: UserRole.student,
        roleChosen: false,
      );
      final handle = tester.ensureSemantics();
      final reader = watchScreenReader(tester);
      await tester.pumpWidget(
        testApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  finishGoogleReturn(context, GoogleReturn.signedIn, account),
              child: const Text('mulai'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('mulai'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.byType(ChooseRoleScreen), findsOneWidget);
      expect(reader.focusedOn(tester, find.text('Pilih peran')), isTrue);
      handle.dispose();
    });

    for (final (result, message) in [
      (GoogleReturn.cancelled, 'Login Google dibatalkan'),
      (GoogleReturn.failed, 'Login Google gagal. Coba lagi.'),
    ]) {
      testWidgets('$message: kembali ke layar Masuk, diumumkan sekali', (
        tester,
      ) async {
        _install();
        // Tanpa Supabase di tes: restoreSession tidak menemukan sesi.
        store.online = false;
        final handle = tester.ensureSemantics();
        final reader = watchScreenReader(tester);
        await tester.pumpWidget(testApp(SplashScreen(googleReturn: result)));
        // Langsung lanjut, tanpa menunggu animasi layar pembuka.
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text(message), findsOneWidget);
        expect(reader.said, [message]);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump();
        expect(
          reader.focusedOn(tester, find.bySemanticsLabel('Masuk ke APREVO')),
          isTrue,
        );
        expect(reader.said, [message]);

        // Kembali dari layar Masuk ke layar sambutan.
        Navigator.of(tester.element(find.byType(LoginScreen))).pop();
        await tester.pumpAndSettle();
        expect(find.byType(WelcomeScreen), findsOneWidget);
        handle.dispose();
      });
    }

    testWidgets('Berhasil tanpa sesi tersimpan dianggap gagal', (tester) async {
      _install();
      store.online = false;
      final handle = tester.ensureSemantics();
      final reader = watchScreenReader(tester);
      await tester.pumpWidget(
        testApp(const SplashScreen(googleReturn: GoogleReturn.signedIn)),
      );
      await tester.pump();
      await tester.pumpAndSettle();
      // store.restoreSession() tidak menemukan sesi di tes.
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(reader.said, ['Login Google gagal. Coba lagi.']);
      handle.dispose();
    });

    testWidgets('tanpa login Google: layar pembuka seperti biasa', (
      tester,
    ) async {
      final reader = watchScreenReader(tester);
      await tester.pumpWidget(testApp(const SplashScreen()));
      await tester.pump();
      expect(find.byType(SplashScreen), findsOneWidget);
      expect(reader.said, isEmpty);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomeScreen), findsOneWidget);
      expect(ArrivalFocus.pending, isFalse);
    });
  });
}
