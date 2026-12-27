# Gerak

Prototipe 77 layar dan animasi Lottie-nya. Sumber gambar: Figma, halaman "Desain v3.1 · Berwarna".

- `lottie/`: 18 file animasi untuk iPhone.
- `prototipe/`: halaman yang bisa diklik. Tab "Katalog gerak" memuat pemicu, durasi, kurva, dan padanan SwiftUI untuk jam.
- `ekspor.mjs`: membuat ulang `lottie/` dari `prototipe/lottie-bangun.js`.
- `bangun.py`: memotong ekspor SVG papan Figma menjadi `layar.json`. Ekspor papannya (`svg/`) tidak disimpan di sini, dan skrip ini menulis ke `web/`.

Membuka prototipe:

    python3 -m http.server 8791 --directory design/motion/prototipe

Membuat ulang file Lottie:

    node design/motion/ekspor.mjs design/motion/prototipe design/motion/lottie

Uji: buka prototipe, muat `uji.js` di konsol, lalu jalankan `await Uji(0, 77)`. `salah` dan `kecil` harus kosong.

Gambar anatomi diolah dari BodyParts3D, © The Database Center for Life Science, CC Attribution 4.0 International.
