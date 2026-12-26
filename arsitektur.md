# Rancangan sistem

Berlaku sejak 26 Desember 2026. Tanda *rencana* berarti belum dibuat.

## Gambaran besar

```mermaid
flowchart LR
  subgraph Watch[Apple Watch]
    S[Sensor 50 Hz] --> R[RecordingSession] --> C[Berkas CSV]
    R -.rencana.-> H[Hitung repetisi dan bandingkan acuan]
  end
  subgraph Phone[iPhone]
    P[Simpan dan tampilkan]
  end
  subgraph Mac[Mac]
    M[Python: uji metode]
  end
  C -->|berkas| P
  P -->|tanda terima: nama dan ukuran| C
  P -->|Bagikan, AirDrop| M
  M -.->|aturan dan contoh uji| H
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
| **Domain** | `RecordingSession`, `MotionStats`, `RecordingName`, `Ports` | Tidak mengimpor CoreMotion, WatchKit, WatchConnectivity, atau SwiftUI |
| **Data** | `DeviceMotionSource`, `PhysicalTherapyBackground`, `CSVWriter`, `RecordingStore`, `PhoneLink` | Satu berkas untuk satu teknologi |
| **Presentation** | `RecordView`, `RecordingsView`, `StatsSection`, `Titles` | Semua teks untuk pengguna ada di sini |
| **App** | `LatihanBahuApp` | Satu-satunya tempat bagian-bagian disambungkan |

Domain meminta tiga hal lewat protokol: `MotionSource`, `RecordingWriter`, dan `BackgroundKeeper`. Protokol dibuat karena uji memerlukan sensor tiruan; tidak ada protokol untuk bagian yang tidak perlu diganti.

Aplikasi iPhone hanya menerima, menampilkan, membagikan, dan menghapus berkas, jadi cukup punya **Data** dan **Presentation**. Kode yang dipakai kedua aplikasi ada di `app/Shared`.

## Keputusan penting

| Keputusan | Alasan | Akibat |
|---|---|---|
| Sampel diproses di antrean serial | Layar yang sibuk tidak boleh membuat sampel hilang | `Pipeline` hanya boleh diakses dari antreannya |
| Data ditulis tiap 50 sampel | Aplikasi bisa mati di tengah set | Paling banyak sekitar 1 detik hilang |
| Berkas tidak pernah ditimpa | Rekaman peserta tidak bisa diulang | Mengulang set berarti menghapus dulu; di iPhone versi lama disimpan sebagai `(lama n)` |
| Watch hanya percaya tanda terima dari iPhone | Di simulator, sistem melaporkan pengiriman berhasil padahal berkas tidak sampai | Kirim ulang terjadi saat aplikasi dibuka lagi |
| Berkas tidak dihapus otomatis dari Watch | Salinan ganda lebih aman selama pengumpulan data | Pengguna menghapus sendiri; layar menunjukkan mana yang sudah di iPhone |
| Metode hitung ditulis dua kali, Python dan Swift | Python untuk menguji, Swift untuk jam | `ml/fixtures/reps.json` memastikan hasilnya sama (*rencana*, S4) |

## Bagian Python

| Berkas | Tugas |
|---|---|
| `ml/data.py` | Membaca semua sumber data ke satu format |
| `ml/counter.py` | Penghitung repetisi dan ujinya |
| `ml/reference.py` | Batas pribadi dan ujinya |
| `ml/fixtures.py` | Contoh sinyal untuk Swift |
| `ml/evaluate.py`, `ml/cnn.py`, `ml/transfer.py` | Pembanding |

Satu berkas menjawab satu pertanyaan dan bisa dijalankan langsung. Struktur ini tidak diubah karena masih kecil dan perintahnya sudah dirujuk di tiket.

## Rencana berikutnya

- **S4:** `RepCounter` masuk ke Domain dan menerima sampel yang sama dengan `RecordingWriter`.
- **S5:** perbandingan acuan masuk ke Domain; penyimpanan acuan masuk ke Data.
- **S6:** bentuk data riwayat masuk ke `app/Shared`.
