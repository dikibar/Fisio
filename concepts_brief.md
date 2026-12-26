# Latihan Bahu: seberapa banyak contoh yang dibutuhkan jam untuk mengenali gerakan Anda?

* **Author:** dikibar
* **Date:** 2026-12-26
* **Status:** Hipotesis kerja. Belum ditinjau Goldfish. Menggantikan brief nyamuk, yang masih ada di riwayat git.

## Overview

Aplikasi Apple Watch untuk orang yang mendapat latihan bahu di rumah dari fisioterapis. Pengguna merekam set acuan saat didampingi fisioterapis. Di rumah, jam menghitung repetisi dan memberi tahu bila gerakan **berbeda dari acuan**. Tidak ada kamera, dan data tetap di perangkat.

Arah ini meneruskan riset CBL "tanpa kamera", dengan dua penyempitan:

| Riset awal | Sekarang | Alasan |
|---|---|---|
| Postur kerja dan fisioterapi | Latihan bahu saja | Jam di pergelangan tidak mengukur punggung atau leher |
| AirPods, iPhone, atau Watch | Apple Watch dan iPhone | Perangkat yang tersedia |

## Pertanyaan ML

> Untuk latihan yang belum pernah dilihat model, berapa set acuan yang dibutuhkan agar pemeriksa gerakan jarang salah menegur?

## Analysis

### Uji baru: latihan yang belum pernah dilatihkan

Data PHYTMO, 30 orang, sensor lengan bawah. Orang uji tidak pernah dipakai untuk melatih. Setiap orang hanya memberi satu set acuan. Jalankan dengan `python ml/transfer.py`.

Setiap sel berisi: gerakan salah yang tertangkap / gerakan benar yang salah ditegur.

| Latihan uji | Jarak dari acuan, tanpa pelatihan | Random forest, latihan sama | Random forest, latihan baru |
|---|---|---|---|
| Tekuk siku (EFE) | 62% / 0% | 96% / 7% | 94% / 0% |
| Lengan ke atas kepala (EAH) | 55% / 0% | 100% / 2% | 91% / 7% |
| Meremas (SQZ) | 100% / **76%** | 97% / 5% | 98% / **76%** |

* **Pemisahannya sudah baik tanpa ML.** AUC jarak sederhana 0,99, 0,99, dan 0,95.
* **Yang gagal adalah batasnya.** Batas dari dua latihan lain terlalu longgar untuk EFE dan EAH, dan terlalu ketat untuk SQZ.
* **Model terlatih tidak menyelesaikan SQZ.** Pada latihan baru, AUC random forest turun ke 0,71 dan regresi logistik ke 0,18, lebih buruk daripada menebak.
* **Akibatnya:** hipotesis utama bergeser dari "model apa yang terbaik" ke "bagaimana menetapkan batas per orang dan per latihan". Uji M2: batas dari variasi di dalam satu set acuan menurunkan salah tegur SQZ dari 76% ke 9%, dengan 72% gerakan salah tertangkap. Pengaruh jumlah set acuan dan perubahan antarhari **belum diuji**.

### Keberatan terkuat

1. **Gerakan salahnya dibuat-buat.** Relawan diminta bergerak salah, sehingga kesalahannya mungkin lebih jelas daripada kesalahan pasien. Angka di atas kemungkinan terlalu optimistis.
2. **Hanya tiga latihan, dan bukan latihan bahu pada PRD.** Satu kegagalan dari tiga belum cukup untuk menyimpulkan polanya.
3. **Mungkin tidak butuh ML.** Kalau jarak dan batas pribadi sudah cukup, proyek ini harus mengatakannya. Untuk portofolio AIML, nilainya ada pada pembuktian itu dan pada data sendiri.
4. **Acuan bisa buruk.** Aplikasi hanya tahu "berbeda", bukan "salah". Acuan tanpa fisioterapis akan mengunci kebiasaan yang keliru.
5. **Teguran belum tentu menaikkan kepatuhan.** Riset awal mencatat waktu dan rasa bosan sebagai alasan utama. Aplikasi ini belum menjawab keduanya.
6. **Jam mungkin tidak menangkap kompensasi bahu atau badan** jika pergelangan bergerak hampir sama.

### Pertentangan utama

Acuan yang lebih banyak membuat batas lebih tepat, tetapi menambah beban pengguna. Kondisi yang diinginkan: acuan diperoleh dari sesi yang memang sudah berlangsung bersama fisioterapis, tanpa langkah tambahan.

## Goals vs. Non-Goals

* **In-Scope Goals:** hitung repetisi; rekam acuan; tandai "berbeda dari acuan"; data sendiri dari 6–8 orang selama dua hari; kurva salah tegur terhadap jumlah set acuan; perbandingan aturan sederhana, ML klasik, dan jaringan kecil.
* **Out-of-Scope Non-Goals:** diagnosis; menilai gerakan sebagai aman atau benar; postur duduk; AirPods; kamera; server; klaim menaikkan kepatuhan.

## Ukuran berhasil

* Salah tegur paling banyak 10% per latihan, dengan orang uji yang terpisah.
* Setidaknya 80% perubahan gerakan yang disengaja tertangkap.
* Selisih hitungan paling banyak 1 pada 90% set.
* Metode paling sederhana dipilih bila hasilnya setara.

Angka ini usulan awal, belum disetujui fisioterapis.

## Alternatives Weighed

* **Postur dengan AirPods:** ditolak oleh author karena perangkatnya tidak tersedia.
* **Satu model terlatih untuk semua latihan:** tidak didukung hasil uji SQZ di atas.
* **Pengenal suara nyamuk:** diganti oleh author dengan riset ini.

## Key Decisions & Staging for Next Steps

Urutan kerja ada di [tiket.md](tiket.md).

1. **S1 (dulu D01):** buktikan sensor 50 Hz di jam asli, termasuk saat layar mati. Belum dilakukan.
2. **Protokol rekaman perlu diubah sebelum merekam.** [Protokol](protokol_rekaman.md) saat ini hanya punya 2 set benar per hari (`ref` dan `good`). Untuk menguji 1 sampai 3 set acuan, sesi 1 butuh 3 set `ref`, lalu diuji dengan set sesi 2. Tambahannya 2 set per latihan; fisioterapis perlu menyetujui bebannya.
3. **Terbuka:** fisioterapis yang memeriksa tiga latihan dan contoh perubahan geraknya.
4. **Tenggat:** Portfolio Clinic 14 dan 19 Januari 2027; pendaftaran 1 Februari 2027.
