# Tiket: AI/ML dan Swift

Tanggal: 26 Desember 2026. Batas pendaftaran: 1 Februari 2027.
Rancangan sistem: [arsitektur.md](arsitektur.md).
Sumber: [PRD](PRD.md), [brief konsep](concepts_brief.md), [protokol rekaman](protokol_rekaman.md).
Tiket ini menggantikan nomor D01–D10; padanannya ada di kolom "Asal".

## Risiko jadwal

1. **Swift menahan AI/ML.** Data sendiri baru bisa direkam setelah S1, S2, dan S3 selesai. Terlambat satu hari di sana berarti rekaman mundur satu hari.
2. **Rekaman perlu dua hari berbeda per orang.** Ini tidak bisa dipercepat dengan bekerja lebih lama.
3. **M1 dan M2 bisa dikerjakan sekarang**, tanpa jam dan tanpa peserta.

Jalur terpanjang: `S1 → S2 → S3 → M4 → M5 → M6 → S5 → S7 → S8`

## Ringkasan

| Tiket | Isi | Bergantung pada | Target | Asal |
|---|---|---|---|---|
| **M1** ✅ | Penghitung repetisi langsung (Python) | – | 30 Des | D03 |
| **M2** ✅ | Batas pribadi dari set acuan | – | 31 Des | D07 |
| **M3** | Fisioterapis, wawancara, dan revisi protokol | – | 1 Jan | D05 |
| **M4** | Pembaca data sendiri dan pilot satu orang | S3 | 3 Jan | D06 |
| **M5** | Rekam 6–8 peserta, dua hari | M3, M4 | 10 Jan | D06 |
| **M6** | Uji akhir dan pilihan metode | M1, M2, M5 | 13 Jan | D07, D09 |
| **M7** | Analisis kegagalan dan halaman portofolio | M6 | 29 Jan | D10 |
| **S1** | Bukti sensor 50 Hz di jam asli | – | 28 Des | D01 |
| **S2** | Perekam di Watch | S1 | 30 Des | D04 |
| **S3** | Kirim rekaman ke iPhone lalu ke Mac | S2 | 1 Jan | D04 |
| **S4** | Penghitung repetisi langsung di Watch | M1, S2 | 14 Jan | D02, D03 |
| **S5** | Rekam acuan dan bandingkan | M6, S4 | 19 Jan | D03, D08 |
| **S6** | Riwayat di iPhone | S3, S4 | 22 Jan | – |
| **S7** | Kondisi gagal, baterai, dan kecepatan | S5 | 24 Jan | D02, D08 |
| **S8** | Video demo dan README | S7, M6 | 29 Jan | D10 |
| **S9** | Panduan gerak beranimasi | M3 untuk pemeriksaan fisioterapis | – | – |
| **S10** | Sudut lengan dan target | S4, S9 | – | – |

Target adalah batas akhir, disusun dari jadwal PRD untuk satu orang. Clinic 14 Jan memakai hasil M6 dan S4. Clinic 19 Jan memakai S5.

---

## Bagian 1: AI/ML

### M1 · Penghitung repetisi langsung ✅
Selesai 26 Desember 2026. Kode: [ml/counter.py](ml/counter.py). Jalankan `python ml/counter.py` dan `python ml/fixtures.py`.

- [x] Memproses sampel satu per satu, tanpa melihat data berikutnya.
- [x] Diuji pada 280 set SPAR dengan orang yang terpisah. Selisih maksimal 1: **95,0%** (114/120) untuk tiga latihan versi 1.
- [ ] Syarat 90% untuk ketujuh latihan **tidak tercapai**: 88,9% (249/280). Penyebab utamanya *bent row* (68%) dan *pendulum* (82%), yang tidak ada di versi 1.
- [x] Hitungan muncul saat lengan sudah setengah kembali, jadi sebelum repetisi selesai.
- [x] Hasil per latihan: angkat depan 98%, rotasi luar 98%, tarikan trapezius 90%.
- [x] Tujuh contoh sinyal buatan untuk S4: [ml/fixtures/reps.json](ml/fixtures/reps.json).

**Keterbatasan**
- Label SPAR adalah target 20 repetisi, bukan hitungan manual. Dari 6 set versi 1 yang meleset, 5 dihitung hampir sama (selisih maksimal 1) oleh metode lama.
- Cara menghitung diperbaiki setelah melihat kegagalan pada data yang sama. Bukti yang bersih baru ada setelah M6.
- Gerakan besar saat bersiap bisa menambah satu hitungan. S4 perlu memulai hitungan setelah pengguna siap.
- Ayunan di bawah 0,2 rad (sekitar 11°) tidak dihitung.

