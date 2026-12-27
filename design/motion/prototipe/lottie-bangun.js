// Pembangun animasi Lottie. Dipakai langsung oleh prototipe dan oleh ekspor.mjs (menjadi file .json).
// Semua ukuran memakai koordinat layar di Figma; `kotak` memotong kanvas di sekitar elemen.
(() => {
const FPS = 60;
const rgb = h => { h = ({ white: '#FFFFFF', black: '#000000' })[h] || h; return [1, 3, 5].map(i => +(parseInt(h.slice(i, i + 2), 16) / 255).toFixed(4)); };
const tetap = k => ({ a: 0, k });
const EASE = { halus: [.22, 1, .36, 1], pegas: [.34, 1.56, .64, 1], rata: [.45, 0, .55, 1], jatuh: [.55, 0, 1, .45], lurus: [.5, .5, .5, .5] };
// kunci([[frame, nilai, easing menuju kunci berikutnya], ...])
const kunci = a => ({ a: 1, k: a.map(([t, s, e = 'halus'], i) => {
  const o = { t, s: [].concat(s) };
  if (i < a.length - 1) { const b = EASE[e]; o.o = { x: [b[0]], y: [b[1]] }; o.i = { x: [b[2]], y: [b[3]] }; }
  return o;
}) });

// path SVG menjadi bentuk Lottie
const bentuk = d => {
  const out = []; let s, x = 0, y = 0;
  const titik = (vx, vy) => { s.v.push([vx, vy]); s.i.push([0, 0]); s.o.push([0, 0]); x = vx; y = vy; };
  for (const [, c, isi] of d.matchAll(/([MLHVCZ])([^MLHVCZ]*)/g)) {
    const n = (isi.match(/-?\d*\.?\d+(?:e-?\d+)?/g) || []).map(Number);
    if (c === 'M') { s = { c: false, v: [], i: [], o: [] }; out.push(s); titik(n[0], n[1]); for (let k = 2; k < n.length; k += 2) titik(n[k], n[k + 1]); }
    else if (c === 'L') for (let k = 0; k < n.length; k += 2) titik(n[k], n[k + 1]);
    else if (c === 'H') n.forEach(v => titik(v, y));
    else if (c === 'V') n.forEach(v => titik(x, v));
    else if (c === 'C') for (let k = 0; k < n.length; k += 6) {
      s.o[s.o.length - 1] = [n[k] - x, n[k + 1] - y]; const px = n[k + 4], py = n[k + 5];
      titik(px, py); s.i[s.i.length - 1] = [n[k + 2] - px, n[k + 3] - py];
    }
    else if (c === 'Z') s.c = true;
  }
  return out;
};
const jalur = d => bentuk(d).map(k => ({ ty: 'sh', ks: tetap(k) }));
const garis = (c, w) => ({ ty: 'st', c: tetap(rgb(c)), o: tetap(100), w: tetap(w), lc: 2, lj: 2 });
const isi = c => ({ ty: 'fl', c: tetap(rgb(c)), o: tetap(100), r: 1 });
const gradasi = (ty, c, y1, y2, w) => ({ ty, o: tetap(100), r: 1, t: 1, s: tetap([0, y1]), e: tetap([0, y2]), ...(w ? { w: tetap(w), lc: 2, lj: 2 } : {}),
  g: { p: 3, k: tetap([0, ...rgb(c[0]), .55, ...rgb(c[1]), 1, ...rgb(c[2])]) } });
const potong = (e, s = tetap(0)) => ({ ty: 'tm', s, e, o: tetap(0), m: 1 });
const ubah = ({ p = [0, 0], a = [0, 0], s = [100, 100], r = 0, o = 100 } = {}) => { const v = z => z && z.k !== undefined ? z : tetap(z); return { ty: 'tr', p: v(p), a: v(a), s: v(s), r: v(r), o: v(o) }; };
const grup = (nm, it, t) => ({ ty: 'gr', nm, it: [...it, ubah(t)] });
const lapis = (nm, shapes, op, t = {}) => { const { ty, ...ks } = ubah(t); return { ty: 4, nm, ip: 0, op, st: 0, ks: { ...ks, p: ks.p, a: ks.a }, shapes }; };

// kotak: {x,y,w,h}. Lapisan diberikan dari bawah ke atas.
const komposisi = (nm, kotak, op, lapisan, penanda = []) => {
  const layers = lapisan.reverse().map((l, i) => {
    l.ind = i + 1; const p = l.ks.p, geser = v => [v[0] - kotak.x, v[1] - kotak.y];
    l.ks.p = p.a ? { a: 1, k: p.k.map(k => ({ ...k, s: geser(k.s) })) } : tetap(geser(p.k)); return l;
  });
  return { v: '5.9.0', fr: FPS, ip: 0, op, w: Math.ceil(kotak.w), h: Math.ceil(kotak.h), nm, ddd: 0, assets: [], layers, markers: penanda.map(([tm, cm]) => ({ tm, cm, dr: 0 })) };
};
const pusatJalur = d => { const v = bentuk(d).flatMap(b => b.v), X = v.map(p => p[0]), Y = v.map(p => p[1]); return [Math.min(...X), Math.min(...Y), Math.max(...X), Math.max(...Y)]; };
const kotakJalur = (js, m = 8) => { const b = js.map(j => pusatJalur(j.d)); const x = Math.min(...b.map(v => v[0])) - m, y = Math.min(...b.map(v => v[1])) - m; return { x, y, w: Math.max(...b.map(v => v[2])) + m - x, h: Math.max(...b.map(v => v[3])) + m - y }; };

const WARNA = { k: [['#EE5C97', '#D62A6F', '#B51C59'], ['#F48DB4', '#FFB6D0', '#FFC9DC']], g: [['#5A4250', '#38232E', '#24131C'], ['#7D6874', '#A08B97', '#B9A8B1']] };

// Pita lipat: satu lipatan = satu repetisi.
// dari: lipatan yang sudah ada sejak awal. satu: jeda antar lipatan (frame). penuh: isi semua lipatan. jatuh: lipatan rebah dan hilang.
const pita = (o, { dari = 0, satu = 4, mulai = 4, penuh = false, jatuh = false } = {}) => {
  const n = o.v.length, t = o.p / 2, bawah = o.b, atas = o.b - o.H, L = [], tanda = []; let op = 0;
  const depan = (x, h) => `M${x} ${bawah}H${x + t}L${x + 2 * t} ${h}H${x + t}Z`, blk = (x, h) => `M${x + t} ${h}H${x + 2 * t}L${x + 3 * t} ${bawah}H${x + 2 * t}Z`;
  const v = o.v.map(z => z || (penuh ? [1, 'k'] : null));
  const pucat = [], blkg = [], dpn = [];
  v.forEach((z, i) => {
    const x = o.x + i * o.p;
    if (!z || i >= dari || z[1] === 'g') pucat.push(grup('Pucat ' + (i + 1), [...jalur(depan(x, atas)), isi('#FFD3E2'), garis('#FFD3E2', o.r)]), grup('Pucat belakang ' + (i + 1), [...jalur(blk(x, atas)), isi('#FFE8F0'), garis('#FFE8F0', o.r)]));
    if (!z) return;
    const h = bawah - (bawah - atas) * z[0], [cd, cb] = WARNA[z[1]], f = jatuh ? mulai + (n - 1 - i) * satu : mulai + Math.max(0, i - dari) * satu, diam = i < dari && !jatuh;
    const puncak = Math.min(1.28, .92 / z[0]) * 100; // repetisi pendek naik dulu, lalu turun ke tingginya
    const skala = d => diam ? [100, 100] : jatuh ? kunci([[f, [100, 100], 'jatuh'], [f + 16, [100, 0]]])
      : z[1] === 'g' ? kunci([[f + d, [100, 0]], [f + d + 12, [100, puncak], 'rata'], [f + d + 30, [100, 100]]]) : kunci([[f + d, [100, 0], 'pegas'], [f + d + 18, [100, 100]]]);
    const lihat = d => diam || jatuh ? 100 : kunci([[f + d, 0, 'lurus'], [f + d + 1, 100]]);
    blkg.push(grup('Belakang ' + (i + 1), [...jalur(blk(x, h)), gradasi('gf', cb, atas, bawah), gradasi('gs', cb, atas, bawah, o.r)], { a: [x, bawah], p: [x, bawah], s: skala(5), o: lihat(5) }));
    dpn.push(grup('Lipatan ' + (i + 1), [...jalur(depan(x, h)), gradasi('gf', cd, atas, bawah), gradasi('gs', cd, atas, bawah, o.r)], { a: [x, bawah], p: [x, bawah], s: skala(0), o: lihat(0) }));
    if (!diam) { tanda.push([f, 'repetisi ' + (i + 1)]); op = Math.max(op, f + 42); }
  });
  op = Math.max(op, 40);
  const ek = (o.e || []).filter(e => e[3]).map(e => grup('Ekor', [...jalur(`M${e[0]} ${e[2]}H${e[1]}`), { ...garis(e[3], e[4]), lc: 1 }]));
  if (ek.length) L.push(lapis('Ekor', ek, op));
  if (pucat.length) L.push(lapis('Lipatan kosong', pucat, op, jatuh ? { o: kunci([[op - 16, 100], [op - 1, 0]]) } : {}));
  L.push(lapis('Sisi belakang', blkg.reverse(), op), lapis('Sisi depan', dpn.reverse(), op));
  const m = o.p + 6, x0 = Math.min(o.x, ...(o.e || []).map(e => e[0])) - 2, x1 = Math.max(o.x + (n + .5) * o.p, ...(o.e || []).map(e => e[1])) + 2;
  return komposisi('pita', { x: x0, y: atas - o.H * .3 - 4, w: x1 - x0, h: o.H * 1.3 + 12 }, op, L, tanda);
};

// Cincin repetisi: tiap ruas digambar saat repetisinya selesai.
const cincin = (ruas, { dari = 0, satu = 4, mulai = 4, rayakan = false } = {}) => {
  const pucatkah = c => /^#(FFD3E2|FFE8F0|FFB6D0|3D2A33|EBDDE3)/i.test(c), L = [], tanda = [], k = kotakJalur(ruas, 26), cx = k.x + k.w / 2, cy = k.y + k.h / 2;
  const aktif = ruas.filter(r => !pucatkah(r.c)), op = mulai + Math.max(1, aktif.length - dari) * satu + (rayakan ? 60 : 34), akhir = mulai + (aktif.length - dari) * satu + 8;
  L.push(lapis('Jalur', ruas.map((r, i) => grup('Kosong ' + (i + 1), [...jalur(r.d), garis(r.c, r.w)], { o: pucatkah(r.c) ? 100 : 20 })), op));
  L.push(lapis('Repetisi', aktif.map((r, i) => { const f = mulai + (i - dari) * satu; if (i >= dari) tanda.push([f, 'repetisi ' + (i + 1)]);
    return grup('Ruas ' + (i + 1), [...jalur(r.d), potong(i < dari ? tetap(100) : kunci([[f, 0], [f + 14, 100]])), { ...garis(r.c, r.w), w: i < dari ? tetap(r.w) : kunci([[f, r.w * .3], [f + 9, r.w * 1.45], [f + 22, r.w]]) }], { o: i < dari ? 100 : kunci([[f, 0, 'lurus'], [f + 1, 100]]) }); }), op,
    rayakan ? { a: [cx, cy], p: [cx, cy], s: kunci([[akhir, [100, 100]], [akhir + 9, [108, 108], 'pegas'], [akhir + 30, [100, 100]]]) } : {}));
  return komposisi('cincin', k, op, L, tanda);
};

// Garis yang tergambar: ikon, busur gerakan, garis penunjuk.
const gambar = (js, { satu = 5, lama = 22, mulai = 2, pecah = false, ayun = null } = {}) => {
  const L = [], g = []; let i = 0;
  for (const j of js) for (const b of pecah ? bentuk(j.d) : [null]) {
    const f = mulai + i++ * satu, sh = b ? [{ ty: 'sh', ks: tetap(b) }] : jalur(j.d);
    g.push(grup('Garis ' + i, [...sh, potong(kunci([[f, 0], [f + lama, 100]])), garis(j.c, j.w)], { o: kunci([[f, 0, 'lurus'], [f + 1, 100]]) }));
  }
  const op = mulai + i * satu + lama + (ayun ? 40 : 6), k = kotakJalur(js, ayun ? 70 : 6);
  if (ayun) { const [x, y] = bentuk(js[0].d)[0].v[0]; L.push(lapis('Garis', g, op, { a: [x, y], p: [x, y], r: kunci([[mulai + lama - 6, ayun], [mulai + lama + 26, 0]]) })); }
  else L.push(lapis('Garis', g, op));
  return komposisi('garis', k, op, L);
};

// Lambang bulat dengan ikon di dalamnya.
const lambang = (x, y, r, latar, js) => {
  const f = 12, op = 60, k = { x: x - r * 1.3, y: y - r * 1.3, w: r * 2.6, h: r * 2.6 };
  return komposisi('lambang', k, op, [
    lapis('Bulatan', [grup('Bulat', [{ ty: 'el', p: tetap([0, 0]), s: tetap([r * 2, r * 2]) }, isi(latar)])], op, { p: [x, y], s: kunci([[0, [0, 0], 'pegas'], [24, [100, 100]]]) }),
    lapis('Ikon', js.map((j, i) => grup('Garis', [...jalur(j.d), potong(kunci([[f + i * 4, 0], [f + i * 4 + 20, 100]])), garis(j.c, j.w)], { o: kunci([[f + i * 4, 0, 'lurus'], [f + i * 4 + 1, 100]]) })), op)]);
};

// Percikan: b = [{x,y,w,h,r,c}] posisi akhir, terpental dari titik pusat.
const percik = (b, cx, cy) => {
  const op = 70, m = 24, xs = b.map(p => p.x), ys = b.map(p => p.y), k = { x: Math.min(cx, ...xs) - m, y: Math.min(cy, ...ys) - m }; k.w = Math.max(cx, ...xs) + m - k.x; k.h = Math.max(cy, ...ys) + m - k.y;
  return komposisi('percik', k, op, b.map((p, i) => { const f = 8 + i * 2; return lapis('Percik ' + (i + 1), [grup('Keping', [{ ty: 'rc', p: tetap([0, 0]), s: tetap([p.w, p.h]), r: tetap(Math.min(p.w, p.h) / 2) }, isi(p.c)])], op, {
    p: kunci([[f, [cx, cy]], [f + 20, [p.x + (p.x - cx) * .14, p.y + (p.y - cy) * .14 - 5], 'rata'], [f + 46, [p.x, p.y]]]), s: kunci([[f, [0, 0]], [f + 14, [100, 100]]]), r: kunci([[f, p.r - 220], [f + 46, p.r]]) }); }));
};

// Denyut titik sendi, berulang tanpa jeda.
const denyut = (x, y, r = 32, c = '#FFFFFF') => { const op = 120, k = { x: x - r - 4, y: y - r - 4, w: r * 2 + 8, h: r * 2 + 8 };
  const cincinnya = (nm, f) => lapis(nm, [grup('Bulat', [{ ty: 'el', p: tetap([0, 0]), s: tetap([r * 2, r * 2]) }, isi(c)])], op, { p: [x, y], s: kunci([[f, [40, 40], 'halus'], [f + 60, [100, 100]]]), o: kunci([[f, 0, 'lurus'], [f + 8, 55, 'lurus'], [f + 60, 0]]) });
  return komposisi('denyut', k, op, [cincinnya('Gelombang 1', 0), cincinnya('Gelombang 2', 60), lapis('Dasar', [grup('Bulat', [{ ty: 'el', p: tetap([0, 0]), s: tetap([r * 1.44, r * 1.44]) }, isi(c)])], op, { p: [x, y], o: 38 })]); };

// Hitung mundur 3 detik: satu ruas habis tiap detik. Angkanya teks biasa supaya bisa diterjemahkan.
const mundur = (ruas, cx, cy, r) => { const op = 180, k = kotakJalur(ruas, 14);
  return komposisi('hitung-mundur', k, op, [
    lapis('Jalur', ruas.map(s => grup('Kosong', [...jalur(s.d), garis('#FFE8F0', s.w)])), op),
    lapis('Detik', ruas.map((s, i) => grup('Detik ' + (3 - i), [...jalur(s.d), potong(tetap(100), kunci([[i * 60 + 6, 0, 'lurus'], [i * 60 + 58, 100]])), garis('#D62A6F', s.w)], { o: kunci([[i * 60 + 57, 100, 'lurus'], [i * 60 + 58, 0]]) })), op),
    lapis('Bulatan', [grup('Bulat', [{ ty: 'el', p: tetap([0, 0]), s: tetap([r * 2, r * 2]) }, isi('#D62A6F')])], op, { p: [cx, cy], s: kunci([0, 1, 2].flatMap(i => [[i * 60, [92, 92], 'pegas'], [i * 60 + 24, [100, 100], 'rata'], [i * 60 + 54, [100, 100], 'rata']]).concat([[179, [92, 92]]])) })],
    [[0, '3'], [60, '2'], [120, '1']]); };

// Rencana berpindah dari iPhone ke jam (atau sebaliknya): empat lipatan menyusuri lengkung.
const kirim = (w = 240, h = 120) => { const op = 84, y = h * .78, t = 9;
  const L = [lapis('Jejak', [grup('Lengkung', [...jalur(`M16 ${y}C${w * .3} ${h * .02} ${w * .7} ${h * .02} ${w - 16} ${y}`), potong(kunci([[0, 0], [40, 100]]), kunci([[34, 0], [80, 100]])), garis('#FFB6D0', 3)], {})], op)];
  for (let i = 0; i < 4; i++) { const f = 4 + i * 8, a = [16, y], b = [w - 16, y], g = lapis('Lipatan ' + (i + 1), [grup('Sisi', [...jalur(`M${-t} 12H0L${t} -12H0Z`), isi(i % 2 ? '#FFB6D0' : '#D62A6F'), garis(i % 2 ? '#FFB6D0' : '#D62A6F', 2)])], op, { s: kunci([[f, [0, 0], 'pegas'], [f + 14, [100, 100], 'rata'], [f + 34, [100, 100], 'jatuh'], [f + 46, [0, 0]]]), r: kunci([[f, -24, 'rata'], [f + 44, 24]]) });
    const q = kunci([[f, a, 'rata'], [f + 44, b]]); q.k[0].to = [w * .3 - 16, h * .02 - y]; q.k[0].ti = [-(w * .3 - 16), h * .02 - y]; g.ks.p = q; L.push(g); }
  const o = komposisi('kirim', { x: 0, y: 0, w, h }, op, L); return o; };

// Getaran jam: lengkung di kiri dan kanan bingkai.
const getar = (w = 300, h = 272) => { const op = 54, cy = h / 2, L = [];
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) { const x = w / 2 + s * (w / 2 - 36 + i * 13), t = 26 + i * 12, f = i * 5;
    L.push(lapis('Getar', [grup('Lengkung', [...jalur(`M${x} ${cy - t}C${x + s * 7} ${cy - t * .4} ${x + s * 7} ${cy + t * .4} ${x} ${cy + t}`), garis('#D62A6F', 4)])], op, { o: kunci([[f, 0, 'lurus'], [f + 6, 100 - i * 25, 'rata'], [f + 16, 20, 'rata'], [f + 24, 90 - i * 25, 'rata'], [f + 38, 0]]) })); }
  return komposisi('getar', { x: 0, y: 0, w, h }, op, L); };

// Gelombang sensor yang terus berjalan.
const sensor = (js, r) => { const op = 90, k = kotakJalur(js, 6);
  return komposisi('sensor', k, op, [lapis('Dasar', js.map(j => grup('Garis', [...jalur(j.d), garis(j.c, j.w)], { o: 22 })), op), lapis('Denyut', js.map(j => grup('Garis', [...jalur(j.d), potong(kunci([[0, 0, 'rata'], [48, 100, 'rata'], [89, 100]]), kunci([[24, 0, 'rata'], [78, 100, 'rata'], [89, 100]])), garis(j.c, j.w)])), op)]); };

globalThis.LottieBangun = { FPS, pita, cincin, gambar, lambang, percik, denyut, mundur, kirim, getar, sensor, kotakJalur };
})();
