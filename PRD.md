# PRD: Pendamping Latihan Bahu di Apple Watch

Status: draf 2, 26 Desember 2026. Sumber: riset CBL "Pemantau Ergonomi & Fisioterapi Tanpa Kamera".
Perangkat: **Mac, iPhone, dan Apple Watch saja.**

Penanda: 🔶 asumsi yang belum terbukti, 🔵 pertanyaan yang harus dijawab.

## 1. Ringkasan

Aplikasi Apple Watch dan iPhone yang menghitung repetisi latihan bahu di rumah dan memberi tahu ketika gerakan mulai berbeda dari **contoh gerakan benar milik pengguna sendiri**. Contoh itu direkam sekali saat didampingi fisioterapis. Aplikasi tidak memakai kamera, dan data gerak tidak dikirim ke server.

Pertanyaan riset proyek ini: **apakah satu contoh gerakan benar dari tiap orang membuat pemeriksa gerakan lebih jarang salah menegur?** Uji awal pada 30 orang menunjukkan ya, untuk tiga latihan lengan dengan sensor lengan bawah. Hal itu belum diuji pada Apple Watch.

## 2. Perubahan dari riset awal

| Riset awal | PRD ini | Alasan |
|---|---|---|
| AirPods, iPhone, atau Apple Watch | Apple Watch sebagai sensor, iPhone untuk rencana dan riwayat | Alat yang Anda miliki |
| Ergonomi dan fisioterapi | Latihan bahu saja | Jam di pergelangan membaca gerak lengan, bukan postur leher atau punggung |
| Kalibrasi netral 5 detik | Satu set gerakan benar sebagai acuan pribadi | Menurunkan teguran keliru pada uji awal |
| Dataset EMG dan IMU Mendeley | SPAR (Apple Watch) dan PHYTMO (lengan bawah) | Lebih dekat dengan pergelangan tangan dan label yang dibutuhkan |
| Masalah utama: nyeri punggung dan leher | Latihan di rumah tidak dikerjakan sesuai porsi | Sesuai dengan yang bisa diukur alat ini |

## 3. Masalah

**Siapa:** orang yang mendapat latihan bahu dari fisioterapis dan mengerjakannya sendiri di rumah.

**Apa:** mereka tidak tahu apakah latihannya cukup dan masih benar, dan fisioterapis hanya bisa mengandalkan ingatan pasien.

**Bukti:** pada survei 319 pasien, partisipasi latihan mandiri sekitar 48–50%. Pasien yang ikut sebagian hanya mengerjakan rata-rata 33% dari porsinya. Alasan yang dicatat riset awal adalah waktu dan rasa bosan, jadi hitungan otomatis belum tentu menyelesaikan akar masalahnya 🔶.

**Yang tidak diklaim:** aplikasi ini tidak mendiagnosis, mengobati, atau menggantikan fisioterapis.

### Pemeriksaan bukti dari riset awal

| Klaim | Hasil pemeriksaan |
|---|---|
| Partisipasi 48–50%, porsi 33% (Ulutas) | Sesuai; laporan mandiri pasien, bukan pengukuran |
| Kamera RGB "secara nyata menurunkan kepatuhan" | **Perlu diubah.** Makalah itu tidak mengukurnya, hanya mengutip penelitian lain |
| 635 juta orang mengalami nyeri punggung bawah | Sesuai artikel berita, tetapi tidak relevan lagi untuk produk ini |
| ICC 0,993 sensor headphone; WorkWell −22° | Tidak dipakai lagi |
| Ketidakpatuhan hingga 50% (PMC5856927) | Belum terverifikasi, halaman tidak dapat dibaca |
| IJOSH UNAIR, WHO, Buraschi dkk., BU 2018 | Belum terverifikasi |
| Portofolio maksimal 5 proyek dalam PDF berbahasa Inggris | **Tidak sesuai.** Halaman pendaftaran meminta 1–3 proyek, tanpa menyebut format atau bahasa |

## 4. Pengguna

**Persona utama 🔶:** Bima, 34, menjalani latihan bahu tiga kali seminggu di rumah. Ia sering lupa hitungan dan ragu apakah gerakannya masih sama seperti di klinik.

**Kebutuhan:** "Saat latihan sendiri, saya ingin jumlahnya tercatat dan ditegur hanya bila gerakannya memang berubah, supaya saya yakin latihannya tidak sia-sia."

**Pengguna kedua:** fisioterapis yang mendampingi rekaman acuan.

**Sebelum membangun antarmuka:** bicara dengan 3 orang yang pernah menjalani fisioterapi dan minimal 1 fisioterapis.

## 5. Solusi

1. Di iPhone, pengguna memilih latihan, sisi tubuh, dan target repetisi.
2. Dalam sesi pertama yang didampingi, pengguna merekam satu set gerakan benar di Watch.
3. Di rumah, Watch menghitung repetisi dan bergetar saat target tercapai.
4. Setelah tiap set, Watch menampilkan "mirip acuan" atau "berbeda dari acuan".
5. iPhone menampilkan set yang selesai dan set yang perlu dicek bersama fisioterapis.

