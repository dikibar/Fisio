# Protokol Rekaman Apple Watch

Target: 6–8 orang dewasa tanpa keluhan bahu, dua sesi pada hari berbeda, sekitar 30 menit per sesi.

## Alat

- Apple Watch dan iPhone Anda.
- Perekam riset di aplikasi ini (tiket S1: tambahkan `RISET` di Xcode). Hasilnya langsung sesuai format yang dibaca `ml/own.py`.
- *Resistance band* ringan dengan titik ikat yang kuat.

**Uji coba dulu pada diri sendiri.** Rekam satu set, pindahkan ke `data/raw/own/`, lalu jalankan `python ml/own.py`. Laju, jeda, dan percepatan saat diam diperiksa di sana.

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

## Sebelum setiap set

Tekan Mulai di jam, turunkan lengan, dan **diam 3 detik**, baru bergerak. Tiga detik pertama dibuang oleh aplikasi dan oleh `ml/own.py`. Sebelum peserta pulang, jalankan `python ml/own.py`; perintah ini menyebut berkas yang ditolak dan set yang belum ada.

## Set per latihan

Setiap set 10 repetisi, istirahat 1 menit. Lakukan pada satu lengan yang sama.

| Set | Sesi 1 | Sesi 2 | Isi |
|---|---|---|---|
| `ref1` `ref2` `ref3` | ✓ | – | Gerakan benar, sebagai acuan. Tiga set bila fisioterapis setuju |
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