### M2 · Batas pribadi dari set acuan ✅
Selesai 26 Desember 2026. Kode: [ml/reference.py](ml/reference.py). Jalankan `python ml/reference.py`.

Nilai sebuah set = jaraknya dari acuan dibagi variasi di dalam acuan itu. Nilai 1 berarti "sama bedanya dengan acuan terhadap dirinya sendiri".

- [x] Batas dihitung dari variasi di dalam set acuan orang itu sendiri, tanpa contoh gerakan salah.
- [x] Diuji pada PHYTMO; ambang diambil dari orang lain dan latihan lain.
- [x] Hasil tiap latihan (gerakan salah tertangkap / gerakan benar salah ditegur):

| Latihan | Satu batas untuk semua | Batas pribadi |
|---|---|---|
| Tekuk siku (EFE) | 67% / 1% | 85% / 3% |
| Lengan ke atas kepala (EAH) | 58% / 0% | 87% / 5% |
| Meremas (SQZ) | 100% / 76% | 72% / 9% |

- [x] Kode menerima 1, 2, atau 3 set acuan. Untuk 2 dan 3 set baru diuji dengan angka buatan, karena PHYTMO hanya punya 2 set benar per orang dan lengan.

**Keterbatasan**
- SQZ hanya 72%, di bawah target 80% gerakan salah tertangkap.
- Salah tegur tidak merata: terjadi pada 10 dari 30 orang bila batasnya 1,73.
- Acuan dan set uji berasal dari kumpulan rekaman yang sama. Perubahan antarhari belum terukur; M6 yang mengujinya.
- Acuan perlu minimal 10 detik gerakan.

### M3 · Fisioterapis, wawancara, dan revisi protokol
Tiket ini perlu dikerjakan oleh Anda, bukan kode.

- [ ] Fisioterapis memeriksa tiga latihan, contoh perubahan gerak, dan tambahan beban.
- [ ] Fisioterapis memeriksa animasi panduan: gerak ketiga latihan dan sudutnya. Sumber dan yang masih pilihan kami ada di [design/guide](design/guide/README.md).
- [ ] Sesi 1 memuat 3 set acuan per latihan, bila disetujui.
- [ ] Bicara dengan 3 orang yang pernah menjalani fisioterapi; catatan tanpa nama.
- [ ] 6–8 peserta punya jadwal dua hari.

**Bila tidak ada fisioterapis:** jangan rekam peserta dengan gerakan yang sengaja diubah. Batasi pada hitung repetisi dan gerakan benar, lalu tulis keterbatasannya.

### M4 · Pembaca data sendiri dan pilot satu orang
Kode selesai 27 Desember 2026: [ml/own.py](ml/own.py). Jalankan `python ml/own.py`. Baru dicoba dengan berkas buatan.

