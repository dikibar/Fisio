// Daftar gerak: data contoh untuk tiap file Lottie, plus spesifikasi untuk iPhone dan Apple Watch.
// Dipakai halaman (tab Katalog gerak) dan ekspor.mjs.
globalThis.Katalog = (() => {
  const LB = globalThis.LottieBangun;
  // Mengambil goresan sebuah lapisan langsung dari teks SVG, sehingga jalan juga tanpa peramban.
  const ambil = (layar, id, lapis) => {
    const s = layar[id].svg, p = s.indexOf(`data-n="${lapis}"`), a = s.lastIndexOf('<', p); let d = 0, i = a;
    do { const m = /<(\/?)([a-zA-Z]+)[^>]*?(\/?)>/g; m.lastIndex = i; const t = m.exec(s); if (!t) break; i = m.lastIndex; d += t[1] ? -1 : t[3] ? 0 : 1; } while (d > 0);
    return [...s.slice(a, i).matchAll(/<path [^>]*>/g)].map(([t]) => { const k = n => (new RegExp(` ${n}="([^"]*)"`).exec(t) || [])[1]; return { d: k('d'), c: k('stroke'), w: +k('stroke-width') || 1 }; }).filter(j => j.c);
  };
  const M = [1, .97, 1, .98, 1, .95, 1, .98, .97, 1, .98, .99], B = [...M.slice(0, 9), .7, .62, .52];
  const contoh = (v, gelap = 12) => ({ x: 8, b: 88, p: 28, H: 64, r: 2.4, e: [], v: v.map((z, i) => z === null ? null : [z, i >= gelap ? 'g' : 'k']) });
  const lottie = [
    ['pita-mirip', 'Pita lipat', 'Detail set dan Hasil dibuka', 'Tiap lipatan berdiri 0,3 detik, jeda 0,07 detik', 'pegas', 'Shape per lipatan, scaleEffect(y:) dari dasar', () => LB.pita(contoh(M))],
    ['pita-berbeda', 'Pita dengan repetisi pendek', 'Hasil set berbeda dari acuan', 'Lipatan gelap naik penuh lalu turun ke tingginya, 0,5 detik', 'rata', 'Sama, dengan dua kunci di keyframeAnimator', () => LB.pita(contoh(B, 9))],
    ['pita-rekam', 'Pita saat merekam', 'Sensor menghitung satu repetisi', 'Satu lipatan per repetisi, 0,3 detik', 'pegas', 'withAnimation tiap jumlah repetisi berubah', () => LB.pita(contoh([...M.slice(0, 5), null, null, null]), { satu: 34 })],
    ['pita-bandingkan', 'Membandingkan dengan acuan', 'Set selesai, hasil sedang dihitung', 'Dua belas lipatan, 1,7 detik', 'pegas', 'TimelineView sampai hasil tersedia', () => LB.pita(contoh(M), { satu: 7 })],
    ['pita-hapus', 'Pita rebah', 'Set atau rekaman dihapus', 'Dari kanan ke kiri, 0,8 detik', 'keluar', 'scaleEffect(y: 0) berurutan', () => LB.pita(contoh(M), { jatuh: true, satu: 2 })],
    ['cincin-repetisi', 'Cincin repetisi', 'Tiap repetisi di jam', 'Ruas tergambar 0,23 detik, menebal lalu kembali', 'halus', 'Circle().trim(from:to:) per ruas', L => LB.cincin(ambil(L, 'j-repetisi-8', 'Cincin repetisi'), { satu: 30 })],
    ['cincin-target', 'Target tercapai', 'Repetisi ke-12, bersama satu getaran', 'Cincin penuh membesar 8%, 0,5 detik', 'pegas', 'trim lalu scaleEffect, WKInterfaceDevice.current().play(.success)', L => LB.cincin(ambil(L, 'j-target-tercapai', 'Cincin repetisi'), { dari: 8, satu: 26, rayakan: true })],
    ['hitung-mundur', 'Hitung mundur', 'Tombol Rekam atau Mulai', '3 detik, satu ruas habis tiap detik', 'lurus', 'TimelineView(.animation) dan trim', L => { const js = ambil(L, 'j-bersiap', 'Cincin repetisi'); return LB.mundur(js, 520, 420, 60); }],
    ['tersimpan', 'Lambang centang', 'Acuan tersimpan, jam siap, data terhapus', 'Bulatan 0,4 detik, centang 0,33 detik', 'pegas', 'scaleEffect lalu trim pada centang', L => LB.lambang(60, 60, 40, '#D62A6F', [{ d: 'M43 61L55 73L78 49', c: '#FFFFFF', w: 5 }])],
    ['percik', 'Percikan', 'Bersama lambang centang dan target tercapai', 'Terpental lalu turun, 0,8 detik', 'halus', 'keyframeAnimator, enam kapsul', () => LB.percik([[20, 34, 8, 16, -20, '#D62A6F'], [176, 40, 8, 16, 25, '#FFB6D0'], [36, 82, 9, 9, 0, '#5C4A53'], [164, 88, 9, 9, 0, '#D62A6F'], [58, 12, 7, 7, 0, '#FFB6D0'], [140, 10, 8, 14, -35, '#5C4A53']].map(([x, y, w, h, r, c]) => ({ x, y, w, h, r, c })), 98, 60)],
    ['denyut-sendi', 'Denyut titik sendi', 'Selama gambar bahu tampil', 'Berulang tiap 2 detik', 'halus', 'phaseAnimator pada dua lingkaran', () => LB.denyut(48, 48, 40, '#D62A6F'), true],
    ['busur-gerakan', 'Busur gerakan', 'Detail set dan Detail acuan dibuka', 'Garis kecil muncul berurutan, 0,9 detik', 'halus', 'trim per garis, jeda 0,03 detik', L => LB.gambar(ambil(L, 'p-detail-set', 'Busur gerakan').map(j => ({ ...j, c: '#D62A6F' })), { pecah: true, satu: 1.6, lama: 12 })],
    ['kirim-ke-jam', 'Kirim ke jam', 'iPhone menyerahkan langkah ke jam', 'Empat lipatan menyusuri lengkung, 1,2 detik', 'rata', 'keyframeAnimator di iPhone, muncul biasa di jam', () => LB.kirim(240, 120)],
    ['getar-jam', 'Getaran jam', 'Target tercapai', 'Dua gelombang, 0,9 detik', 'rata', 'Di jam asli cukup getarannya, garis ini hanya untuk prototipe', () => LB.getar(300, 272)],
    ['sensor-gerak', 'Gelombang sensor', 'Layar izin sensor dan sensor tidak ada', 'Berulang tiap 1,5 detik', 'rata', 'trim dengan repeatForever', L => LB.sensor(ambil(L, 'j-izin-sensor', 'ikon/sensor').map(j => ({ ...j, c: '#D62A6F' }))), true],
    ...['hariini', 'riwayat', 'acuan'].map((n, i) => ['tab-' + n, 'Ikon tab ' + ['Hari ini', 'Riwayat', 'Acuan'][i], 'Tab dipilih', 'Ikon tergambar ulang, 0,5 detik', 'halus', 'Tidak ada tab di jam', L => LB.gambar(ambil(L, 'p-hari-ini', 'ikon/' + n).map(j => ({ ...j, c: '#D62A6F' })), { satu: 6, lama: 24 })]),
  ].map(([id, nama, pemicu, lama, kurva, jam, data, loop]) => ({ id, nama, pemicu, lama, kurva, jam, data, loop: !!loop }));
  const antarmuka = [
    ['Maju ke layar berikutnya', 'Tombol utama', 'Layar baru masuk dari kanan, yang lama bergeser 28% ke kiri', '0,46 detik', 'halus', 'NavigationStack'],
    ['Kembali', 'Tombol kembali, Batal', 'Arah kebalikannya', '0,38 detik', 'halus', 'NavigationStack'],
    ['Pindah tab', 'Bilah tab', 'Pil geser ke tab baru, isi berganti di tempat', '0,46 detik', 'pegas', 'matchedGeometryEffect'],
    ['Lembar konfirmasi', 'Hapus, Ganti, Koreksi', 'Latar meredup 0,28 detik, lembar naik', '0,56 detik', 'halus', '.sheet dengan presentationDetents'],
    ['Pindah perangkat', 'Lanjut di jam, Selesai di jam', 'Perangkat tujuan menyala, lipatan berpindah di antaranya', '1,2 detik', 'rata', 'Tidak ada: tiap perangkat hanya menampilkan layarnya'],
    ['Tekan tombol', 'Jari menyentuh', 'Mengecil ke 95%, kembali saat dilepas', '0,12 lalu 0,3 detik', 'pegas', 'ButtonStyle dengan isPressed'],
    ['Baris judul', 'Layar dibuka', 'Tiap baris naik 16 pt, jeda 0,04 detik', '0,48 detik', 'halus', 'offset dan opacity, delay per baris'],
    ['Kartu dan daftar', 'Layar dibuka', 'Naik 22 pt berurutan', '0,48 detik', 'halus', 'delay per indeks'],
    ['Angka', 'Repetisi bertambah, tombol tambah atau kurang', 'Berganti lalu membal dari 116%', '0,26 detik', 'pegas', 'contentTransition(.numericText())'],
    ['Otot menyala', 'Gambar bahu tampil', 'Otot yang bekerja memerah, lalu berdenyut pelan', '0,7 detik, lalu tiap 2,6 detik', 'rata', 'Dua gambar bertumpuk, opacity'],
    ['Cahaya latar', 'Layar bergambar', 'Membesar 9% dan kembali', 'Tiap 7 detik', 'rata', 'Diam di jam, untuk menghemat baterai'],
    ['Pilih latihan', 'Kartu disentuh', 'Tanda centang membal masuk atau mengecil keluar', '0,3 detik', 'pegas', 'Tidak dipakai di jam'],
  ].map(([nama, pemicu, gerak, lama, kurva, swift]) => ({ nama, pemicu, gerak, lama, kurva, swift }));
  return { lottie, antarmuka, ambil };
})();
