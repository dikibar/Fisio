# Enam ide project ML untuk portfolio AIML Institute

* **Tanggal riset:** 2026-12-26
* **Batas waktu:** pendaftaran 1 Februari 2027; Portfolio Clinic 14 dan 19 Januari
* **Label bukti:** **[Diuji]** saya jalankan sendiri di Mac ini; **[Sumber]** ada di sumber tertaut; **[Dugaan]** penilaian saya, belum diuji

## Peringkat

| # | Ide | Data | Kesulitan | Risiko utama |
|---|---|---|---|---|
| 1 | Pembaca aksara Jawa atau Sunda | Kecil, nonkomersial | Sedang | Data nyata sedikit |
| 2 | Suara nyamuk yang tahu kapan tidak yakin | Besar, CC BY | Tinggi | Akurasi akhir rendah |
| 3 | Pelatih unggah-ungguh bahasa Jawa | Kecil, nonkomersial | Sedang | Harus paham bahasa Jawa |
| 4 | Label ikon berbahasa Indonesia untuk tunanetra | Besar, CC BY | Sedang | Tidak bisa menyuntik label ke aplikasi lain |
| 5 | Pengenal suara Jawa atau Sunda di iPhone | Sangat besar, CC BY-SA | Tinggi | Waktu latih |
| 6 | Uji ketahanan detektor promosi judi online | Sedang, nonkomersial | Rendah-sedang | Topiknya ramai |

## 1. Pembaca aksara Jawa atau Sunda dari kamera

