---
name: uji
description: Menjalankan semua tes (Python, Apple Watch, iPhone) bersamaan dan merangkum hasilnya. Pakai setelah mengubah kode, sebelum commit, atau saat pengguna meminta "uji" atau "tes".
---

1. Jalankan `tools/test.sh`. Tambahkan `ui` bila layar, navigasi, atau label berubah.
2. Bila ada yang gagal, buka lognya di `app/build/`, cari penyebabnya, dan perbaiki kode, bukan tesnya. Ubah tes hanya bila perilaku yang diharapkan memang berubah.
3. Laporkan jumlah tes yang lolos dan gagal per bagian, lalu sebutkan apa yang tidak tercakup: sensor asli, getar, layar redup, baterai, dan pengiriman antarperangkat.
