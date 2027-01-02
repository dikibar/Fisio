# Latihan Bahu

Aplikasi Apple Watch dan iPhone yang menghitung repetisi latihan bahu dan membandingkannya dengan set acuan milik pengguna sendiri. Tanpa server, akun, atau kamera. Rancangan: [arsitektur.md](arsitektur.md). Pekerjaan: [tiket.md](tiket.md).

## Aturan tetap

- Teks untuk pengguna berbahasa Indonesia, menyapa "kamu". Hasil hanya "Mirip acuan" atau "Berbeda dari acuan". Jangan pakai kata "salah" atau "benar", atau saran medis. Sudut (tanda °) dari sensor jam boleh tampil di samping target, tetapi sebut perkiraan di layar hasil dan jangan jadikan penilaian: sampai atau belum sampai target bukan hasil "Mirip" atau "Berbeda". Ketelitiannya belum terbukti sebelum dibandingkan dengan sudut yang diketahui di jam asli. Kode dan komentar berbahasa Inggris.
- `Domain/` tidak mengimpor CoreMotion, CoreML, WatchKit, WatchConnectivity, atau SwiftUI.
- Metode hitung ada di Python dan Swift. Ubah Python dulu, jalankan `ml/fixtures.py`, lalu samakan Swift. `ml/fixtures/` tidak diedit tangan.
- Batas metode ada di `Method` (`app/Shared/Domain/WorkoutSet.swift`). `judgesSingleReps` tetap `false` sampai tiket M8 lolos pada data sendiri.
- Rekaman peserta (`data/raw/own/`) tidak pernah diubah, dihapus, atau masuk git. Jangan menulis nama peserta di mana pun.
- Tidak ada permintaan jaringan.
- Yang memakai sensor, getar, atau pengiriman belum terbukti sebelum dicoba di jam asli. Tulis begitu.

## Perintah

```bash
tools/check.sh          # teks, jaringan, lapisan, dan berkas data; beberapa detik
tools/test.sh           # Python, Watch, dan iPhone bersamaan; sekitar satu menit
tools/test.sh ui        # ditambah alur dan aksesibilitas di simulator; beberapa menit
```

`transferFile` dan `transferUserInfo` tidak berjalan di simulator. `-sampel <nama>` membuka satu layar dengan data contoh (`SampleScreens.swift`).
