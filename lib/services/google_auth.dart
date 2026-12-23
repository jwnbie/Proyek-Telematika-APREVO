import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Alamat kembali ke aplikasi Android setelah login Google. Harus sama dengan
/// intent-filter di `AndroidManifest.xml` dan Redirect URLs di dashboard Supabase
/// (lihat `docs/deploy.md`).
const String kAuthRedirectUrl = 'id.aprevo.app://login-callback';

/// Alamat kembali untuk versi web: halaman yang sedang dibuka, tanpa query dan
/// fragmen. Contoh `https://jwnbie.github.io/Proyek-Telematika-APREVO/#/`
/// menjadi `https://jwnbie.github.io/Proyek-Telematika-APREVO/`. Setelah
/// kembali, `Supabase.initialize` menukar kode login sebelum aplikasi tampil,
/// jadi layar pembuka langsung menemukan sesinya.
String webRedirectUrl(Uri page) => Uri(
  scheme: page.scheme,
  host: page.host,
  port: page.port,
  path: page.path,
).toString();

/// Alamat kembali sesuai platform.
String authRedirectUrl() =>
    kIsWeb ? webRedirectUrl(Uri.base) : kAuthRedirectUrl;

/// Login Google lewat Supabase. Diganti tiruan di tes.
class GoogleAuth {
  const GoogleAuth();

  GoTrueClient get _auth => Supabase.instance.client.auth;

  /// Di web, login Google memuat ulang seluruh halaman: aplikasi mulai lagi
  /// dari awal saat kembali, jadi hasilnya ditangani [GoogleReturn]. Di
  /// Android aplikasi tetap hidup dan hasilnya datang lewat [signedIn].
  bool get reloadsPage => kIsWeb;

  /// Membuka halaman login Google. `false` kalau browser tidak bisa dibuka.
  Future<bool> open() => _auth.signInWithOAuth(
    OAuthProvider.google,
    redirectTo: authRedirectUrl(),
  );

  /// Akun yang berhasil masuk. Kegagalan dari Google datang sebagai error.
  Stream<User> get signedIn => _auth.onAuthStateChange
      .where(
        (state) =>
            state.event == AuthChangeEvent.signedIn && state.session != null,
      )
      .map((state) => state.session!.user);

  /// Menyimpan nama dan peran ke metadata akun.
  Future<User> saveProfile({required String name, required String role}) async {
    final response = await _auth.updateUser(
      UserAttributes(data: {'name': name, 'role': role}),
    );
    return response.user!;
  }
}

/// Hasil login Google yang ditemukan saat halaman web dimuat ulang.
enum GoogleReturn {
  /// Tidak ada login Google yang sedang ditunggu.
  none,

  /// Kembali dengan sesi: berhasil masuk.
  signedIn,

  /// Pengguna menolak atau menutup halaman Google.
  cancelled,

  /// Google atau Supabase mengirim error lain.
  failed,
}

/// Menentukan hasil login Google web dari [url] halaman saat dimuat,
/// [pending] (penanda dari `Settings.takeGooglePending`), dan [hasSession].
///
/// Parameter `error`, `error_code`, atau `error_description` di query atau
/// fragmen selalu dianggap hasil login, walau penandanya hilang. Tanpa error,
/// hasil hanya dilaporkan kalau penandanya ada: dengan sesi berarti berhasil,
/// tanpa sesi berarti dibatalkan (misalnya tombol kembali browser).
GoogleReturn googleReturnFrom({
  required Uri url,
  required bool pending,
  required bool hasSession,
}) {
  final fragment = _fragmentParameters(url.fragment);
  String? param(String key) => url.queryParameters[key] ?? fragment[key];
  final error = [
    param('error'),
    param('error_code'),
    param('error_description'),
  ].whereType<String>().join(' ');
  if (error.isNotEmpty) {
    return error.contains('access_denied')
        ? GoogleReturn.cancelled
        : GoogleReturn.failed;
  }
  if (!pending) return GoogleReturn.none;
  return hasSession ? GoogleReturn.signedIn : GoogleReturn.cancelled;
}

/// Parameter di fragmen, termasuk rute hash seperti `#/?error=...`.
Map<String, String> _fragmentParameters(String fragment) {
  final query = fragment.contains('?')
      ? fragment.substring(fragment.indexOf('?') + 1)
      : fragment;
  try {
    return Uri.splitQueryString(query);
  } on FormatException {
    return const {};
  }
}
