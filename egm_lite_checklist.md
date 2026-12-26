# D01 · Diagnostik gerak di Apple Watch

> **BLUF:** Buat satu layar di Apple Watch yang membuktikan sensor bisa dibaca sekitar 50 Hz, termasuk saat layar mati. Belum ada penghitung repetisi, acuan, atau model.

---

Arah: pilihan A di [egm_lite_alternatives.md](egm_lite_alternatives.md), disetujui pengguna pada 26 Desember 2026.

**Review baseline:** commit pertama repositori ini.

## Pekerjaan

- [ ] Git lokal dan repositori GitHub privat; data mentah, model, dan `.venv` tidak ikut.
- [ ] Proyek Xcode `LatihanBahu` dengan aplikasi Watch, pendamping iPhone, dan target uji.
- [ ] `MotionStats.swift`: jumlah sampel, laju median, p95 selang, jeda terpanjang, dan panjang percepatan total. Sampel dengan waktu mundur atau tidak valid ditolak.
- [ ] `MotionSession.swift`: `CMMotionManager` 50 Hz dan `WKExtendedRuntimeSession` jenis fisioterapi. Mulai, berhenti, izin ditolak, sensor tidak tersedia, dan sesi berakhir sendiri.
- [ ] `ContentView.swift`: status, tombol Mulai dan Berhenti, serta hasil ukur. Terbaca dengan VoiceOver dan teks besar.
- [ ] Unit test untuk `MotionStats`, termasuk sampel kosong, waktu mundur, dan jeda.
- [ ] Build dan uji di simulator watchOS.

## Uji yang ditunda sampai Apple Watch tersambung

- `[⏳ ACK]` Rekam 60 detik dengan layar menyala, lalu 60 detik dengan layar mati. Lulus bila laju median 45–55 Hz dan jeda terpanjang di bawah 0,2 detik.
- `[⏳ ACK]` *Signing* dan pemasangan ke Watch fisik.

## Di luar D01

Replay, penyimpanan berkas, kirim ke iPhone, penghitung repetisi, acuan, dan Core ML.

---

### 🔍 Assumption Lifecycle Legend:

- `[⚠️ UNVERIFIED]`: kontrak luar yang belum terbukti; perlu bukti langsung.
- `[⏳ ACK]`: asumsi yang risikonya diterima; uji empirisnya sudah dijadwalkan.
