# Data

## `raw/spar_watch`

Shoulder Physiotherapy Activity Recognition, https://github.com/dmbee/SPAR-dataset, commit `6408a6ff8de7e49584404f68ac0e1a72a001562a`, lisensi GPL-3.0. Hanya folder `csv` yang diambil.

280 set, 20 orang, 7 latihan bahu, dua sisi, Apple Watch 2 dan 3, 50 Hz, 203 menit. Kolom: `ax ay az` (g, termasuk gravitasi) dan `wx wy wz` (rad/s). Setiap berkas berisi 20 repetisi menurut README-nya.

Label 20 repetisi itu target, bukan hitungan. Pada S15 (angkat depan, kiri) sinyalnya memuat sekitar 15 repetisi, dan pada S20 (tarikan trapezius, kiri) sekitar 25; lihat `ml/failures.py`.

Sitasi: Burns dkk. (2018), *Shoulder physiotherapy exercise recognition: machine learning the inertial signals from a smartwatch*, Physiological Measurement 39. Preprint: arXiv 1802.01489.

## `raw/phytmo_forearm`

PHYTMO, https://zenodo.org/records/6319979, CC BY 4.0. Dari arsip 3,7 GB, hanya sensor lengan bawah untuk latihan lengan yang diambil. Checksum tiap berkas cocok.

684 rekaman, 30 orang, 400 menit, 100 Hz. Penamaan: `A01EFE0_1_R.csv` berarti orang A01, latihan EFE, `0` benar atau `1` salah, seri 1, lengan kanan. Latihan: EFE tekuk siku, EAH lengan ke atas kepala, SQZ meremas.

Sitasi: García-de-Villa dkk. (2022), *A database of physical therapy exercises with variability of execution collected by wearable sensors*, Scientific Data 9:266.

## Tidak dipakai

Dataset EMG dan IMU Mendeley (`10.17632/kbb46m8j9k`): sensornya di otot lengan atas, paha, dan betis, dan hanya memuat orientasi. Situsnya juga menolak unduhan otomatis.

## Menjalankan

```bash
uv venv --python 3.11 .venv && uv pip install --python .venv/bin/python -r ml/requirements.txt
```

```bash
.venv/bin/python ml/data.py
```

```bash
.venv/bin/python ml/evaluate.py count
```

Pilihan lain: `exercise`, `quality`, dan `exercise-cnn 0`. Tiga yang pertama selesai dalam kurang dari 20 detik; `exercise-cnn` bisa sampai 4 menit. `ml/recognise.py` menguji model pengenal latihan (sekitar 2 menit); dengan `export` ia melatih pada semua orang dan menaruh model Core ML di aplikasi jam. Berkas model tidak masuk git karena lisensi SPAR.
