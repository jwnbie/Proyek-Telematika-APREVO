import 'package:flutter_test/flutter_test.dart';

import 'package:aprevo/services/math_speech.dart';

void main() {
  void says(String text, String spoken) =>
      expect(mathSpeech(text), spoken, reason: text);

  group('setiap simbol', () {
    test('kurung biasa, siku, dan kurawal', () {
      says('(x + 1)', 'buka kurung x tambah 1 tutup kurung');
      says('[2, 3]', 'buka kurung siku 2, 3 tutup kurung siku');
      says('{1, 2}', 'buka kurung kurawal 1, 2 tutup kurung kurawal');
      says('f(x)', 'f buka kurung x tutup kurung');
      says('2(a + b)', '2 buka kurung a tambah b tutup kurung');
    });

    test('kali: × dan *', () {
      says('3 × 4', '3 kali 4');
      says('3*4', '3 kali 4');
      says('3 x 4', '3 kali 4');
    });

    test('bagi: ÷ dan /', () {
      says('12 ÷ 3', '12 bagi 3');
      says('6 / 3', '6 bagi 3');
      says('x/y', 'x per y');
    });

    test('tambah', () => says('2 + 3', '2 tambah 3'));

    test('kurang dan negatif', () {
      says('5 - 2', '5 kurang 2');
      says('5-2', '5 kurang 2');
      says('a-b', 'a kurang b');
      says('-5', 'negatif 5');
      says('x = -2', 'x sama dengan negatif 2');
      says('3 + (-4)', '3 tambah buka kurung negatif 4 tutup kurung');
      says('5 − 2', '5 kurang 2');
    });

    test('sama dengan dan tidak sama dengan', () {
      says('x = 4', 'x sama dengan 4');
      says('x ≠ 4', 'x tidak sama dengan 4');
      says('x != 4', 'x tidak sama dengan 4');
    });

    test('perbandingan < > ≤ ≥', () {
      says('2 < 3', '2 kurang dari 3');
      says('3 > 2', '3 lebih dari 2');
      says('x ≤ 5', 'x kurang dari atau sama dengan 5');
      says('x ≥ 5', 'x lebih dari atau sama dengan 5');
      says('x <= 5', 'x kurang dari atau sama dengan 5');
      says('x >= 5', 'x lebih dari atau sama dengan 5');
    });

    test('pangkat ², ³, dan ^', () {
      says('x²', 'x pangkat dua');
      says('5³', '5 pangkat tiga');
      says('2¹⁰', '2 pangkat sepuluh');
      says('10⁻³', '10 pangkat negatif tiga');
      says('x^2', 'x pangkat 2');
      says('2^(n + 1)', '2 pangkat buka kurung n tambah 1 tutup kurung');
    });

    test('akar', () {
      says('√9 = 3', 'akar 9 sama dengan 3');
      says('√(x + 1)', 'akar dari x tambah 1, akhir akar');
      says('∛8', 'akar pangkat tiga 8');
    });

    test('pi', () => says('2πr', '2 pi r'));

    test('persen', () => says('50%', '50 persen'));

    test('plus minus', () {
      says('x = ±2', 'x sama dengan plus minus 2');
      says('x = +/- 2', 'x sama dengan plus minus 2');
    });

    test('derajat', () {
      says('sudut 90°', 'sudut 90 derajat');
      says('suhu 30°C', 'suhu 30 derajat Celsius');
    });

    test('pecahan dibaca dengan kata', () {
      says('1/2', 'satu per dua');
      says('3/4 bagian', 'tiga per empat bagian');
      says('-1/2', 'negatif satu per dua');
      says(
        '1/2 + 1/4 = 3/4',
        'satu per dua tambah satu per empat sama dengan '
            'tiga per empat',
      );
      says('12/25', 'dua belas per dua puluh lima');
    });
  });

  // Contoh dari MATH_FORMAT_RULES di backend/ai_client.py: format yang ditulis
  // Gemini harus terbaca utuh.
  test('format rumus dari prompt AI', () {
    says(
      '(a + b)/2',
      'pecahan, pembilang a tambah b, penyebut dua, akhir pecahan',
    );
    says(
      '1/(x + 1)',
      'pecahan, pembilang satu, penyebut x tambah 1, akhir pecahan',
    );
    says('x^(n + 1)', 'x pangkat buka kurung n tambah 1 tutup kurung');
    says('√(x + 1)', 'akar dari x tambah 1, akhir akar');
    says(
      '3² + 4² = 9 + 16 = 25',
      '3 pangkat dua tambah 4 pangkat dua sama '
          'dengan 9 tambah 16 sama dengan 25',
    );
    says('x = -2', 'x sama dengan negatif 2');
    says('2^10', '2 pangkat 10');
  });

  // Permintaan guru SLB: batas akar dan pecahan harus jelas.
  group('batas akar dan pecahan', () {
    test('contoh dari guru', () {
      says('√(a/b + e)', 'akar dari a per b tambah e, akhir akar');
      says('√(a/b) + e', 'akar dari a per b, akhir akar, tambah e');
      says(
        '√a/b + e',
        'pecahan, pembilang akar a, penyebut b, akhir pecahan, tambah e',
      );
      says(
        '√a/(b + e)',
        'pecahan, pembilang akar a, penyebut b tambah e, akhir pecahan',
      );
      says('√9 + 16', 'akar 9, akhir akar, tambah 16');
      says('√(9 + 16)', 'akar dari 9 tambah 16, akhir akar');
    });

    test('akar tanpa kurung hanya satu operan', () {
      says('√9', 'akar 9');
      says('√x', 'akar x');
      says('√9 - 2', 'akar 9, akhir akar, kurang 2');
      says('√2 × 3', 'akar 2, akhir akar, kali 3');
      says('2√3 + 1', '2 akar 3, akhir akar, tambah 1');
      says('√9 = 3', 'akar 9 sama dengan 3');
      says(
        '√16 = 4 dan √25 = 5',
        'akar 16 sama dengan 4 dan akar 25 sama dengan 5',
      );
    });

    test('akar bersarang', () {
      says('√√16', 'akar akar 16');
      says('√(√x + 1)', 'akar dari akar x, akhir akar, tambah 1, akhir akar');
      says(
        '√(1 + √(x + 1))',
        'akar dari 1 tambah akar dari x tambah 1, akhir akar, akhir akar',
      );
    });

    test('akar pangkat tiga', () {
      says('∛27 + 1', 'akar pangkat tiga 27, akhir akar, tambah 1');
      says('∛(x + 1)', 'akar pangkat tiga dari x tambah 1, akhir akar');
    });

    test('pangkat di dalam akar', () {
      says(
        '√(x² + y²)',
        'akar dari x pangkat dua tambah y pangkat dua, akhir akar',
      );
      says('√x² + 1', 'akar x pangkat dua, akhir akar, tambah 1');
      says(
        '√(a^2 + b^2)',
        'akar dari a pangkat 2 tambah b pangkat 2, akhir akar',
      );
      says(
        'c = √(a² + b²)',
        'c sama dengan akar dari a pangkat dua tambah b pangkat dua, akhir akar',
      );
    });

    test('pecahan sederhana tetap pendek', () {
      says('1/2', 'satu per dua');
      says('a/b', 'a per b');
      says('a/b + 1', 'a per b tambah 1');
      says('√(1/2)', 'akar dari satu per dua, akhir akar');
    });

    test('pecahan bertingkat lain', () {
      says(
        'x²/2',
        'pecahan, pembilang x pangkat dua, penyebut dua, akhir pecahan',
      );
      says(
        '(a + b)/(c - d) = 1',
        'pecahan, pembilang a tambah b, penyebut c kurang d, akhir pecahan '
            'sama dengan 1',
      );
      says('1/√2', 'pecahan, pembilang satu, penyebut akar 2, akhir pecahan');
    });
  });

  group('tulisan biasa tidak berubah', () {
    for (final text in [
      'anak-anak bermain di taman',
      'kirim e-mail ke guru',
      'dan/atau',
      'kecepatan 60 km/jam',
      'Proklamasi 17/08/1945',
      'Jakarta - Bandung',
      'Musim hujan (misalnya Januari)',
      'Indonesia beriklim tropis.',
      'sinar-x',
      'tahun 2026',
      'Lahir 01/02/2010, tinggal di Surabaya',
      'Laki-laki dan/atau perempuan',
      'jarak 120 km/jam/2',
    ]) {
      test(text, () => expect(mathSpeech(text), text));
    }

    test('penanda butir daftar tetap, isinya tetap diubah', () {
      says('- kemarau', '- kemarau');
      says('- 2 + 2 = 4', '- 2 tambah 2 sama dengan 4');
    });

    test('hanya kurung matematika yang dibaca', () {
      says(
        'Luas persegi (sisi × sisi) adalah s²',
        'Luas persegi buka kurung sisi kali sisi tutup kurung adalah s '
            'pangkat dua',
      );
      says('Lihat (contoh) lalu 2 + 2', 'Lihat (contoh) lalu 2 tambah 2');
    });

    test('beberapa baris diubah per baris', () {
      says(
        'Rumus:\nx² + 1\nSelesai',
        'Rumus:\nx pangkat dua tambah 1\nSelesai',
      );
    });
  });

  test('angka dalam kata', () {
    expect(numberWords(0), 'nol');
    expect(numberWords(11), 'sebelas');
    expect(numberWords(15), 'lima belas');
    expect(numberWords(40), 'empat puluh');
    expect(numberWords(105), 'seratus lima');
    expect(numberWords(1250), 'seribu dua ratus lima puluh');
    expect(numberWords(2500000), 'dua juta lima ratus ribu');
  });

  test('hasMathSymbols', () {
    expect(hasMathSymbols('x² + 1'), isTrue);
    expect(hasMathSymbols('anak-anak'), isFalse);
  });
}