* **Fenomena:** Bahasa Jawa punya sekitar 80 juta penutur, tetapi regenerasinya melemah menurut dosen Unnes yang dikutip [RRI](https://rri.co.id/semarang/budaya/2620946/keluarga-punya-peran-penting-dalam-pelestarian-bahasa-jawa). Saya tidak menemukan angka resmi tentang kemampuan membaca aksaranya.
* **Masalah:** OCR umum tidak bisa membacanya. **[Diuji]** Daftar bahasa OCR Apple Vision di macOS 26.6.2 tidak memuat Jawa atau Sunda. Pada 5 gambar contoh, 3 kosong dan 2 salah total; satu baris Jawa terbaca sebagai huruf Thai.
* **Dampak:** Naskah dan buku lama sulit dicari, disalin, atau dibaca orang yang tidak menguasai aksaranya.
* **Yang sudah ada:** Pada benchmark [NusaAksara](https://arxiv.org/pdf/2502.18148.pdf), semua model yang diuji punya character error rate di atas 1 untuk Jawa, Sunda, Bali, Batak, Lontara, dan Pegon. Ini satu benchmark, dan hasil lebih baik ada di data lain.
* **Celah / pertanyaan project:** Seberapa jauh data sintetis dari font bisa menggantikan data nyata, dan apa yang membuatnya gagal di cetakan lama?
* **Data:** [NusaAksara](https://huggingface.co/datasets/NusaAksara/NusaAksara), 6.433 potongan, 816 Jawa dan 823 Sunda, dengan transkripsi, transliterasi, dan terjemahan. CC BY-NC 4.0 pada repo OCRData. Gambarnya ada di server luar, jadi unduh lebih awal. Tidak ada data uji terpisah; buat sendiri per halaman agar tidak bocor.
* **Tech stack:** Python, PyTorch (MPS), model kecil CNN + CTC, generator data sintetis; coremltools ke Core ML; VisionKit dan SwiftUI. **[Diuji]** Font Noto Sans Javanese dan Sundanese sudah ada di macOS.
* **Batasan:** Pilih satu aksara. Aksara Jawa punya pasangan huruf bertumpuk sehingga lebih sulit. **[Dugaan]** Sunda lebih aman untuk 5 minggu.

## 2. Suara nyamuk yang tahu kapan tidak yakin

* **Fenomena:** iNews melaporkan [98.935 kasus dengue](https://www.inews.id/lifestyle/health/98935-kasus-dengue-tercatat-hingga-november-2026-263-pasien-meninggal-dunia) hingga November 2026 dan 263 kematian hingga September 2026. Media lain memakai cakupan berbeda.
* **Masalah:** Model gagal di kondisi rekaman baru: balanced accuracy 0,881 turun ke 0,175 ([paper baseline](https://arxiv.org/html/2603.20118v1)).
* **Dampak:** Identifikasi yang keliru bisa membuat orang lengah terhadap Aedes.
* **Yang sudah ada:** [Pemenang challenge](https://biodcase.github.io/challenge2026/task5-results) mencapai 0,313. Tingkat genus sekitar 0,50, dari [satu preprint](https://arxiv.org/abs/2610.09737).
* **Celah / pertanyaan project:** Berapa sedikit contoh dari lokasi baru yang memulihkan model, dan kapan model harus menolak menjawab?
* **Data:** [BioDCASE 2026 Task 5](https://zenodo.org/records/20478577), 271.380 klip, 3,8 GB, CC BY 4.0. Satu kondisi memuat 97,9% klip.
* **Tech stack:** PyTorch (MPS), log-mel, CNN kecil, embedding Perch 2.0 sebagai pembanding; Core ML, AVAudioEngine, SwiftUI.
* **Batasan:** Bukan alat kesehatan. Tidak ada rekaman Indonesia yang teridentifikasi. Konversi Perch ke Core ML belum dicek.

## 3. Pelatih unggah-ungguh bahasa Jawa

* **Fenomena:** Pemakaian krama menurun di kalangan muda menurut jurnal yang ditemukan; angka resmi belum ditemukan.
* **Masalah:** Memilih ngoko atau krama bergantung pada lawan bicara, dan model bahasa besar pun keliru.
* **Dampak:** Salah tingkat tutur bisa terdengar tidak sopan.
* **Yang sudah ada:** [Paper ACL 2025](https://arxiv.org/html/2502.20864v2) mencapai akurasi 95,65% untuk menebak tingkat tutur kalimat buku. Saat membuat percakapan, ketepatan model besar hanya sekitar 41-62%.
* **Celah / pertanyaan project:** Apakah model yang dilatih dari buku masih benar pada kalimat sehari-hari, misalnya dialek Surabaya, dan bisakah ia menunjuk kata yang salah?
* **Data:** [Unggah-Ungguh](https://huggingface.co/datasets/JavaneseHonorifics/Unggah-Ungguh), 2.009 kalimat dan 80 percakapan (sekitar separuh korpus asli), CC BY-NC 4.0. Perlu tambahan kalimat uji buatan sendiri yang diperiksa penutur.
* **Tech stack:** Hugging Face Transformers, Javanese DistilBERT, PyTorch (MPS); Core ML, SwiftUI.
* **Batasan:** Bagi data per kelompok makna agar tidak bocor. **[Diuji]** Foundation Models di macOS 26.6.2 tidak mencantumkan bahasa Indonesia maupun Jawa.

## 4. Label ikon berbahasa Indonesia untuk tunanetra

* **Fenomena:** Data DTSEN yang dikutip media menyebut 4,2 juta penyandang disabilitas netra; cek sumber aslinya sebelum dikutip.
* **Masalah:** Pembaca layar hanya menyebut "tombol" bila ikon tidak diberi label. Paper [MobileViews](https://arxiv.org/pdf/2409.14337) melaporkan 68,8% gambar interaktif tidak berlabel (Android).
* **Dampak:** Pengguna harus menebak fungsi tombol. Angka dampak di Indonesia tidak ditemukan.
* **Yang sudah ada:** Apple punya [Screen Recognition](https://machinelearning.apple.com/research/creating-accessibility-metadata) dan [pelabelan ikon](https://pr-mlr-shield-prod.apple.com/research/icon-labelling) (96,3% untuk ikon umum, 78,6% untuk ikon langka).
* **Celah / pertanyaan project:** Seberapa jauh konteks di sekitar ikon memperbaiki label, terutama untuk ikon langka dan bahasa Indonesia?
* **Data:** [RICO Widget Captioning](https://huggingface.co/datasets/bevaya/RICO-WidgetCaptioning), 48.325 contoh, 2,9 GB, CC BY 4.0. Bahasa Inggris, layar Android lama.
* **Tech stack:** PyTorch atau MLX, encoder gambar kecil; Core ML, Vision, SwiftUI. Bentuk paling masuk akal adalah alat audit tangkapan layar untuk desainer dan developer.
* **Batasan:** Aplikasi iOS biasa tidak bisa menambahkan label ke aplikasi lain. Apple sudah kuat di sini, jadi posisinya harus jelas.

## 5. Pengenal suara Jawa atau Sunda di iPhone

* **Fenomena:** Sama dengan ide 1.
* **Masalah:** **[Diuji]** Speech framework di macOS 26.6.2 mencantumkan id-ID, tetapi tidak Jawa atau Sunda.
* **Dampak:** Penutur harus beralih bahasa untuk memakai dikte.
* **Yang sudah ada:** [Fine-tuning Whisper Large-v3](https://arxiv.org/html/2509.25878v1) menurunkan word error rate dari 74,62 ke 21,14 (Jawa) dan 78,90 ke 3,72 (Sunda).
* **Celah / pertanyaan project:** Seberapa kecil model bisa dibuat sebelum kesalahannya tidak lagi bisa diterima?
* **Data:** [SLR35 Jawa](https://www.openslr.org/35/) (sekitar 185 ribu ucapan) dan [SLR36 Sunda](https://www.openslr.org/36/) (sekitar 220 ribu), CC BY-SA 4.0. Suara membaca, bukan percakapan.
* **Tech stack:** Whisper tiny atau base, LoRA, PyTorch atau MLX; Core ML, SwiftUI.
* **Batasan:** Studi rujukan memakai lebih dari 240 jam GPU. Harus memakai sebagian data dan model kecil.

## 6. Uji ketahanan detektor promosi judi online

* **Fenomena:** PPATK mencatat perputaran [Rp86,82 triliun](https://kabar24.bisnis.com/read/20260805/16/1993921/ppatk-catat-nilai-perputaran-judol-turun-per-semester-i2026-jumlah-transaksi-melonjak) pada semester I 2026.
* **Masalah:** Promosi disamarkan dengan huruf aneh, gambar, dan istilah baru.
* **Dampak:** 12,3 juta orang tercatat melakukan deposit sepanjang 2025 menurut laporan media tentang data PPATK.
* **Yang sudah ada:** Banyak studi melaporkan F1 sekitar 0,98 atau lebih, sehingga detektor biasa bukan hal baru.
* **Celah / pertanyaan project:** Apakah skor itu bertahan di platform lain dan pada penyamaran baru?
* **Data:** [Indonesian Gambling Multimodal](https://huggingface.co/datasets/0xRafie/indonesian-gambling-multimodal-dataset), 5.028 posting, 0,94 GB, CC BY-NC 4.0. Porsi judi 65% di Facebook tetapi 14% di TikTok, jadi model bisa belajar mengenali platform, bukan judinya.
* **Tech stack:** IndoBERT kecil dan encoder gambar, PyTorch (MPS); Core ML, Share Extension, SwiftUI.
* **Batasan:** Topik ramai; nilai jualnya hanya pada uji ketahanan.

## Ide yang gugur

* **Deteksi bom ikan dari suara laut:** masalahnya kuat, tetapi dataset audio terbuka tidak ditemukan. [Kodenya](https://github.com/ben-williams-ai/Bomb-Fishing) terbuka; paper asli tidak bisa saya buka.
* **Ucapan orang gagap berbahasa Indonesia:** tidak ditemukan korpus asli yang terbuka.
* **Deteksi burung SEABAD:** data ditarik karena masalah lisensi.
* **Penyaring SMS atau telepon penipuan Indonesia:** tidak ditemukan dataset terbuka di Hugging Face; Kaggle dan Mendeley belum dicek.
* **Banjir, longsor, kualitas udara:** ada data satelit dan sensor, tetapi kurang cocok untuk model di iPhone.

## Catatan tech stack

* Pelatihan di M4 Pro 24 GB dan konversi ke Core ML belum diuji untuk ide mana pun. Uji konversi model kosong di minggu pertama, sebelum melatih.
* Daftar bahasa diuji di macOS 26.6.2, bukan iOS 27. Periksa ulang di iPhone sasaran.
* Untuk audio, perhitungan spektrogram sering jadi titik rawan konversi; siapkan opsi menghitungnya di Swift.
* Data berlisensi NC boleh untuk portfolio nonkomersial, tetapi jangan dipakai untuk aplikasi berbayar.
