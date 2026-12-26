# Protokol Rekaman Apple Watch

Target: 6–8 orang dewasa tanpa keluhan bahu, dua sesi pada hari berbeda, sekitar 30 menit per sesi.

## Alat

- Apple Watch dan iPhone Anda.
- Aplikasi Sensor Logger di iPhone dan Watch, sensor *Wrist Motion* aktif, 50 Hz. Halaman App Store-nya menyebut perlu watchOS 9.4 atau lebih baru.
- *Resistance band* ringan dengan titik ikat yang kuat.

**Uji coba dulu pada diri sendiri.** Rekam 1 menit, ekspor CSV, lalu pastikan ada waktu, gravitasi, percepatan, dan rotasi. Laju Watch di aplikasi ini dan format ekspornya belum saya uji. SPAR berisi percepatan yang masih mengandung gravitasi, jadi percepatan dan gravitasi dari ekspor perlu dijumlahkan dalam satuan g.

## Sebelum merekam

1. Minta fisioterapis memeriksa instruksi di bawah. **Jangan mulai sebelum ini dilakukan.**
2. Peserta menandatangani [formulir persetujuan](persetujuan_peserta.md).
3. Jangan rekam peserta yang sedang nyeri bahu, baru cedera atau operasi, atau dilarang berolahraga.
4. Pasang Watch di sisi lengan yang bergerak. Catat pergelangan, arah *crown*, dan kekencangan tali.

## Latihan

| Kode | Latihan | Gerakan benar |
|---|---|---|
| `forward_elevation` | Angkat lengan ke depan | Siku lurus, naik sampai setinggi bahu atau senyamannya, turun perlahan |
| `external_rotation` | Rotasi luar dengan band | Siku menempel di badan dan ditekuk 90°, tangan bergerak ke luar |
| `trapezius_row` | Tarikan trapezius bawah dengan band | Ikuti contoh fisioterapis |

## Set per latihan

Setiap set 10 repetisi, istirahat 1 menit. Lakukan pada satu lengan yang sama.

| Set | Sesi 1 | Sesi 2 | Isi |
|---|---|---|---|
| `ref` | ✓ | ✓ | Gerakan benar, sebagai acuan |
| `good` | ✓ | ✓ | Gerakan benar, untuk uji |
| `short` | ✓ | ✓ | Jarak gerak sekitar setengah |
| `fast` | ✓ | ✓ | Kira-kira dua kali lebih cepat, tetap terkendali |
| `form` | ✓ | – | Siku menekuk atau menjauh dari badan, tanpa beban tambahan |

Acak urutan `good`, `short`, `fast`, dan `form` untuk setiap peserta supaya rasa lelah tidak selalu jatuh pada gerakan yang salah. Hentikan bila terasa nyeri.

Pengamat menghitung repetisi secara manual dan mencatat angkanya. Jangan merekam video.

## Penamaan

`P01_d1_external_rotation_good.csv`, disimpan di `data/raw/own/`.

Catat setiap set di `data/raw/own/sets.csv`: `person,day,exercise,set,order,reps_counted,wrist,crown,watch_model,watchos,notes`. Jangan menulis nama peserta. Simpan daftar nama dan kode di tempat terpisah.

## Pemeriksaan setelah tiap sesi

- Semua set ada, dan jumlah repetisi sudah dicatat.
- Laju data mendekati 50 Hz tanpa jeda lebih dari 0,2 detik.
- Saat diam, panjang percepatan termasuk gravitasi sekitar 1 g.
