# Rancangan sistem

Berlaku sejak 27 Desember 2026. Tanda *rencana* berarti belum dibuat.

## Gambaran besar

```mermaid
flowchart LR
  subgraph Watch[Apple Watch]
    S[Sensor 50 Hz] --> R[RecordingSession] --> C[Berkas CSV]
    R --> H[Hitung repetisi dan bandingkan acuan] --> B[TrainingBook: set dan acuan]
  end
  subgraph Phone[iPhone]
    P[Rekaman riset]
    T[TrainingDiary: rencana dan riwayat]
  end
  subgraph Mac[Mac]
    M[Python: uji metode]
  end
  C -->|berkas| P
  P -->|tanda terima: nama dan ukuran| C
  P -->|Bagikan, AirDrop| M
  M -.->|aturan dan contoh uji| H
  B <-->|rencana, set, ringkasan acuan| T
```

Tidak ada server, akun, atau kamera. Data hanya berpindah antara perangkat milik peneliti.

## Lapisan aplikasi Watch

```mermaid
flowchart TD
  App[LatihanBahuApp: menyambungkan semua bagian] --> Pr & D
  Pr[Presentation: layar dan teks] --> Do
  Pr --> D[Data: sensor, berkas, pengiriman]
  D --> Do[Domain: aturan rekaman, mutu sinyal, nama berkas]
```

| Lapisan | Isi | Aturan |
|---|---|---|
| **Domain** | `RecordingSession`, `RepCounter`, `ArmAngle`, `Comparator`, `Recogniser`, `LiveSet`, `TrainingBook`, `MotionStats`, `RecordingName`, `Ports` | Tidak mengimpor CoreMotion, WatchKit, WatchConnectivity, atau SwiftUI |
| **Data** | `DeviceMotionSource`, `PhysicalTherapyBackground`, `CSVWriter`, `RecordingStore`, `PhoneLink`, `TrainingLink`, `WristHaptics`, `CoreMLExerciseModel` | Satu berkas untuk satu teknologi |
| **Presentation** | `Workout/` untuk latihan, `Research/` untuk perekam | Semua teks untuk pengguna ada di sini |
| **App** | `LatihanBahuApp` | Satu-satunya tempat bagian-bagian disambungkan |

Domain meminta hal dari luar lewat protokol: `MotionSource`, `RecordingWriter`, `BackgroundKeeper`, `Haptics`, `ExerciseModel`, `PhoneSender`, dan `Storage`. Protokol dibuat karena uji memerlukan sensor tiruan; tidak ada protokol untuk bagian yang tidak perlu diganti.

## Lapisan aplikasi iPhone

| Lapisan | Isi |
|---|---|
| **Domain** | `TrainingDiary`: satu-satunya pemilik rencana, set, acuan, dan status jam |
| **Data** | `WatchLink` (satu-satunya sambungan ke jam), `ReceivedStore` |
| **Presentation** | `AppView` (navigasi), `Setup/`, `Today/`, `Guide/`, `History/`, `References/`, `Settings/`, `Components/`, `Research/` |

`app/Shared` berisi yang dipakai keduanya: bentuk data, pesan, aturan sinkron (`SetLedger`), penyimpanan JSON, teks, dan gaya tampilan.

## Yang dikirim antara jam dan iPhone

| Arah | Isi | Cara | Bila perangkat jauh |
|---|---|---|---|
| iPhone → jam | Rencana, waktu hapus semua, permintaan rekam acuan | `updateApplicationContext` | Yang terbaru terkirim saat dekat |
| iPhone → jam | Koreksi, hapus set, tanda terima | `transferUserInfo` | Mengantre |
| Jam → iPhone | Set selesai, set dihapus | `transferUserInfo` | Mengantre. Set dikirim ulang sampai ada tanda terima; penghapusan dikirim sekali |
| Jam → iPhone | Ringkasan acuan, status sensor, waktu rencana diterima | `updateApplicationContext` | Yang terbaru terkirim saat dekat |

## Mode latihan dan mode riset

Keduanya selalu ikut dikompilasi. Tanda `RISET` memilih mana yang dibuka, di `LatihanBahuApp.swift` masing-masing aplikasi.

## Keputusan penting

