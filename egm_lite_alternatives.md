# Pilihan arah untuk tiket D01

> **BLUF:** Pakai urutan kerja dari Rencana-Development, tetapi ganti sensornya menjadi Apple Watch dan produknya menjadi latihan bahu. Rencana aslinya butuh AirPods untuk hampir semua bukti nyata, sedangkan alat yang tersedia hanya Mac, iPhone, dan Apple Watch.

---

## Alternatives Considered

### A. Apple Watch untuk latihan bahu (disarankan)

- **Yang dibawa dari rencana baru:** diagnostik sensor lebih dulu, replay, status sesi, pembanding sederhana sebelum ML, uji per orang, kriteria promosi model, dan dua contoh kegagalan nyata.
- **Yang diganti:** AirPods menjadi Apple Watch; kemiringan kepala menjadi hitungan repetisi dan kemiripan dengan gerakan acuan.
- **Kelebihan:** semua tiket bisa diuji pada alat yang ada. Data Apple Watch dari 20 orang dan uji awalnya sudah tersedia.
- **Kekurangan:** PRD baru di Downloads tidak dipakai apa adanya. Instruksi latihan perlu diperiksa fisioterapis sebelum merekam peserta.

### B. Rencana AirPods dengan data simulasi saja

- **Kelebihan:** PRD baru dapat diikuti hampir utuh, dan alur layar bisa dibuat.
- **Kekurangan:** D06 sampai D08 tidak bisa menghasilkan bukti nyata. Portofolio hanya menampilkan simulasi. Fixture yang dirujuk juga tidak ada.

### C. Rencana AirPods dengan AirPods pinjaman

- **Kelebihan:** PRD baru tetap utuh, dan data nyata bisa direkam.
- **Kekurangan:** bertentangan dengan permintaan untuk tidak memakai AirPods. Jadwal bergantung pada alat orang lain selama sekitar empat minggu.

## Pemetaan tiket untuk pilihan A

| Tiket | Rencana asli | Versi Apple Watch |
|---|---|---|
| D01 | Diagnostik AirPods di iPhone | Diagnostik gerak di Watch: Mulai, Berhenti, jumlah sampel, laju, jeda terpanjang |
| D02 | Replay dan status sesi | Sama; replay memakai rekaman SPAR, ditambah uji layar mati dan aplikasi pindah ke latar |
| D03 | Kalibrasi, aturan durasi | Penghitung repetisi langsung dan perekaman gerakan acuan |
| D04 | Perekam riset dan hapus | Sama, ditambah kirim berkas dari Watch ke iPhone |
| D05 | Wawancara dan protokol | Sama, dengan pemeriksaan fisioterapis |
| D06 | Pilot | Sama, dua sesi pada hari berbeda |
| D07 | B0, B1, Random Forest | Tanpa acuan, aturan besar gerakan, Random Forest dengan acuan |
| D08 | Core ML di iPhone | Core ML di Watch |
| D09 | 1D-CNN opsional | Tetap opsional; CNN belum unggul jelas pada uji awal |
| D10 | Demo dan portofolio | Sama |
