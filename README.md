<div align="center">

<img src="assets/logo_aprevo.png" alt="Logo APREVO" width="110">

# APREVO

*Into knowledge, endlessly accessible*

Media pembelajaran interaktif *audio-first* untuk siswa tunanetra.

[Buka versi web](https://jwnbie.github.io/Proyek-Telematika-APREVO/) · [Panduan deploy](docs/deploy.md) · [Kontrak API](docs/kontrak-api.md) · [Uji TalkBack](docs/uji-talkback.md)

</div>

APREVO membantu guru mengubah bahan ajar menjadi materi yang bisa didengar, lalu
siswa tunanetra mempelajarinya secara mandiri dengan TalkBack, pembaca layar
bawaan Android. Satu aplikasi dipakai guru dan siswa, dan tersedia sebagai
aplikasi Android serta versi web.

Versi saat ini: **1.4.3 (build 15)**.

## Tampilan

| Layar awal | Halaman materi | Kuis | Tanya AI |
|:---:|:---:|:---:|:---:|
| <img src="docs/gambar/siswa-layar-awal.png" alt="Layar awal APREVO dengan maskot Odi, tombol Masuk, dan tombol Daftar" width="190"> | <img src="docs/gambar/siswa-materi.png" alt="Halaman materi akar kuadrat dengan tombol Halaman berikutnya" width="190"> | <img src="docs/gambar/siswa-kuis.png" alt="Soal pilihan ganda dengan umpan balik Benar, Hebat" width="190"> | <img src="docs/gambar/siswa-tanya-ai.png" alt="Percakapan siswa dengan Odi di tab Tanya AI" width="190"> |

| Kelas guru | Kelola kelas | Progres siswa | Insight AI |
|:---:|:---:|:---:|:---:|
| <img src="docs/gambar/guru-kelas.png" alt="Daftar kelas guru dengan kode akses kelas" width="190"> | <img src="docs/gambar/guru-kelola-kelas.png" alt="Halaman kelas dengan tombol Unggah materi, Bank materi, dan Buat soal dengan AI" width="190"> | <img src="docs/gambar/guru-progres.png" alt="Tabel nilai pre-test, post-test, dan kenaikan tiap siswa" width="190"> | <img src="docs/gambar/guru-insight.png" alt="Rangkuman Insight AI untuk kelas" width="190"> |

Semua layar di atas memakai data contoh.

## Fitur

**Siswa**

- Bergabung ke kelas dengan kode akses 6 huruf.
- Membaca materi per halaman, mencari isi materi, dan memutar materi audio atau video.
- Mengerjakan pre-test dan post-test dengan umpan balik bunyi dan teks.
- Bertanya ke **Tanya AI** lewat teks atau suara. Odi menjawab dari isi materi dulu.
- Mengisi presensi dan melihat progres belajar dalam bentuk bintang.

**Guru**

- Mengunggah PDF, Word, PowerPoint, Excel, CSV, teks, gambar, audio, atau video.
  Bahan diubah menjadi halaman yang ramah pembaca layar.
- Menempel teks, membuat draf materi dari Capaian Pembelajaran dengan AI, atau
  menyalin materi dari **Bank materi** antarguru.
- Membuat soal pilihan ganda, benar atau salah, isian singkat, dan puzzle urutan.
  Semua jenis kecuali isian singkat juga bisa dibuatkan drafnya oleh AI.
- Mengatur jadwal kuis, presensi, anggota kelas, dan cara baca singkatan.
- Melihat progres tiap siswa dan rangkuman **Insight AI**.

Hasil AI bisa salah. Guru memeriksa draf materi, soal, dan deskripsi gambar
sebelum diterbitkan ke siswa.

## Aksesibilitas

- **Suara hanya dari pembaca layar.** APREVO tidak punya suara bicara sendiri dan
  tidak memakai gestur khusus, jadi tidak bertabrakan dengan TalkBack.
- **Rumus dibaca dengan batas yang jelas.** `√(9 + 16)` dibaca "akar dari 9 tambah
  16, akhir akar", sedangkan `√9 + 16` dibaca "akar 9, akhir akar, tambah 16".
- **Singkatan bisa diatur per kelas**, misalnya TIK dibaca "te i ka". Teks di layar
  tidak berubah.
- **Perubahan penting diumumkan**, misalnya pindah halaman, pindah soal, dan hasil
  jawaban, disertai bunyi pendek untuk benar dan salah.
- **Gambar punya deskripsi**, dan gambar hiasan disembunyikan dari pembaca layar.
- **Area sentuh tombol minimal 56 dp**, dan animasi berhenti kalau dimatikan di
  pengaturan aksesibilitas.
- **Benar dan salah tidak dibedakan lewat warna saja**, tetapi juga lewat ikon dan
  kata-kata.

APREVO diuji coba bersama guru dan siswa SLB A YPAB Gebang Putih, Surabaya, pada
10 November dan 8 Desember 2026. Perbaikan setelah uji coba kedua belum diuji
ulang bersama pengguna.

## Teknologi

| Bagian | Teknologi |
|---|---|
| Aplikasi | Flutter (Android dan web) |
| Backend | FastAPI, Python 3.12, di Render |
| Database, akun, dan file | Supabase (PostgreSQL, Auth, Storage) |
| AI | Google Gemini |
| Versi web | GitHub Pages lewat GitHub Actions |

```mermaid
flowchart TD
    A[Aplikasi Flutter] -->|Masuk dan daftar| B[Supabase Auth]
    A -->|REST API| C[Backend FastAPI]
    C --> D[Supabase PostgreSQL dan Storage]
    C --> E[Google Gemini]
```

## Menjalankan di laptop

Kebutuhan: Flutter dengan Dart 3.13.3 atau lebih baru, dan Python 3.12 kalau mau
menjalankan backend sendiri.

### Aplikasi

1. Ambil kode dan paketnya:

   ```bash
   git clone https://github.com/jwnbie/Proyek-Telematika-APREVO.git
   cd Proyek-Telematika-APREVO
   flutter pub get
   ```

2. Salin `config/app_env.example.json` menjadi `config/app_env.json`, lalu isi
   `SUPABASE_URL` dan `SUPABASE_ANON_KEY`.
3. Jalankan di HP, emulator, atau Chrome:

   ```bash
   flutter run --dart-define-from-file=config/app_env.json
   ```

Secara bawaan, aplikasi memakai backend APREVO di Render. Permintaan pertama bisa
butuh sekitar satu menit karena servernya tidur saat tidak dipakai.

### Backend (opsional)

1. Pasang paketnya di dalam *virtual environment*:

   ```bash
   cd backend
   python -m venv venv
   venv\Scripts\activate          # macOS/Linux: source venv/bin/activate
   pip install -r requirements-dev.txt
   ```

2. Salin `.env.example` menjadi `.env`, lalu isi kunci Supabase dan Gemini.
3. Jalankan server, lalu buka `http://localhost:8000/docs`:

   ```bash
   uvicorn main:app --reload
   ```

4. Arahkan aplikasi ke server itu. Contoh untuk emulator Android:

   ```bash
   flutter run --dart-define-from-file=config/app_env.json --dart-define=API_BASE_URL=http://10.0.2.2:8000
   ```

Backend memakai database Supabase milik tim. File di `backend/migrations/`
melengkapi tabel dasar (`users`, `materials`, kuis, dan soal) yang sudah ada di proyek
itu, jadi belum cukup untuk membuat database baru dari nol.

> **Jaga kuncinya.** Kunci `service_role` dan `GEMINI_API_KEY` hanya untuk backend.
> Jangan memasukkannya ke aplikasi, dan jangan meng-commit `.env`,
> `config/app_env.json`, `key.properties`, atau keystore.

## Tes

```bash
flutter analyze
flutter test
```

```bash
cd backend
pytest
```

Untuk versi 1.4.3, 407 tes aplikasi dan 684 tes backend lulus. Tes otomatis tidak
menggantikan uji langsung dengan TalkBack; langkahnya ada di
[docs/uji-talkback.md](docs/uji-talkback.md).

## Build dan rilis

```bash
flutter build apk --release --dart-define-from-file=config/app_env.json
```

Hasilnya ada di `build/app/outputs/flutter-apk/app-release.apk`. Build ini butuh
keystore proyek. Cara membuat keystore, memasang backend di Render, menjalankan
migrasi database, dan mengaktifkan login Google ada di
[docs/deploy.md](docs/deploy.md).

Versi web terbit otomatis setiap kode aplikasi masuk ke `main` dan lulus tes.

## Struktur folder

```text
lib/
  config/       alamat server, Supabase, dan versi aplikasi
  data/         penyimpanan data aplikasi, buku panduan, dan tur Odi
  models/       bentuk data kelas, materi, kuis, presensi, dan progres
  screens/      layar umum, student/ untuk siswa, teacher/ untuk guru
  services/     API, pengumuman TalkBack, pembacaan rumus, pelafalan, bunyi
  theme/        warna, huruf, dan gaya tombol
  widgets/      komponen bersama, termasuk Odi dan menu bawah
backend/
  main.py       endpoint API
  ai_*.py       fitur AI: materi, soal, gambar, chat, dan insight
  converters/   pengubah Word, PowerPoint, tabel, dan teks menjadi materi
  curriculum/   data Capaian Pembelajaran dan buku resmi
  migrations/   perubahan skema database, dijalankan berurutan
  tests/        tes backend
assets/         logo, maskot Odi, huruf Poppins, dan efek bunyi
docs/           panduan deploy, kontrak API, dan uji TalkBack
test/           tes aplikasi
```

## Tim

Proyek Telematika, Kelompok 9, Departemen Teknik Komputer, Institut Teknologi
Sepuluh Nopember.

- **Lu'bah Al 'Aini** ([@jwnbie](https://github.com/jwnbie)): frontend dan aksesibilitas
- **Hasna Widyaningrum** ([@haswium](https://github.com/haswium)): backend dan AI