**Latihan versi 1:** mengangkat lengan ke depan, rotasi luar dengan *resistance band*, dan tarikan trapezius bawah dengan *band*. Ketiganya jarang tertukar satu sama lain pada data uji.

Umpan balik diberikan setelah set selesai, bukan di tengah gerakan. Pesannya menyebut "berbeda dari acuan", bukan "salah".

## 6. Hasil uji awal

Setiap pengujian memakai orang yang tidak ikut dilatih, dibagi dalam 5 kelompok.

### Menghitung repetisi (Apple Watch, 20 orang, 280 set, target 20)

Tanpa ML, hanya mencari puncak gerakan:

| Sinyal | Rata-rata selisih | Selisih maksimal 1 | Selisih maksimal 2 |
|---|---|---|---|
| Giroskop | **0,8 repetisi** | 90% set | 95% set |
| Akselerometer | 1,0 repetisi | 86% set | 91% set |

### Mengenali 7 latihan (data yang sama)

| Model | Akurasi per 4 detik | Orang terburuk | Set dikenali benar |
|---|---|---|---|
| Regresi logistik | 0,88 | 0,66 | 255/280 |
| Random forest | 0,85 | 0,64 | 247/280 |
| 1D-CNN (3 seed) | 0,88–0,90 | 0,58–0,66 | 253–262/280 |

Kesalahan terbanyak: angkat samping dengan angkat depan, dan rotasi dalam dengan rotasi luar. Karena pengguna sudah memilih latihannya, model ini hanya dipakai untuk memeriksa pilihan yang keliru.

### Gerakan benar atau salah (PHYTMO, sensor lengan bawah, 30 orang)

| Latihan | Model | Salah yang tertangkap | Benar yang keliru ditegur |
|---|---|---|---|
| Tekuk siku | Random forest tanpa acuan | 96% | 19% |
| | **Random forest dengan acuan** | 96% | **4%** |
| | Aturan besar gerakan dengan acuan | 94% | 9% |
| Lengan ke atas kepala | Random forest tanpa acuan | 100% | 14% |
| | **Random forest dengan acuan** | 100% | **2%** |
| | Aturan besar gerakan dengan acuan | 98% | 12% |
| Meremas (SQZ) | Random forest tanpa acuan | 92% | 22% |
| | **Random forest dengan acuan** | 95% | **9%** |
| | Aturan besar gerakan dengan acuan | 88% | 28% |

### Artinya

- Acuan pribadi memangkas teguran keliru pada ketiga latihan. Ini temuan terkuat untuk portofolio.
- Menghitung repetisi tidak memerlukan ML.
- Pada pengenalan latihan, CNN hampir sama dengan regresi logistik.
- CNN pengenal latihan dapat diekspor ke Core ML: 59 KB, 0,22 ms per jendela di Mac ini. Belum dijalankan di Apple Watch.

### Batasan

- Peserta kedua dataset adalah sukarelawan, dan SPAR hanya merekam orang dengan bahu tanpa keluhan. Kesalahan pasien bisa lebih halus daripada kesalahan dalam PHYTMO.
- Acuan dan set uji direkam pada hari yang sama. Memasang ulang jam di hari lain bisa menurunkan hasil.
- PHYTMO tidak memakai Apple Watch, dan latihannya berbeda dari latihan versi 1. **Model kualitasnya tidak bisa langsung dipakai**; yang dibawa adalah metodenya.
- Angka 20 repetisi berasal dari protokol, bukan hitungan ulang per set.

## 7. Ukuran keberhasilan

Semua diukur pada rekaman Apple Watch sendiri.

**Utama:** set benar yang keliru ditegur, saat minimal 80% set yang sengaja diubah tertangkap.
- Titik awal di PHYTMO: 2–9% dengan acuan, 14–22% tanpa acuan.
- Target 🔶: maksimal 10%, dengan acuan dari hari yang berbeda.

**Pendukung**
- Selisih hitungan maksimal 1 pada minimal 90% set.
- Teguran keliru dengan acuan lebih rendah daripada tanpa acuan.

**Batas yang tidak boleh dilanggar**
- Model di bawah 1 MB dan inferensi di bawah 50 ms di Apple Watch.
- Baterai Watch terpakai maksimal 5% untuk latihan 15 menit 🔶.
- Tidak ada data gerak yang dikirim ke server.

**Aturan keputusan:** pakai cara paling sederhana yang hasilnya setara. Jika aturan besar gerakan sama baiknya dengan model pada data sendiri, aplikasi memakai aturan itu.

## 8. Kebutuhan

**Hipotesis:** kami percaya acuan pribadi akan membuat teguran keliru maksimal 10%, karena cara bergerak antarorang berbeda, sedangkan gerakan satu orang lebih konsisten.

**K1. Rekam acuan**
- [ ] Pengguna merekam satu set berisi minimal 8 repetisi per latihan dan sisi.
- [ ] Watch menampilkan hasil hitungan, dan pengguna dapat mengulang rekaman.
- [ ] Acuan dapat diganti, dan tanggalnya terlihat.