- [x] Membaca berkas sesuai [format rekaman](#format-rekaman) dan menolak berkas yang tidak sesuai, dengan alasan yang jelas.
- [x] Memeriksa laju, jeda di atas 0,2 detik, dan percepatan sekitar 1 g saat diam.
- [x] Membuang 3 detik pertama seperti aplikasi, dan menyebut set yang belum ada.
- [ ] Satu orang direkam pada dua hari berbeda, tiga latihan.
- [ ] M1 dan M2 berjalan pada data itu dari awal sampai akhir.

### M5 · Rekam 6–8 peserta
- [ ] Persetujuan ditandatangani sebelum merekam.
- [ ] Pemeriksaan M4 dijalankan sebelum peserta pulang.
- [ ] Data mentah tetap di `data/raw/own/` dan tidak masuk git.
- [ ] Dua orang pertama ditetapkan untuk menyetel; sisanya tidak dibuka sampai M6.

### M6 · Uji akhir dan pilihan metode
Skrip siap 27 Desember 2026: [ml/final.py](ml/final.py). `tune` memilih batas dari P01 dan P02; `test` menolak berjalan sampai `ml/limits.json` di-commit. Seluruh alurnya sudah berjalan pada orang buatan, belum pada rekaman asli.

- [ ] Metode dan batas dikunci dalam satu commit sebelum data uji dibuka.
- [ ] Membandingkan jarak dari acuan, random forest, dan jaringan kecil pada pembagian yang sama.
- [ ] Kurva salah tegur untuk 1, 2, dan 3 set acuan; acuan dari hari pertama, uji dari hari kedua.
- [ ] Hasil ditampilkan per orang karena pesertanya sedikit.
- [ ] Metode paling sederhana dipilih bila hasilnya setara.
- [ ] Menghasilkan parameter untuk S5. Core ML untuk **menilai gerakan** hanya diekspor bila model menang.
- [x] Core ML untuk **mengenali latihan** dipasang 28 Desember 2026: [ml/recognise.py](ml/recognise.py). Menang dari cara acuan pada set SPAR yang sama (94% dan 71%).
- [ ] Model pengenal latihan dilatih ulang dengan rekaman sendiri, dan kecepatannya diukur di jam asli.

**Bila M6 memilih 2 atau 3 set acuan:** Swift baru menghitung dengan satu set acuan. `Comparator`, `TrainingBook`, dan layar rekam perlu ditambah, lalu contoh ujinya dibuat ulang.

### M8 · Penilaian tiap repetisi
Syaratnya ada di [PRD pengembangan](PRD_pengembangan.md). Pemeriksaan awal pada data publik: [ml/shortreps.py](ml/shortreps.py).

- [x] Diperiksa pada set benar: batas 0,8 menandai 22% set PHYTMO dan 6% set SPAR. Batas syaratnya 10%, jadi **belum terbukti**.
- [ ] Diuji pada set `short` milik peserta sendiri, bersama M6.

Sampai lolos, `Method.judgesSingleReps` tetap `false`.

### M7 · Analisis kegagalan dan halaman portofolio
- [x] Minimal dua kegagalan nyata dengan grafik sinyal, dugaan penyebab, dan perbaikannya. Ada tiga dari data publik: [docs/failures](docs/failures). Kegagalan dari rekaman sendiri menyusul.
- [ ] Menjelaskan pertanyaan, data, hasil, keterbatasan, dan peran Anda.
- [x] Setiap angka di [README](README.md) bisa dibuat ulang dengan perintah di repo.

---

## Bagian 2: Swift

### S1 · Bukti sensor 50 Hz di jam asli
Kodenya selesai dan lolos uji. Sisanya perlu Apple Watch Anda.

Aplikasi sekarang terbuka dalam mode latihan. Untuk membuka **perekam riset**, tambahkan `RISET` di Xcode: target `LatihanBahu Watch App` dan `LatihanBahu` → Build Settings → *Active Compilation Conditions* → Debug. Hapus lagi untuk kembali ke mode latihan.

- [x] Aplikasi terpasang dan terbuka di jam asli pada 1 Januari 2027: Apple Watch Series 10, watchOS 27.3.1.
- [x] Set pertama di jam asli, 1 Januari 2027: rencana sampai di jam, satu acuan dan satu set angkat depan tersimpan, dan iPhone mengirim tanda terima. Python menghitung 12 repetisi pada sinyal acuan itu, sama dengan jam.
- [ ] Dengan perekam S2: 60 detik dengan layar menyala dan 60 detik dengan pergelangan diturunkan.
- [ ] Laju median 45–55 Hz dan jeda terpanjang di bawah 0,2 detik pada keduanya.

**Bila gagal saat layar mati:** coba sesi latihan HealthKit sebelum melanjutkan S2.

### S2 · Perekam di Watch
Kode selesai 26 Desember 2026: [CSVWriter.swift](app/LatihanBahu%20Watch%20App/Data/CSVWriter.swift). Tiket ditutup setelah berhasil merekam di jam asli.

- [x] Memilih kode peserta, hari, latihan, dan jenis set. Pilihan terlihat di atas tombol Mulai.
- [x] Menyimpan berkas sesuai [format rekaman](#format-rekaman).
- [x] Sampel diproses di antrean serial, bukan antrean utama.
- [x] Data ditulis tiap 50 sampel, jadi paling banyak sekitar 1 detik hilang bila aplikasi mati mendadak.
- [x] Rekaman lama tidak pernah ditimpa; harus dihapus dulu, dengan konfirmasi.
- [x] Unit test untuk penulisan berkas dan nama berkas.
- [ ] Satu set terekam di jam asli dan isinya diperiksa. Simulator tidak punya sensor gerak.

### S3 · Kirim rekaman ke iPhone lalu ke Mac
Kode selesai 26 Desember 2026: [PhoneLink.swift](app/LatihanBahu%20Watch%20App/Data/PhoneLink.swift) dan [WatchLink.swift](app/LatihanBahu/Data/WatchLink.swift). **Pengirimannya belum terbukti:** menurut Apple, `transferFile` tidak didukung simulator.

- [x] Rekaman dikirim otomatis setelah set selesai, dan dicoba lagi saat aplikasi dibuka.
- [x] Watch menandai "Sudah di iPhone" hanya setelah menerima tanda terima dengan ukuran yang sama.
- [x] Watch tidak menghapus berkas sendiri, dan memperingatkan bila berkas yang akan dihapus belum terkirim.
- [x] iPhone menampilkan daftar dan jumlah sampel, bisa membagikan semua, dan bisa menghapus.
- [ ] Di perangkat asli: rekam satu set saat iPhone jauh, dekatkan, lalu pastikan berkasnya sampai.
- [ ] Di perangkat asli: jumlah sampel di Watch, iPhone, dan Mac sama.

### S4 · Penghitung repetisi langsung di Watch
Kode selesai 27 Desember 2026: [RepCounter.swift](app/LatihanBahu%20Watch%20App/Domain/RepCounter.swift). Baru dicoba di simulator dengan ayunan buatan.

- [x] Hasil Swift sama dengan Python pada semua contoh di `ml/fixtures/reps.json`, termasuk sampel tempat hitungan bertambah.
- [x] Hitungan dimulai setelah aba-aba siap, supaya gerakan persiapan tidak ikut terhitung.
- [x] Hitungan tampil saat berlatih, dan jam bergetar sekali saat target tercapai.
- [x] Pengguna bisa mengoreksi hitungan setelah set.
- [ ] Dicoba di jam asli untuk tiga latihan, 10 repetisi per latihan, dan selisihnya dicatat.

### S5 · Rekam acuan dan bandingkan
Kode selesai 27 Desember 2026: [Comparator.swift](app/LatihanBahu%20Watch%20App/Domain/Comparator.swift). Batas 1,73 masih **sementara**, dari data publik M2, dan diganti setelah M6. Hasil tiap repetisi disembunyikan sampai M8 (`Method.judgesSingleReps`).

- [x] Acuan minimal 8 repetisi per latihan dan sisi; tanggalnya terlihat dan bisa diganti.
- [ ] Jumlah set acuan mengikuti hasil M6.
- [ ] Hasil muncul paling lambat 3 detik setelah set, dengan teks dan ikon. Terpenuhi di simulator, belum diukur di jam asli.
- [x] Pesannya "mirip acuan" atau "berbeda dari acuan", bukan "benar" atau "salah".
- [x] Tanpa acuan, aplikasi hanya menghitung.
- [x] Hasil Swift sama dengan Python pada contoh yang sama.

### S6 · Riwayat di iPhone
Kode selesai 27 Desember 2026. Di pasangan simulator, rencana, acuan, dan penghapusan terbukti sampai ke perangkat lain. **Pengiriman set belum terbukti:** `transferUserInfo` tidak didukung simulator.

- [x] Tanggal, latihan, jumlah, dan hasil perbandingan.
- [ ] Set tersinkron setelah iPhone kembali dekat.
- [x] Pengguna bisa menghapus semua data, dan iPhone menunggu jawaban jam sebelum menyatakan selesai.
- [x] Hari ini menunjukkan latihan yang sedang dikerjakan, sisa set, dan kedekatan dengan acuan (1 Januari 2027).
- [x] Riwayat menunjukkan tiap latihan sebagai pita di sepanjang garis acuan, lalu 7 hari terakhir di samping 7 hari sebelumnya: hasil, hari latihan, repetisi, dan lama set.
- [ ] Jarak ke acuan dari jam asli muncul di pita. Set yang direkam sebelum versi ini tidak punya jarak.
- [ ] Jarak ke acuan diuji sebagai ukuran perkembangan pada data sendiri (M6). Sampai itu lolos, aplikasi tidak menyebut "membaik" atau "memburuk".

### S7 · Kondisi gagal, baterai, dan kecepatan
- [x] Izin ditolak, sensor tidak tersedia, dan sesi terputus diuji satu per satu dengan sensor tiruan. Di jam asli belum.
- [x] Penyimpanan penuh, ketukan dua kali, rencana yang dikosongkan, dan pergantian hari di tengah latihan tidak menghilangkan set.
- [ ] Baterai terpakai maksimal 5% untuk 15 menit di jam asli.
- [ ] Waktu hitung perbandingan diukur di jam asli, maksimal 50 ms. Di Mac: 0,3 ms untuk set 40 detik, 4,8 ms untuk set 300 detik.
- [ ] VoiceOver dan ukuran teks terbesar bisa dipakai. Pemeriksa aksesibilitas Apple lolos pada semua layar contoh iPhone dan Watch: label, area sentuh, dan sifat elemen. Ukuran teks terbesar sudah dilihat di simulator iPhone; VoiceOver belum dicoba langsung.

### S9 · Panduan gerak
Kode selesai 1 Januari 2027: animasi dari model anatomi, sudut, otot yang dilatih, dan tiga langkah. Di iPhone lewat "Cara gerak", di jam lewat "Cara" sebelum mulai.

- [x] Bisa dijeda dan digeser dengan tangan; lengan kiri dicerminkan; tidak bergerak sendiri bila Kurangi Gerakan menyala.
- [x] Sudut di panduan adalah gambaran umum. Sudut yang diukur ada di S10.
- [ ] Mahkota digital dan kelancaran animasi dicoba di jam asli.
- [ ] Gerak dan sudutnya disetujui fisioterapis (M3).

### S10 · Sudut lengan dan target
Kode selesai 2 Januari 2027. Lengan contoh bergerak sendiri selama latihan, tanpa tombol. Bidang berwarna dan angkanya adalah sudut lengan pengguna.

- [x] Python dan Swift memberi sudut yang sama pada sinyal buatan (`ml/fixtures/angles.json`), paling jauh 5° dari sudut sebenarnya di sinyal itu.
- [x] Target dari acuan sendiri, atau dari panduan gerak bila belum ada. Set lama tanpa sudut tetap terbuka.
- [ ] Sudut dibandingkan dengan sudut yang diketahui (misalnya lengan ditahan di 45° dan 90° di samping tanda di dinding) di jam asli, untuk ketiga latihan dan kedua sisi mahkota.
- [ ] Getar saat sampai target dan kelancaran animasi dicoba di jam asli, juga pengaruhnya pada baterai.
- [ ] Target bawaan 90°, 45°, dan 25° disetujui fisioterapis (M3).

### S8 · Video demo dan README
- [ ] Video 15–30 detik dari jam asli; data simulasi, bila ada, diberi tulisan "Simulasi".
- [x] [README](README.md) berisi tujuan, cara menjalankan, hasil, keterbatasan, dan sumber data.
- [ ] Lisensi repo dipilih setelah memeriksa syarat GPL-3.0 dari SPAR. Data SPAR dan model yang dilatih darinya tidak ada di repo. Modelnya ada di aplikasi yang dibangun di Mac ini, dan tidak boleh ikut disebarkan sebelum lisensinya jelas. Di repo hanya ada pengaturan penghitung yang dipilih dari data itu dan dua grafik sinyal. Pilihannya ada pada Anda.

---

## Titik temu kedua bagian

### Format rekaman
Ditentukan di S2 dan dibaca di M4. Mengubahnya setelah M5 dimulai berarti merekam ulang.

- Nama: `P01_d1_external_rotation_good.csv`. Set berulang diberi angka, misalnya `ref1`, `ref2`, `ref3`.
- Kolom: `t,ax,ay,az,wx,wy,wz`.
- `t` dalam detik dari sampel pertama, memakai waktu dari sensor.
- `ax ay az` adalah percepatan total termasuk gravitasi, dalam g.
- `wx wy wz` adalah kecepatan putar, dalam rad/s.
- Arah sumbu dan tanda gravitasi dicocokkan dengan SPAR saat M4.

### Python dan Swift harus memberi hasil sama
Python menulis contoh sinyal dan hasil yang diharapkan. Unit test Swift membaca contoh itu. Contohnya dibuat sendiri; data SPAR dan peserta tidak dimasukkan ke repo.

## Cakupan minimum bila terlambat

Tetap dikerjakan: S1, S2, S3, S4, M1, M2, M3, M4, M5, M6, M7, S8.
Dipotong berurutan: S6, lalu jaringan kecil di M6. Bila S5 juga tidak sempat, tampilkan perbandingan acuan dari Python dan sebutkan bahwa fitur itu belum ada di jam.

### S-TF · TestFlight
Ikon, keterangan enkripsi, dan arsip rilis tanpa tanda tangan sudah siap sejak 1 Januari 2027.

- [ ] Keanggotaan Apple Developer Program (berbayar). Tim sekarang adalah Personal Team gratis, yang tidak bisa memakai TestFlight.
- [ ] Aplikasi dibuat di App Store Connect dengan bundle ID `com.dikibar.LatihanBahu`.
- [ ] Sudah dicoba di Apple Watch asli (S1).
- [ ] Arsip diunggah **tanpa** model dari SPAR: tambahkan `EXCLUDED_SOURCE_FILE_NAMES=ShoulderExercise.mlpackage` pada `xcodebuild archive`. Model ikut setelah dilatih ulang dengan rekaman sendiri.
