# PRD Pengembangan: dari perekam riset ke aplikasi jadi

Status: kode F1, F2, dan F3 selesai 27 Desember 2026 dan baru diuji di simulator; F0 (bukti di perangkat asli) belum dikerjakan. Batas pendaftaran: **1 Februari 2027**.

Dokumen ini menjelaskan apa yang dibangun, urutannya, dan kapan sebuah bagian dianggap selesai.

| Dokumen | Dipakai untuk |
|---|---|
| [PRD.md](PRD.md) | Masalah, pengguna, bukti, dan ukuran keberhasilan. Tetap berlaku. |
| [tiket.md](tiket.md) | Tiket riset M1–M7 dan S1–S3. Tetap berlaku. |
| **Dokumen ini** | Merinci S4–S8 menjadi fase F0–F5 dan menambah tiket M8. |
| [arsitektur.md](arsitektur.md) | Lapisan kode yang sudah ada. Bagian 6 di sini meneruskannya. |
| [Figma](https://www.figma.com/design/kDbeHE5LLtzfQHTtU2T1yV/Untitled), halaman "Desain v3.1 · Berwarna" | Tampilan 77 layar. |
| [design/motion](design/motion/README.md) | Gerak, prototipe, dan 18 file Lottie. |

Penanda: 🔶 asumsi yang belum terbukti, 🔵 pertanyaan yang harus dijawab.

## 1. Ringkasan

Aplikasi yang ada sekarang adalah **perekam data untuk riset**. Desainnya sudah menggambarkan **aplikasi latihan** dengan 77 layar. PRD ini menjembatani keduanya dalam tiga rilis sebelum batas pendaftaran:

1. **R1, jam bisa menghitung.** Pilih latihan, hitung repetisi, getar saat target tercapai. Tanpa iPhone.
2. **R2, jam bisa membandingkan.** Rekam acuan, lalu hasil "mirip acuan" atau "berbeda dari acuan".
3. **R3, iPhone ikut bekerja.** Rencana dikirim ke jam, riwayat masuk ke iPhone, data bisa dihapus.

Rilis itu memuat 69 dari 77 layar. Delapan layar sisanya ditunda karena metodenya belum terbukti atau tidak dibutuhkan untuk demo.

**Yang paling menentukan jadwal bukan kode.** Kode M1, M2, dan S1–S3 ditulis dalam satu hari (26 Desember). Yang tidak bisa dipercepat adalah bukti di jam asli, persetujuan fisioterapis, dan rekaman peserta pada dua hari berbeda.

## 2. Kondisi sekarang

Diperiksa 27 Desember 2026 pada commit `2499942`.

| Bagian | Kondisi | Bukti |
|---|---|---|
| Penghitung repetisi (Python) | Jadi | Selisih maksimal 1 pada 114 dari 120 set untuk tiga latihan versi 1 |
| Batas pribadi dari acuan (Python) | Jadi, belum diuji di Apple Watch | PHYTMO: 72–87% gerakan salah tertangkap, 3–9% gerakan benar keliru ditegur |
| Perekam di jam | Jadi, belum dicoba di jam asli | 15 uji unit lolos di simulator |
| Kirim rekaman ke iPhone | Jadi, belum dicoba di perangkat asli | 4 uji unit lolos; `transferFile` tidak didukung simulator |
| Hitung dan bandingkan di jam | Belum ada | – |
| Rencana, riwayat, dan acuan di iPhone | Belum ada | iPhone baru menampilkan daftar berkas |
| Tampilan sesuai desain | Belum ada | Kode memakai `List` bawaan sistem |

**Perangkat:** Xcode sudah melihat iPhone 15 Anda, tetapi **belum melihat Apple Watch**. Ini hambatan pertama; lihat F0.

## 3. Temuan yang mengubah rencana

Desain, tiket, dan bukti ternyata tidak selalu cocok. Keputusan di kolom kanan berlaku kecuali Anda mengubahnya.

| # | Temuan | Keputusan |
|---|---|---|
| T1 | Desain menulis "9 dari 12 mirip" dan "3 terakhir lebih pendek". Metode M2 hanya menilai **satu set utuh**, bukan tiap repetisi. | Status set tetap dari metode M6. Tinggi tiap lipatan diambil dari besar ayunan tiap repetisi. Angka "9 dari 12" hanya tampil bila tiket **M8** lolos. |
| T2 | Layar "Latihan mana?" butuh pengenal latihan. Model yang ada dilatih dari SPAR (GPL-3.0), dan akurasinya per 4 detik turun ke 0,58–0,66 pada orang terburuk. | Ditunda. Akibatnya syarat K5 "latihan tampak berbeda dari pilihan" juga ditunda. |
| T3 | "Hapus semua data" bisa ikut menghapus rekaman peserta riset, karena keduanya berada di aplikasi yang sama. | Data latihan disimpan di folder terpisah, `Latihan/`. Tombol hapus hanya menyentuh folder itu. |
| T4 | Acuan minimal 8 repetisi, tetapi metode juga butuh minimal **10 detik gerakan**. Pada SPAR, 8 dari 120 set begitu cepat sehingga 8 repetisi selesai sebelum 10 detik. | Rekaman baru dianggap cukup bila kedua syarat terpenuhi. |
| T5 | Teks izin di jam berbunyi "Data tetap di jam Anda", padahal rekaman dikirim ke iPhone. | Diganti di F0: "Data tetap di Apple Watch dan iPhone kamu." |
| T6 | Desain memuat tiga layar izin sensor. Dokumentasi Apple yang diperiksa menyebut jendela izin untuk API lain, seperti `CMMotionActivityManager`, bukan untuk `CMMotionManager` yang dipakai di sini. | Periksa di jam asli pada F0. Bila jendela izin tidak pernah muncul, `j-izin-sensor` menjadi penjelasan biasa, dan `j-izin-ditolak` serta `p-status-izin` dihapus. Baris "Menunggu izin di jam" di `p-pindah-ke-jam` ikut dihapus. |
| T7 | Desain menyapa "kamu", tetapi teks izin sensor di kode menyapa "Anda". | Aplikasi memakai "kamu". |
| T8 | Animasi Lottie untuk iPhone tidak bisa langsung dipakai di jam. | Animasi jam ditulis di SwiftUI menurut tab "Katalog gerak". Lihat bagian 7. |

### M8 · Penilaian tiap repetisi (tiket baru)

Dikerjakan bersama M6, dengan data dan pembagian orang yang sama.

- [ ] Ayunan tiap repetisi diambil dari `RepCounter`, lalu dibagi nilai tengah ayunan di acuan.
- [ ] Batas "lebih pendek" dipilih dari dua orang penyetel, lalu dikunci sebelum data uji dibuka.
- [ ] Pada set `short` milik orang uji, minimal 80% repetisi ditandai lebih pendek 🔶.
- [ ] Pada set `good` milik orang uji, maksimal 10% set memuat repetisi yang ditandai 🔶.

**Bila gagal:** pita tetap tampil sebagai gambar, tanpa angka "x dari y mirip" dan tanpa kalimat "lebih pendek". Teksnya cukup "Berbeda dari acuan".

**Batas yang diketahui:** repetisi yang ayunannya di bawah 30% dari biasanya tidak dihitung sama sekali, jadi tidak akan muncul di pita.

## 4. Lingkup rilis

Awalan `j-` berarti Apple Watch dan `p-` berarti iPhone. Nama layar sama dengan yang ada di prototipe.

| Rilis | Target | Layar | Jumlah |
|---|---|---|---|
| **R1** Hitung di jam | 14 Jan, Clinic pertama | `j-izin-sensor` `j-izin-ditolak` `j-sensor-tidak-ada` `j-pilih-latihan` `j-siap` `j-bersiap` `j-repetisi-8` `j-layar-redup` `j-akhiri-di-8` `j-sesi-terhenti` `j-belum-terbaca` `j-target-tercapai` `j-lewat-target` `j-hanya-dihitung` `j-koreksi` `j-hapus-set` `j-selesai` | 17 |
| **R2** Bandingkan di jam | 19 Jan, Clinic kedua | `j-ajakan` `j-merekam` `j-hentikan-rekaman` `j-rekaman-terputus` `j-acuan-kurang` `j-cukup` `j-periksa` `j-buang-rekaman` `j-tersimpan` `j-acuan-diganti` `j-membandingkan` `j-hasil-mirip` `j-hasil-berbeda` `j-tanpa-acuan` | 14 |
| **R3a** Persiapan dan rencana | 22 Jan | `p-pembuka` `p-pilih-latihan` `p-belum-didukung` `p-lengan-dan-target` `p-ringkasan-rencana` `p-pindah-ke-jam` `p-belum-ada-jam` `p-aplikasi-belum-di-jam` `p-hitung-dulu` `j-menunggu-rencana` `j-pasang-jam` `j-jam-siap` `j-semua-selesai` | 13 |
| **R3b** Hasil di iPhone | 22 Jan | `p-hari-ini` `p-hari-ini-kosong` `p-riwayat` `p-riwayat-kosong` `p-jam-belum-terhubung` `p-rincian-satu-hari` `p-detail-set` `p-detail-set-mirip` `p-detail-tanpa-acuan` `p-koreksi-jumlah` `p-hapus-set` | 11 |
| **R3c** Data dan privasi | 22 Jan | `p-kelola-data` `p-konfirmasi-hapus` `p-data-terhapus` `p-menunggu-jam` `p-status-izin` `p-tentang-aplikasi` | 6 |
| **R3d** Acuan di iPhone | 22 Jan | `p-daftar-acuan` `p-detail-acuan` `p-acuan-kosong` `p-ganti-acuan` `p-rekam-di-jam` `p-rencana-latihan` `p-rencana-diperbarui` `p-hentikan-latihan` | 8 |
| **Setelah 1 Feb** | – | `p-dua-lengan` `j-lengan-kiri` `j-lanjut-lengan-kiri` `j-latihan-mana` `j-latihan-diganti` `p-set-untuk-dibahas` `p-sudah-dibahas` `p-tidak-ada-yang-berbeda` | 8 |

**Selama layar yang ditunda belum ada:**
- Pilihan lengan hanya satu, kanan atau kiri. Bentuk datanya sudah memuat lengan, jadi dua lengan nanti tidak mengubah data lama.
- Kartu "Untuk fisioterapis" di `p-hari-ini` disembunyikan. Tombol yang tidak melakukan apa pun tidak boleh tampil.

**Bila terlambat, potong dengan urutan ini:** R3d, lalu R3a (jam memakai rencana bawaan), lalu R3b selain riwayat dan rincian. R3c tidak dipotong selama ada data yang disimpan di iPhone.

## 5. Kebutuhan per fase

Sebuah fase selesai bila semua syaratnya tercentang **dan** pemeriksaan di bagian 9 lolos.

### F0 · Bukti di perangkat asli
Tiket S1, sisa S2 dan S3. Perlu tangan Anda. Target 28 Desember, paling lambat 1 Januari.

- [ ] Apple Watch terlihat di Xcode, dan aplikasi terpasang. Seri dan versi watchOS dicatat.
- [ ] Rekaman 60 detik dengan layar menyala dan 60 detik dengan pergelangan turun: laju median 45–55 Hz, jeda terpanjang di bawah 0,2 detik.
- [ ] Rekam satu set saat iPhone jauh, lalu dekatkan. Jumlah sampel di jam, iPhone, dan Mac sama.
- [ ] Jendela izin sensor dicatat: muncul atau tidak (T6).
- [ ] Menekan Digital Crown di tengah set: catat apakah sesi latar berhenti.
- [ ] Teks izin diperbaiki (T5).

**Bila laju sensor gagal saat pergelangan turun:** coba `HKWorkoutSession`. Konsekuensinya, aplikasi perlu izin HealthKit dan latihan ikut memengaruhi cincin aktivitas.

### F1 · Hitung repetisi di jam (R1)
Tiket S4. Kodenya bisa dimulai sekarang, karena M1 sudah selesai. Pengujian terakhirnya menunggu F0.

*Sebagai orang yang berlatih sendiri, saya ingin jam menghitung repetisi, supaya saya bisa fokus pada gerakan.*

- [ ] `RepCounter` versi Swift menghitung pada sampel yang sama persis dengan Python, untuk ketujuh contoh di `ml/fixtures/reps.json`.
- [ ] Hitungan dimulai setelah hitung mundur 3 detik. Gerakan sebelum itu diabaikan.
- [ ] Angka di layar bertambah paling lambat 2 detik setelah repetisi selesai.
- [ ] Jam bergetar tepat satu kali saat target tercapai, juga saat layar redup. Repetisi setelahnya tetap dihitung.
- [ ] Menekan Selesai sebelum target memunculkan konfirmasi "Akhiri di 8?".
- [ ] Tanpa repetisi selama 15 detik 🔶, muncul "Belum terbaca".
- [ ] Bila sesi terputus atau aplikasi mati, repetisi yang sudah dihitung masih ada saat aplikasi dibuka lagi.
- [ ] Jumlah bisa dikoreksi. Hitungan asli dari sensor tetap disimpan terpisah.
- [ ] Set bisa dihapus dengan konfirmasi.
- [ ] Sebelum R3a ada, jam memakai rencana bawaan: tiga latihan, lengan kanan, 12 repetisi, 3 set.
- [ ] Di jam asli: tiga latihan, masing-masing 10 repetisi, dan selisihnya dicatat.

### F2 · Rekam acuan dan bandingkan (R2)
Tiket S5. Perekaman bisa dibangun lebih awal. Perbandingannya menunggu keputusan M6.

*Sebagai orang yang didampingi fisioterapis, saya ingin merekam contoh gerakan saya, supaya set di rumah bisa dibandingkan dengannya.*

- [ ] Tombol Selesai baru aktif setelah minimal 8 repetisi **dan** 10 detik gerakan (T4).
- [ ] Rekaman yang terputus atau kurang tidak pernah menjadi acuan.
- [ ] Setelah merekam, pengguna melihat jumlahnya, lalu memilih Ulang atau Simpan.
- [ ] Acuan lama tetap dipakai sampai acuan baru disimpan.
- [ ] Jumlah set acuan mengikuti hasil M6: 1, 2, atau 3. **Desain baru menggambarkan satu set.** Bila M6 memilih lebih, ketiga layar rekam perlu tambahan "set 1 dari n".
- [ ] Hasil muncul paling lambat 3 detik setelah set selesai, dengan teks dan ikon.
- [ ] Tanpa acuan, hasilnya "Belum ada acuan", dan jumlah tetap tersimpan.
- [ ] Set tidak dibandingkan, dan tampil "Hanya dihitung", bila durasinya di bawah 4 detik, ada jeda sensor di atas 0,2 detik, atau set sempat terputus.
- [ ] Hasil Swift sama dengan Python pada contoh di `ml/fixtures/reference.json`. Berkas ini belum ada dan dibuat di M6 dari sinyal buatan.
- [ ] Kata "salah" dan "benar" tidak muncul di layar mana pun.

### F3 · iPhone (R3)
Tiket S6, diperluas. Tidak bergantung pada data peserta.

*Sebagai pengguna, saya ingin mengatur latihan di iPhone dan melihat hasilnya di sana, supaya saya tahu apakah porsinya terpenuhi.*

**R3a, persiapan dan rencana**
- [ ] Pengguna memilih satu sampai tiga latihan, lengan, jumlah repetisi, dan jumlah set.
- [ ] Rencana sampai ke jam walau jam sedang tidak terhubung saat dikirim.
- [ ] iPhone membedakan "belum ada jam" dari "aplikasi belum ada di jam".
- [ ] Pengguna bisa mulai tanpa acuan.

**R3b, hasil**
- [ ] Set muncul di iPhone setelah jam terhubung, tanpa dobel dan tanpa hilang.
- [ ] Hari ini, Riwayat, dan rincian menampilkan tanggal, latihan, jumlah, dan hasil.
- [ ] Keadaan kosong dan "jam belum terhubung" memakai layarnya sendiri.
- [ ] Koreksi jumlah tidak mengubah hasil perbandingan. Hapus set berlaku di kedua perangkat.

**R3c, data dan privasi**
- [ ] "Hapus semua data" menghapus set, acuan, dan rencana di iPhone saat itu juga.
- [ ] Bila jam jauh, iPhone menampilkan "Tinggal data di jam" sampai jam mengonfirmasi.
- [ ] Set lama yang baru tiba dari jam setelah penghapusan tidak muncul kembali.
- [ ] Rekaman riset tidak ikut terhapus (T3).
- [ ] Kredit BodyParts3D tampil di Tentang aplikasi.

**R3d, acuan**
- [ ] Acuan tampil dengan tanggal dan jumlah repetisinya.
- [ ] Hasil set lama tidak berubah saat acuan diganti.
- [ ] Mengubah target tidak menghapus acuan. Menghentikan latihan tidak menghapus riwayat.

### F4 · Kualitas
Tiket S7. Target 24 Januari.

- [ ] Semua batas di bagian 8 diukur di jam asli, dan angkanya ditulis di [tiket.md](tiket.md).
- [ ] VoiceOver dapat menyelesaikan alur utama: pilih, mulai, selesai, dan baca hasil.
- [ ] Ukuran teks terbesar tidak memotong angka, tombol, atau hasil.
- [ ] Semua gerak dekoratif berhenti saat Kurangi Gerakan aktif.
- [ ] Tampilan diperiksa di jam terkecil yang didukung (40 mm) dan di ukuran jam Anda.

### F5 · Rilis portofolio
Tiket S8 dan M7. Target 29 Januari.

- [ ] Video 15–30 detik dari jam asli. Data simulasi diberi tulisan "Simulasi".
- [ ] README berbahasa Inggris: tujuan, cara menjalankan, hasil, keterbatasan, sumber data.
- [ ] Setiap angka bisa dibuat ulang dengan perintah di repo.
- [ ] Lisensi repo dipilih setelah syarat GPL-3.0 dari SPAR diperiksa.

## 6. Rancangan teknis

### Mode riset dan mode latihan

Perekam riset masih dibutuhkan sampai M5 selesai, jadi tidak boleh dihapus. Keduanya tetap satu aplikasi. Layar awal jam memilih mode dari satu tanda kompilasi, `RISET`, supaya pengguna biasa tidak pernah melihat kode peserta.

**Aturan aman:** selama M5 berjalan, jam yang dipakai merekam peserta tidak dipasangi versi baru di antara hari pertama dan hari kedua seorang peserta.

### Susunan kode

```mermaid
flowchart TD
  subgraph Shared[app/Shared]
    M[Latihan, Rencana, SetLatihan, RingkasanAcuan, Pesan]
  end
  subgraph Watch[Apple Watch]
    WP[Layar] --> SL[SesiLatihan]
    SL --> RC[RepCounter]
    SL --> PB[Pembanding]
    SL --> RS[RecordingSession, sudah ada]
    WD[Data: SetStore, AcuanStore, PhoneLink] --> SL
  end
  subgraph Phone[iPhone]
    PP[Layar] --> PD[Data: SetStore, RencanaStore, WatchLink]
  end
  M --- Watch
  M --- Phone
```

- `RepCounter`, `Pembanding`, dan `SesiLatihan` masuk ke Domain dan tidak mengimpor CoreMotion, WatchKit, WatchConnectivity, atau SwiftUI.
- `RecordingSession` tetap mengurus sensor dan sesi latar. Penerima sampelnya diperluas: berkas CSV (riset), penghitung (latihan), atau keduanya (rekam acuan). Ke-15 uji yang ada harus tetap lolos.
- `RepCounter` dan `Pembanding` berjalan di antrean serial yang sama dengan sensor. Layar hanya menerima kabar saat hitungan berubah.

### Alur satu set

```mermaid
stateDiagram-v2
  [*] --> Siap
  Siap --> Mundur: Mulai
  Mundur --> Berjalan: 3 detik
  Berjalan --> Berjalan: repetisi, simpan titik aman
  Berjalan --> TargetTercapai: jumlah = target, getar sekali
  TargetTercapai --> TargetTercapai: lewat target
  Berjalan --> Terhenti: sesi terputus
  TargetTercapai --> Terhenti: sesi terputus
  Terhenti --> Berjalan: Lanjut
  Berjalan --> Membandingkan: Selesai
  TargetTercapai --> Membandingkan: Selesai
  Terhenti --> Hasil: Akhiri, hanya dihitung
  Membandingkan --> Hasil
  Hasil --> [*]
```

### Bentuk data

| Data | Isi | Pemilik |
|---|---|---|
| `Rencana` | latihan, lengan, repetisi, set, waktu diubah | iPhone |
| `SetLatihan` | id, latihan, lengan, urutan, mulai, selesai, target, jumlah dari sensor, jumlah koreksi, ayunan tiap repetisi, tinggi relatif terhadap acuan, hasil, id acuan, versi metode, revisi | Jam sampai terkirim, lalu iPhone |
| Acuan | sinyal mentah dan ringkasannya | Jam |
| `RingkasanAcuan` | id, latihan, lengan, tanggal, jumlah repetisi, ayunan | Salinan di iPhone |

- **Hasil dibekukan di dalam set.** Karena itu, hasil lama tidak berubah saat acuan atau metode diganti.
- **Sinyal mentah acuan disimpan** supaya bisa dihitung ulang bila metode berubah setelah M6. Sinyal mentah set latihan tidak disimpan.
- **Penyimpanan:** satu berkas JSON per set, ditulis sekaligus (*atomic*), dengan kode yang sama di kedua perangkat. Pindah ke SwiftData bila membuka riwayat berisi 3.000 set lebih lama dari 0,3 detik.

### Pengiriman

| Arah | Isi | Cara | Alasan |
|---|---|---|---|
| iPhone → jam | Rencana dan perintah hapus | `updateApplicationContext` | Hanya keadaan terakhir yang penting |
| Jam → iPhone | Set, ringkasan acuan, status izin | `transferUserInfo` | Berurutan dan tetap terkirim saat aplikasi ditangguhkan |
| iPhone → jam | Tanda terima, koreksi jumlah, dan penghapusan satu set | `transferUserInfo` | Tidak boleh ada yang terlewat |

- Set yang sama dikenali dari id. Bila isinya berbeda, revisi tertinggi yang dipakai; bila sama, versi iPhone menang.
- Set yang dihapus meninggalkan tanda hapus berisi id dan revisi, supaya kiriman lama tidak memunculkannya lagi.
- Jam menyimpan set sampai ada tanda terima, dan paling cepat 7 hari setelahnya baru menghapusnya sendiri.
- "Hapus semua" dikirim sebagai waktu. Kedua perangkat membuang set, acuan, dan rencana yang dibuat sebelum waktu itu, dan iPhone menolak set lama yang datang terlambat.
- **Simulator tidak mendukung `transferUserInfo` dan `transferFile`.** Aturan di atas diuji dengan penghubung tiruan. Pengiriman sungguhan hanya bisa dibuktikan di perangkat asli.

### Batas watchOS yang memengaruhi kode

- Sesi latar hanya bisa dimulai saat aplikasi aktif, dan hanya satu dalam satu waktu. Karena itu sesi dimulai dari tombol Mulai, satu sesi per set.
- Sistem menghentikan sesi yang memakai CPU terlalu tinggi dalam jendela 60 detik. Pembandingan dilakukan sekali setelah set selesai, bukan terus-menerus.
- Saat pergelangan turun, layar tetap terlihat dalam keadaan redup. Layar redup hanya menampilkan angka dan cincin, tanpa animasi.

Sumber: dokumentasi Apple untuk [sesi latar](https://developer.apple.com/documentation/watchkit/using-extended-runtime-sessions), [transferUserInfo](https://developer.apple.com/documentation/watchconnectivity/wcsession/transferuserinfo(_:)), dan [layar redup](https://developer.apple.com/documentation/swiftui/environmentvalues/isluminancereduced).

## 7. Dari desain ke SwiftUI

| Hal | Aturan |
|---|---|
| Warna | Raspberi `#D62A6F` untuk aksi utama dan sorotan; tinta `#24131C`; teks kedua `#5C4A53`; merah muda `#FFB6D0` dan `#FFE8F0`; latar `#FCF7F9` dan `#F6EEF1`. Disimpan di Asset Catalog dengan nama fungsi, bukan nama warna. |
| Huruf | Urbanist, dipasang dengan `Font.custom(_:size:relativeTo:)` supaya ikut ukuran teks sistem. |
| Komponen bersama | Pita repetisi, cincin repetisi, gambar bahu, titik sendi, tombol pil, lencana hasil. Dibangun sekali, dipakai semua layar. |
| Pita repetisi | Digambar dengan `Shape` dari data. Tidak memakai gambar atau Lottie, karena tinggi tiap lipatan berasal dari repetisi asli. |
| Gambar bahu | 14 gambar di `design/motion/prototipe/gambar/`, dua lapis: dasar abu-abu dan otot. |
| Gerak | Durasi dan kurva mengikuti tab "Katalog gerak". Semua animasi jam memakai SwiftUI. |
| Lottie di iPhone | Dipakai hanya bila SwiftUI tidak cukup, karena menambah satu pustaka luar. Mulai tanpa Lottie 🔶. |
| Ukuran jam | Desain dibuat untuk satu ukuran. Teks dan cincin menyesuaikan lebar, dan isi boleh digulir di jam 40 mm. |
| Mode gelap iPhone | Belum ada di desain. Rilis pertama dikunci ke tampilan terang. |

Urutan membangun: warna dan huruf, lalu komponen bersama, lalu layar. Setiap layar punya `#Preview` untuk keadaan normal dan keadaan gagalnya.

## 8. Batas mutu

| Hal | Batas | Cara mengukur |
|---|---|---|
| Hitungan | Selisih maksimal 1 pada minimal 90% set | Rekaman sendiri, M6 |
| Salah tegur | Maksimal 10% set benar, dengan minimal 80% set yang diubah tertangkap 🔶 | Rekaman sendiri, acuan dari hari berbeda |
| Waktu pembandingan | Maksimal 50 ms | Di jam asli |
| Baterai | Maksimal 5% untuk 15 menit latihan 🔶 | Di jam asli, layar bergantian menyala dan redup |
| Kehilangan data | Paling banyak satu repetisi saat aplikasi mati | Matikan aplikasi di tengah set |
| Jaringan | Tidak ada permintaan internet sama sekali | Cari `URLSession` di kode, lalu periksa saat aplikasi berjalan |
| Area sentuh | Minimal 44 pt di iPhone | Pemeriksa Aksesibilitas Xcode |
| Bahasa | "Mirip acuan" atau "berbeda dari acuan"; tanpa derajat dan tanpa saran medis | Pemeriksaan teks sebelum commit |

## 9. Pengujian

| Lapis | Isi | Kapan |
|---|---|---|
| Kesamaan Python dan Swift | `reps.json` dan `reference.json` | Setiap commit yang menyentuh `ml/` atau Domain |
| Uji unit | Alur satu set, penyimpanan, aturan revisi dan hapus, penghubung tiruan | Setiap commit |
| Simulator | Tampilan semua layar di 40 mm, 46 mm, dan iPhone, dengan data contoh | Setiap akhir rilis |
| Perangkat asli | Sensor, getar, layar redup, pengiriman, baterai | F0, lalu setiap akhir rilis |

Perintah berikut sudah dicoba dan lolos pada 27 Desember 2026. Keduanya bisa dijalankan bersamaan dari folder `app`:

```bash
xcodebuild test -project LatihanBahu.xcodeproj -scheme "LatihanBahu Watch App" -destination 'platform=watchOS Simulator,name=Apple Watch Series 12 (46mm)' -derivedDataPath build/watch -only-testing:"LatihanBahu Watch AppTests"
```

```bash
xcodebuild test -project LatihanBahu.xcodeproj -scheme LatihanBahu -destination 'platform=iOS Simulator,name=iPhone 18 Pro' -derivedDataPath build/ios -only-testing:LatihanBahuTests
```

**Sebuah pekerjaan selesai bila:** syaratnya tercentang, uji unit lolos, layarnya sudah dilihat di simulator, dan bagian yang memakai sensor atau pengiriman sudah dicoba di perangkat asli. Bila belum dicoba di perangkat asli, tulis begitu di tiketnya.

## 10. Jadwal

```mermaid
flowchart LR
  F0[F0 Bukti jam asli<br/>28 Des–1 Jan] --> M5[M4–M5 Rekaman peserta<br/>2–10 Jan] --> M6[M6 dan M8 Uji akhir<br/>13 Jan] --> F2[F2 Bandingkan<br/>19 Jan] --> F4[F4 Kualitas<br/>24 Jan] --> F5[F5 Portofolio<br/>29 Jan]
  F0 --> F1[F1 Hitung<br/>14 Jan] --> F2
  F1 --> F3[F3 iPhone<br/>22 Jan] --> F4
  M3[M3 Fisioterapis<br/>1 Jan] --> M5
```

Tanggal adalah batas akhir, diambil dari [tiket.md](tiket.md).

**Yang bisa dikerjakan sekarang tanpa jam dan tanpa peserta:** kode F1, bagian rekam acuan di F2, seluruh F3 dengan data contoh, dan komponen bersama di bagian 7.

**Yang hanya bisa Anda lakukan:** memasang aplikasi di jam, mencari fisioterapis, menjadwalkan 6–8 peserta untuk dua hari berbeda, dan merekam video demo.

**Titik keputusan**

| Tanggal | Pertanyaan | Bila tidak |
|---|---|---|
| 1 Jan | Apakah sensor stabil 50 Hz saat pergelangan turun? | Coba `HKWorkoutSession`, dan geser rekaman peserta |
| 1 Jan | Apakah fisioterapis menyetujui tiga latihan dan perubahan geraknya? | Rekam gerakan benar saja, tanpa set yang sengaja diubah |
| 13 Jan | Apakah metode M6 memenuhi batas salah tegur? | R2 hanya menampilkan pita dan jumlah, tanpa status. Kegagalannya dibahas di portofolio |
| 22 Jan | Apakah R3 selesai? | Potong menurut urutan di bagian 4 |

## 11. Alat kerja Claude Code

Repo ini belum punya `CLAUDE.md` atau folder `.claude/`. Yang berikut paling berguna untuk proyek ini. **Belum ada yang dipasang.**

| Jenis | Usulan | Alasan |
|---|---|---|
| Berkas | `CLAUDE.md` di akar repo | Aturan bahasa, batas lapisan Domain, dan perintah uji tidak perlu dijelaskan ulang tiap sesi |
| Hook | Tolak perubahan pada `data/raw/` dan `ml/fixtures/` | Rekaman peserta tidak bisa diulang; contoh uji harus dibuat oleh skrip |
| Hook | Jalankan pemeriksaan teks dan berkas sebelum `git commit` | Mencegah CSV peserta masuk git dan kata "salah" masuk layar |
| Skill | `/uji` | Menjalankan uji Watch, iPhone, dan kesamaan Python bersamaan, lalu merangkum hasilnya |
| Skill | `/rekaman-masuk` | Memeriksa rekaman peserta sebelum ia pulang: nama, laju, jeda, dan percepatan saat diam (M4) |
| Subagent | `peninjau-watch` | Meninjau perubahan jam untuk hal yang tidak tertangkap uji: kerja berat di sesi latar, antrean, layar redup, dan getar |
| MCP dan plugin | Tidak perlu tambahan | Xcode, simulator, dan Figma sudah tersambung |

Hook pertama, untuk `.claude/settings.json`:

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Edit|Write",
        "hooks": [
          {
            "type": "command",
            "command": "if jq -r '.tool_input.file_path // empty' | grep -qE '/(data/raw|ml/fixtures)/'; then echo 'Rekaman dan contoh uji tidak diubah langsung. Contoh uji dibuat oleh skrip di ml/.' >&2; exit 2; fi"
          }
        ]
      }
    ]
  }
}
```

Hook ini hanya menjaga alat Edit dan Write. Perintah terminal masih bisa mengubah berkas itu, jadi cadangan rekaman peserta tetap perlu.

## 12. Risiko

| Risiko | Penanganan |
|---|---|
| Jam asli tidak kunjung tersambung ke Xcode | Kerjakan lebih dulu daripada semua hal lain; semua rekaman bergantung padanya |
| Akun Apple gratis: aplikasi berhenti berjalan setelah 7 hari | Pasang ulang sebelum tiap sesi peserta tanpa menghapus aplikasi, karena menghapus aplikasi ikut menghapus rekaman |
| Sistem menghentikan sesi latar di tengah set | Titik aman tiap repetisi dan layar "Terhenti" |
| Hasil dari orang sehat tidak berlaku untuk pasien | Dinyatakan di portofolio dan di Tentang aplikasi |
| Terlalu banyak layar untuk waktu yang ada | Tiga rilis yang masing-masing bisa didemokan, dan urutan potong di bagian 4 |
| Aplikasi dianggap alat kesehatan | Bahasa di bagian 8 berlaku untuk semua teks, video, dan README |

## 13. Di luar cakupan

- Kamera, akun, server, iCloud, dan dasbor klinik.
- AirPods dan perangkat selain Mac, iPhone, dan Apple Watch.
- App Store dan TestFlight. Untuk portofolio, aplikasi dipasang langsung dari Xcode.
- Pengingat latihan, widget, *complication*, dan HealthKit, kecuali HealthKit dibutuhkan oleh F0.
- Pita 3D dan bahasa selain Indonesia di dalam aplikasi.

## 14. Pertanyaan terbuka

- 🔵 Seri Apple Watch dan versi watchOS berapa yang Anda pakai? Proyek ini membutuhkan minimal watchOS 10.
- 🔵 Apakah akun Apple Developer Anda berbayar? Ini menentukan risiko 7 hari di bagian 12.
- 🔵 Siapa fisioterapis yang memeriksa protokol, dan kapan?
- 🔵 Berapa set acuan yang dibutuhkan? Dijawab oleh M6.
- 🔵 Apakah proyek ini dikerjakan sendiri atau berkelompok? Halaman pendaftaran meminta peran Anda.
