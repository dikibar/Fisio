# Nyamuk: pengenal suara nyamuk yang tahu kapan ia tidak tahu

* **Author:** dikibar
* **Date:** 2026-12-26
* **Status:** Hipotesis kerja. Belum direview Goldfish, belum disetujui.

## Overview

Aplikasi iPhone merekam dengung nyamuk lalu memperkirakan kelompoknya (Aedes, Culex, atau Anopheles). Model berjalan di perangkat. Kalau bukti kurang, aplikasi menjawab "tidak yakin" dan tidak menebak.

Inti project adalah eksperimen ML; aplikasi hanya alat demonstrasinya. Pertanyaan yang diuji:

> Model pengenal nyamuk gagal di lokasi rekaman baru. Berapa sedikit contoh dari lokasi baru yang dibutuhkan untuk memulihkannya, dan bisakah model tahu kapan harus menolak menjawab?

## Masalah

* Dengue ditularkan oleh Aedes. iNews melaporkan 98.935 kasus di Indonesia hingga November 2026 dan 263 kematian hingga September 2026. Angka antarmedia berbeda karena cakupannya berbeda; cek ke Kemenkes sebelum dikutip di portfolio.
* Pada challenge BioDCASE 2026 Task 5, baseline mendapat balanced accuracy 0,881 di kondisi yang pernah dilihat dan 0,175 di kondisi baru (data uji pengembangan, 9 spesies).
* Pemenang challenge mendapat 0,313 di kondisi baru (data evaluasi, jadi tidak sebanding langsung dengan angka di atas). Tebakan acak untuk 9 spesies adalah 0,111.

## Dataset

| Dataset | Isi | Lisensi | Peran |
|---|---|---|---|
| [BioDCASE 2026 Task 5](https://zenodo.org/records/20478577) | 271.380 klip, 60,66 jam, 9 spesies, 5 kondisi rekaman; unduhan 3,8 GB | CC BY 4.0 | Data utama |
| [Cache embedding di Hugging Face](https://huggingface.co/datasets/aptemvs/mosquitoes-biodcase2026-task5) | Embedding siap pakai, grup `deployed` 3,7 GB | CC BY 4.0 | Mempercepat eksperimen |
| [HumBugDB](https://arxiv.org/abs/2110.07607) | 20 jam audio, sebagian dari ponsel | Belum dicek | Cadangan; mungkin tumpang tindih dengan data utama |

## Yang sudah dan belum dikerjakan orang

* **Sudah:** klasifikasi lintas kondisi (13 entri di papan peringkat), model kecil publik `jgalego/mosquito-mtrcnn-dg` (0,2825), aplikasi pendeteksi Aedes dalam riset 2023.
* **Celah menurut halaman hasil challenge:** tidak ada tim yang menyebut deployment di perangkat, adaptasi dengan sedikit contoh, atau metrik kalibrasi. Ini berarti "tidak disebut", bukan bukti belum pernah ada.
* **Peringatan dari [arXiv 2610.09737](https://arxiv.org/html/2610.09737v2):** menyaring jawaban dengan ambang confidence biasa tidak cukup. Skor tingkat genus sekitar 0,50 (3 genus, acak 0,33). Angka dari ringkasan; baca ulang paper sebelum mengutip.

## Risiko

1. **Hasil akhir bisa tetap rendah.** Project harus dinilai dari kualitas penyelidikan. Hasil negatif yang dijelaskan tetap sah, tetapi demo jadi kurang mengesankan.
2. **Data timpang.** Satu kondisi memuat 97,9% klip; An. dirus hanya punya 127 klip. Contoh untuk uji adaptasi terbatas.
3. **Tidak ada data Indonesia** yang teridentifikasi. Jangan mengklaim aplikasi bekerja di lapangan Indonesia.
4. **Bahaya salah pakai.** Jawaban "bukan Aedes" yang keliru bisa membuat orang lengah. Aplikasi bukan alat kesehatan.
5. **Embedding terbaik (Perch 2.0) mungkin terlalu besar atau sulit dikonversi ke Core ML.** Belum dicek.

## Goals vs. Non-Goals

* **In-Scope Goals:** mereproduksi baseline; mengukur kegagalan di kondisi baru; kurva akurasi terhadap jumlah contoh lokasi baru; kurva akurasi terhadap cakupan jawaban; model kecil di iPhone; catatan proses belajar.
* **Out-of-Scope Non-Goals:** mengalahkan pemenang challenge; diagnosis penyakit; klaim lapangan di Indonesia; Android; server.

## Alternatives Weighed

Belum ditolak oleh author; ini alasan peringkatnya lebih rendah.

* **Pembuat label aksesibilitas untuk ikon UI.** Data: [MobileViews](https://huggingface.co/datasets/mllmTeam/MobileViews) (MIT, 600 ribu+ layar, repo 475 GB). Papernya melaporkan 68,8% gambar interaktif tidak punya label. Kelemahan: datanya Android dan perlu subset.
* **Koreksi bacaan Al-Qur'an.** Data: [Iqra_train](https://huggingface.co/datasets/IqraEval/Iqra_train) (71.391 contoh latih, 12 GB, CC BY-NC 4.0). Kelemahan: bidang ini sudah ramai (challenge Interspeech, paper ICML 2026) dan butuh ahli untuk memvalidasi.
* **Deteksi gempa dari sensor ponsel.** Kelemahan: tidak ditemukan dataset ponsel berlabel yang terbuka; MyShake sudah mapan.
* **Diagnosis suara mesin motor.** Kelemahan: tidak ditemukan dataset motor yang direkam dengan ponsel.

## Key Decisions & Staging for Next Steps

* Terbuka: apakah arah nyamuk diterima.
* Terbuka: tingkat genus atau spesies.
* Tenggat: pendaftaran 1 Februari 2027; Portfolio Clinic 14 dan 19 Januari 2027.
