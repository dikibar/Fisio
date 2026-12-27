---
name: rekaman-masuk
description: Memeriksa rekaman peserta di data/raw/own sebelum peserta pulang. Pakai saat ada rekaman baru dari Apple Watch atau saat pengguna menyebut rekaman, peserta, atau pilot.
---

1. Jalankan `.venv/bin/python ml/own.py`. Jangan mengubah, mengganti nama, memindah, atau menghapus berkas rekaman.
2. Sebutkan dulu yang harus direkam ulang: baris `REFUSED` dengan alasannya, lalu `MISSING`.
3. Bandingkan kolom `counted` dengan `reps_counted` di `data/raw/own/sets.csv`. Selisih lebih dari 1 perlu dilihat.
4. Pada rekaman pertama, periksa juga tabel arah sumbu terhadap SPAR. Tanda yang berlawanan berarti arah sumbu berbeda.
5. Jangan menjalankan `ml/final.py test` sampai `ml/limits.json` di-commit. Peserta selain P01 dan P02 tidak dipakai untuk memilih batas.