| Keputusan | Alasan | Akibat |
|---|---|---|
| Sampel diproses di antrean serial | Layar yang sibuk tidak boleh membuat sampel hilang | `Pipeline` hanya boleh diakses dari antreannya |
| Data ditulis tiap 50 sampel | Aplikasi bisa mati di tengah set | Paling banyak sekitar 1 detik hilang |
| Berkas tidak pernah ditimpa | Rekaman peserta tidak bisa diulang | Mengulang set berarti menghapus dulu; di iPhone versi lama disimpan sebagai `(lama n)` |
| Watch hanya percaya tanda terima dari iPhone | Di simulator, sistem melaporkan pengiriman berhasil padahal berkas tidak sampai | Kirim ulang terjadi saat aplikasi dibuka lagi |
| Berkas tidak dihapus otomatis dari Watch | Salinan ganda lebih aman selama pengumpulan data | Pengguna menghapus sendiri; layar menunjukkan mana yang sudah di iPhone |
| Sudut dihitung dari gravitasi (angkat depan, tarikan) dan putaran terhadap sumbu tegak (rotasi luar) | Cukup sensor jam, tanpa kalibrasi; lengan dianggap lurus dan tergantung di awal set | Perkiraan. Rotasi luar dihitung dari posisi awal. Target dari acuan sendiri, atau dari panduan bila belum ada. Selisih sampai 5° dihitung sampai |
| Model hanya mengenali latihan, tidak menilai gerakan | Penilaian dari acuan pribadi tidak butuh contoh gerakan orang lain | Urutannya: acuan pribadi, lalu model, lalu acuan latihan lain. Jam bertanya dan tidak pernah mengganti latihan sendiri |
| Berkas model tidak masuk git | Dilatih dari SPAR (GPL-3.0) | Dibuat dengan `ml/recognise.py export`. Tanpa berkas itu aplikasi tetap berjalan dengan acuan saja |
| Metode hitung ditulis dua kali, Python dan Swift | Python untuk menguji, Swift untuk jam | `ml/fixtures/reps.json` dan `angles.json` memastikan hasilnya sama |

## Bagian Python

| Berkas | Tugas |
|---|---|
| `ml/data.py` | Membaca semua sumber data ke satu format |
| `ml/counter.py` | Penghitung repetisi dan ujinya |
| `ml/angle.py` | Sudut lengan dari sinyal jam |
| `ml/reference.py` | Batas pribadi dan ujinya |
| `ml/fixtures.py` | Contoh sinyal untuk Swift |
| `ml/which.py` | Mengenali latihan lain dari acuan milik pengguna, dan ujinya |
| `ml/recognise.py` | Melatih, menguji, dan mengekspor model Core ML pengenal latihan |
| `ml/shortreps.py` | Pemeriksaan awal penilaian tiap repetisi (M8) |
| `ml/own.py` | Membaca dan memeriksa rekaman sendiri |
| `ml/final.py` | Uji akhir: pilih batas, kunci, lalu uji (M6, M8) |
| `ml/failures.py` | Grafik kegagalan untuk README |
| `ml/test_ml.py` | Uji unit, tanpa data unduhan |
| `ml/cnn.py` | Bentuk jaringan kecil dan cara melatihnya |
| `ml/evaluate.py`, `ml/transfer.py` | Pembanding |

Satu berkas menjawab satu pertanyaan dan bisa dijalankan langsung. Struktur ini tidak diubah karena masih kecil dan perintahnya sudah dirujuk di tiket.

## Yang belum selesai

- Jarak ke acuan disimpan di tiap set (`distance`) dan digambar sebagai kelurusan pita. Artinya seberapa dekat gerak pergelangan dengan acuan, bukan lurusnya lengan: satu sensor di pergelangan tidak bisa mengukur itu.
- Batas perbandingan 1,73 berasal dari data publik; diganti dengan hasil M6 di `Method`.
- Hasil tiap repetisi disembunyikan sampai M8 lolos. Ganti `Method.judgesSingleReps`.
- Model Core ML dilatih dari data publik. Latih ulang dengan rekaman sendiri sebelum aplikasi disebarkan; kecepatannya di jam asli belum diukur.
- Swift membandingkan dengan satu set acuan. Bila M6 memilih 2 atau 3, bagian itu perlu ditambah.
- Koreksi, penghapusan, dan pengiriman set belum terbukti di perangkat asli.