**K2. Hitung repetisi**
- [ ] Hitungan bertambah paling lambat 2 detik setelah repetisi selesai.
- [ ] Watch bergetar sekali saat target tercapai.
- [ ] Pengguna dapat mengoreksi jumlah setelah set selesai.

**K3. Bandingkan dengan acuan**
- [ ] Hasil muncul paling lambat 3 detik setelah set selesai.
- [ ] Hasil memakai teks dan ikon, tidak hanya warna.
- [ ] Tanpa acuan, aplikasi hanya menghitung.

**K4. Riwayat di iPhone**
- [ ] Set tersimpan walau iPhone tidak di dekat Watch, lalu tersinkron kemudian.
- [ ] Riwayat menampilkan tanggal, latihan, jumlah, dan hasil perbandingan.
- [ ] Pengguna dapat menghapus semua data.

**K5. Kondisi gagal**
- [ ] Izin gerak ditolak: aplikasi menjelaskan cara mengaktifkannya.
- [ ] Latihan tampak berbeda dari pilihan: aplikasi bertanya, tidak mengganti sendiri.
- [ ] Sesi terputus: repetisi yang sudah dihitung tetap tersimpan.

**Catatan teknis**
- `CMMotionManager` membaca gerak di Watch dengan interval yang dapat diatur; proyek ini memakai 50 Hz seperti SPAR.
- Agar tetap berjalan saat layar mati, aplikasi memakai `WKExtendedRuntimeSession` jenis fisioterapi, dengan batas 1 jam. Laju sensor selama sesi ini perlu dibuktikan di D01.
- Versi langsung di Python (`ml/counter.py`) mencapai selisih maksimal 1 pada 95% set untuk tiga latihan versi 1. Versi Swift harus memberi hasil yang sama (tiket S4).
- Data gerak perlu direkam dengan Watch asli, bukan simulator.

## 9. Di luar cakupan

- **AirPods dan alat lain di luar Mac, iPhone, dan Apple Watch.**
- **Postur duduk, leher, dan punggung:** tidak terbaca andal dari pergelangan tangan.
- **Kamera, akun, *cloud*, dan dasbor klinik.**
- **Saran medis atau perubahan porsi latihan.**
- **Mendeteksi latihan otomatis sepanjang hari:** data yang ada tidak berisi kegiatan selain latihan.

## 10. Data

| Data | Isi | Lisensi | Status |
|---|---|---|---|
| SPAR | Apple Watch 2 dan 3, 20 orang, 7 latihan bahu, 50 Hz | GPL-3.0 | Terunduh dan teruji |
| PHYTMO | Sensor lengan bawah, 30 orang, 3 latihan, label benar dan salah | CC BY 4.0 | Bagian lengan bawah terunduh dan teruji |
| Rekaman sendiri | Apple Watch, 6–8 orang, 3 latihan, 2 hari | Persetujuan peserta | Belum ada; lihat [protokol](protokol_rekaman.md) |

Bagi rekaman sendiri **sebelum melihat hasil**: 2 orang pertama untuk menyetel, sisanya hanya untuk uji akhir.

## 11. Jadwal

| Tanggal | Hasil |
|---|---|
| 26 Des–1 Jan | Uji rekam 1 menit dari Watch, bicara dengan fisioterapis, coba acuan pribadi pada diri sendiri |
| 2–10 Jan | Rekaman peserta, dua hari per orang |
| 11–13 Jan | Uji akhir dan analisis kegagalan |
| 14 Jan | Portfolio Clinic pertama: bawa hasil dan satu halaman ringkasan |
| 15–22 Jan | Aplikasi Watch dan iPhone; Clinic kedua 19 Jan |
| 23–29 Jan | Video demo, repositori, halaman portofolio berbahasa Inggris |
| **1 Feb** | Batas pendaftaran |

Jika terlambat, potong riwayat iPhone lebih dulu. Rekaman sendiri, analisis kegagalan, dan demo hitungan di Watch harus tetap ada.

## 12. Risiko

| Risiko | Penanganan |
|---|---|
| Acuan tidak berlaku di hari lain | Diuji langsung lewat rekaman dua hari; bila gagal, minta acuan baru tiap sesi |
| Gerakan salah buatan terlalu mudah dideteksi | Minta perubahan kecil, dan laporkan per jenis perubahan |
| Peserta terlalu sedikit | Tampilkan hasil per orang |
| GPL-3.0 pada SPAR | Cantumkan sumber; jangan masukkan datanya ke aplikasi. Bila model dari SPAR ikut dirilis, periksa dulu syarat lisensinya |
| Dianggap alat kesehatan | Gunakan istilah "berbeda dari acuan" dan sarankan bertanya ke fisioterapis |

## 13. Pertanyaan terbuka

- 🔵 Apple Watch seri berapa dan versi watchOS berapa yang Anda punya?
- 🔵 Adakah fisioterapis yang bisa memeriksa tiga latihan dan contoh gerakan salahnya?
- 🔵 Apakah proyek ini dikerjakan sendiri atau berkelompok? Halaman pendaftaran meminta peran Anda.
