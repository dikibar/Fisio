// Mesin gerak: memasang satu layar Figma (SVG) ke perangkat, lalu menghidupkan tiap lapisannya.
// Elemen utama diputar dengan Lottie. Masuk, tekan, dan perpindahan layar memakai Web Animations.
(() => {
const LB = globalThis.LottieBangun, NS = 'http://www.w3.org/2000/svg';
const KURVA = { halus: 'cubic-bezier(.22,1,.36,1)', pegas: 'cubic-bezier(.34,1.56,.64,1)', keluar: 'cubic-bezier(.55,0,1,.45)', rata: 'cubic-bezier(.45,0,.55,1)' };
const atur = { laju: 1, diam: false };
const angka = (e, k) => +e.getAttribute(k);
const nama = e => e.getAttribute?.('data-n') || '';
const jeda = ms => new Promise(r => setTimeout(r, ms / atur.laju));

const main = (hidup, el, bingkai, o) => {
  if (atur.diam) return null;
  const a = el.animate(bingkai, { fill: 'backwards', easing: KURVA.halus, duration: 480, ...o });
  a.playbackRate = atur.laju; hidup.waapi.push(a); return a;
};
const kabur = el => getComputedStyle(el).opacity;
const naik = (h, el, delay, y = 16, o = {}) => main(h, el, [{ opacity: 0, translate: `0 ${y}px` }, { opacity: kabur(el), translate: '0 0' }], { delay, ...o });
const muncul = (h, el, delay, dari = .6, o = {}) => main(h, el, [{ opacity: 0, scale: dari }, { opacity: kabur(el), scale: 1 }], { delay, easing: KURVA.pegas, ...o });

// Lottie dipasang sebagai <svg> bersarang di posisi lapisan aslinya, sehingga urutan lapisan tidak berubah.
const pasang = (h, ganti, kotak, data, { delay = 0, loop = false, tiap, selesai } = {}) => {
  const g = document.createElementNS(NS, 'g'); g.setAttribute('data-lottie', data.nm);
  const o = ganti.getAttribute?.('opacity'); if (o) g.setAttribute('opacity', o);
  ganti.replaceWith(g);
  const a = lottie.loadAnimation({ container: g, renderer: 'svg', loop, autoplay: false, animationData: data, rendererSettings: { progressiveLoad: false } });
  const s = g.firstElementChild;
  for (const [k, v] of Object.entries({ x: kotak.x, y: kotak.y, width: data.w, height: data.h })) s.setAttribute(k, v);
  s.style.cssText = `width:${data.w}px;height:${data.h}px;overflow:visible`;
  a.setSpeed(atur.laju); h.lottie.push(a);
  if (tiap) a.addEventListener('enterFrame', () => tiap(a.currentFrame));
  if (selesai) a.addEventListener('complete', selesai);
  const akhir = () => { a.goToAndStop(loop ? Math.round(data.op * .5) : data.op - 1, true); tiap?.(data.op); };
  if (atur.diam) { akhir(); if (selesai) h.waktu.push(setTimeout(selesai, 1400)); }
  else { a.goToAndStop(0, true); h.waktu.push(setTimeout(() => a.play(), delay / atur.laju)); }
  return { a, g, data };
};
const goresan = el => [...(el.matches('path') ? [el] : el.querySelectorAll('path'))].filter(p => p.getAttribute('stroke')).map(p => ({ d: p.getAttribute('d'), c: p.getAttribute('stroke'), w: +p.getAttribute('stroke-width') || 1 }));

const latar = svg => { const l = svg.querySelector('[data-n="Layar"]'); return l; };
const isiLayar = l => { while (l.children.length === 1 && l.firstElementChild.tagName === 'g') l = l.firstElementChild; return l; };

// Judul beberapa baris dipecah supaya tiap baris bisa masuk bergantian.
const pecahBaris = svg => svg.querySelectorAll('text').forEach(t => {
  const b = [...t.children]; if (b.length < 2) return;
  b.slice(1).reverse().forEach(s => { const c = t.cloneNode(false); c.append(s); t.after(c); });
});

// Angka yang berubah tetap di tengah.
const tulisAngka = (h, t, n, hentak = true) => {
  const s = t.firstElementChild; if (s.textContent === String(n)) return;
  s.textContent = n;
  if (hentak) main(h, t, [{ scale: 1.16 }, { scale: 1 }], { duration: 260, easing: KURVA.pegas, fill: 'none' });
};
const ketengah = t => { const b = t.getBBox(), s = t.firstElementChild; s.setAttribute('x', b.x + b.width / 2); s.setAttribute('text-anchor', 'middle'); };

// Memasang isi satu layar. pilih: {tanpaDasar, tabLama, hidup}
const hidupkan = (h, svg, id, pilih = {}) => {
  const cfg = pilih.hidup || {}, L = isiLayar(latar(svg)), jam = id[0] === 'j';
  pecahBaris(svg);
  const teksAngka = [...L.children].filter(e => e.tagName === 'text' && /^\d+$/.test(e.textContent)).sort((a, b) => angka(b, 'font-size') - angka(a, 'font-size'))[0];
  let siap; const usai = new Promise(r => siap = r); let adaUtama = false;
  const lapisan = [...L.children].slice(1), redup = lapisan.findIndex(e => nama(e) === 'Peredup');
  const dasar = pilih.tanpaDasar && redup >= 0 ? new Set(lapisan.slice(0, redup)) : new Set();
  let n = 0, puncak = 0; const urut = () => 60 + Math.min(n++, 14) * 42;
  const sumbu = svg.viewBox.baseVal;

  // Lama hitungan utama, supaya perayaan tidak mendahului angka terakhir.
  const utama = L.querySelector(':scope > [data-n="Ruas tambahan"]') || L.querySelector(':scope > [data-n="Pita repetisi"], :scope > [data-n="Cincin repetisi"]');
  if (cfg.puncak && utama) { const banyak = cfg.angka[1] - cfg.angka[0]; puncak = 300 + (banyak * cfg.satu + 20) / 60 * 1000; }

  const hitung = data => f => { if (!cfg.angka || !teksAngka) return; const k = data.markers.filter(m => m.tm <= f).length; tulisAngka(h, teksAngka, Math.min(cfg.angka[0] + k, cfg.angka[1])); };
  if (teksAngka && jam) ketengah(teksAngka);
  if (cfg.angka && teksAngka && !atur.diam) tulisAngka(h, teksAngka, cfg.angka[0], false);

  const lottieUntuk = (el, d) => {
    const nm = nama(el), diDasar = dasar.has(el);
    const ops = { delay: diDasar ? 0 : d };
    if (nm === 'Pita repetisi' && el.dataset.pita) {
      const o = JSON.parse(el.dataset.pita), ini = el === utama && (cfg.satu || cfg.angka);
      const isi = o.v.filter(Boolean).length, dari = ini ? cfg.dari || 0 : 0;
      const data = LB.pita(o, { dari: diDasar ? isi : dari, satu: ini ? cfg.satu : 5, mulai: ini ? 16 : 6, penuh: ini && cfg.penuh });
      const x0 = Math.min(o.x, ...o.e.map(e => e[0])) - 2, y0 = o.b - o.H - o.H * .3 - 4;
      if (ini) adaUtama = true;
      const p = pasang(h, el, { x: x0, y: y0 }, data, { ...ops, delay: ini ? 200 : d, tiap: ini ? hitung(data) : null, selesai: ini ? siap : null }); h.pita = { g: p.g, o, x: x0, y: y0 }; return true;
    }
    if ((nm === 'Cincin repetisi' || nm === 'Ruas tambahan') && !cfg.mundur) {
      const js = goresan(el); if (!js.length) return false;
      const ini = el === utama && !!cfg.angka;
      const data = LB.cincin(js, { dari: ini ? cfg.dari || 0 : cfg.angka ? js.length : 0, satu: ini ? cfg.satu : 4, mulai: ini ? 16 : 4, rayakan: cfg.rayakan });
      if (ini) adaUtama = true;
      pasang(h, el, LB.kotakJalur(js, 26), data, { ...ops, delay: ini ? 200 : d, tiap: ini ? hitung(data) : null, selesai: ini ? siap : null }); return true;
    }
    if (nm === 'Busur gerakan' || nm === 'Garis penunjuk') {
      const js = goresan(el); if (!js.length) return false;
      const busur = nm === 'Busur gerakan', data = LB.gambar(js, busur ? { pecah: true, satu: 1.6, lama: 12 } : { lama: 30 });
      pasang(h, el, LB.kotakJalur(js, 6), data, { ...ops, delay: diDasar ? 0 : (cfg.puncak ? puncak : d + 260) }); return true;
    }
    if (nm.startsWith('ikon/')) {
      const js = goresan(el); if (!js.length) return false;
      const sensor = nm === 'ikon/sensor', data = sensor ? LB.sensor(js) : LB.gambar(js, { satu: 6, lama: 24 });
      pasang(h, el, LB.kotakJalur(js, 6), data, { ...ops, loop: sensor && !diDasar }); return true;
    }
    return false;
  };

  const isian = (g, d) => { // elemen di dalam kartu, tombol, dan lembar
    let i = 0;
    for (const e of [...g.children]) {
      if (nama(e) && lottieUntuk(e, d + 120 + i * 50)) { i++; continue; }
      if (e.tagName === 'text') naik(h, e, d + 90 + i++ * 45, 8, { duration: 380 });
      else if (e.tagName === 'g') { if (/^(Gambar|Anatomi)/.test(nama(e))) otot(e, d); else if (/^(Tombol|Label|Ubah|Dipilih|Tanda)/.test(nama(e))) muncul(h, e, d + 120 + i++ * 45, .7); isian(e, d + i * 20); }
      else if (e.dataset.l === 'otot') otot(e, d);
    }
  };
  // Otot yang bekerja menyala setelah gambarnya masuk, lalu berdenyut pelan.
  const otot = (e, d) => { for (const o of e.dataset.l === 'otot' ? [e] : e.querySelectorAll('[data-l="otot"]')) {
    if (o.dataset.nyala) continue; o.dataset.nyala = 1;
    main(h, o, [{ opacity: 0 }, { opacity: 1 }], { delay: d + 260, duration: 700 });
    main(h, o, [{ opacity: 1 }, { opacity: .55 }, { opacity: 1 }], { delay: d + 1700, duration: 2600, iterations: Infinity, easing: KURVA.rata, fill: 'none' });
  } };

  const percikan = lapisan.filter(e => nama(e) === 'Percik');
  if (percikan.length) {
    const l = L.querySelector('[data-n="Lambang"] rect'), b = percikan.map(e => ({ x: angka(e, 'x') + angka(e, 'width') / 2, y: angka(e, 'y') + angka(e, 'height') / 2, w: angka(e, 'width'), h: angka(e, 'height'), r: +(/rotate\(([-\d.]+)/.exec(e.getAttribute('transform') || '')?.[1] || 0), c: e.getAttribute('fill') }));
    // Keping yang diputar di Figma berputar pada pojok kirinya.
    b.forEach(p => { const a = p.r * Math.PI / 180, dx = p.w / 2, dy = p.h / 2; p.x += -dx + dx * Math.cos(a) - dy * Math.sin(a); p.y += -dy + dx * Math.sin(a) + dy * Math.cos(a); });
    const [cx, cy] = l ? [angka(l, 'x') + angka(l, 'width') / 2, angka(l, 'y') + angka(l, 'height') / 2] : [sumbu.x + sumbu.width / 2, sumbu.y + sumbu.height / 2];
    percikan.slice(1).forEach(e => e.remove());
    const X = b.map(p => p.x), Y = b.map(p => p.y);
    pasang(h, percikan[0], { x: Math.min(cx, ...X) - 24, y: Math.min(cy, ...Y) - 24 }, LB.percik(b, cx, cy), { delay: cfg.puncak ? puncak : 260 });
  }

  for (const el of lapisan) {
    if (!el.isConnected || nama(el) === 'Percik') continue;
    const nm = nama(el), ini = dasar.has(el);
    if (nm === 'Pulau' || nm === 'Bilah beranda' || (el.tagName === 'text' && /^\d\d\.\d\d$/.test(el.textContent))) continue;
    if (/^Cahaya/.test(nm)) { if (!ini) main(h, el, [{ scale: .7, opacity: 0 }, { scale: 1, opacity: 1 }], { duration: 900 });
      main(h, el, [{ scale: 1 }, { scale: 1.09 }, { scale: 1 }], { delay: 900, duration: 7000, iterations: Infinity, easing: KURVA.rata, fill: 'none' }); continue; }
    if (/^Denyut/.test(nm)) { if (nm === 'Denyut luar') { const [x, y, r] = ['cx', 'cy', 'r'].map(k => angka(el, k)); pasang(h, el, { x: x - r - 4, y: y - r - 4 }, LB.denyut(x, y, r, '#FFFFFF'), { loop: !ini, delay: ini ? 0 : 300 }); } else el.remove(); continue; }
    if (nm && lottieUntuk(el, ini ? 0 : cfg.puncak && nm.startsWith('ikon') ? puncak : urut())) continue;
    if (ini) { isianDiam(el); continue; }
    if (/^(Anatomi|Gambar)/.test(nm) && nm !== 'Gambar jam') { if (el.dataset.l === 'otot') { naik(h, el, 40, 34, { duration: 820 }); otot(el, 40); } else naik(h, el, 40, 34, { duration: 820 }); if (el.tagName === 'g') otot(el, 40); continue; }
    if (nm === 'Peredup') { main(h, el, [{ opacity: 0 }, { opacity: kabur(el) }], { duration: 280, easing: 'linear' }); continue; }
    if (nm.startsWith('Lembar')) { main(h, el, [{ translate: '0 46%' }, { translate: '0 0' }], { duration: 560 }); if (nm !== 'Lembar') isian(el, 120); continue; }
    if (nm === 'Hitung mundur') continue;
    if (nm === 'Tab') { if (pilih.tabLama) geserTab(el, pilih.tabLama); else { naik(h, el, 160, 40); isian(el, 200); } continue; }
    if (nm === 'Lambang') { const r = el.querySelector('rect'), js = goresan(el);
      if (r && js.length && angka(r, 'rx') >= angka(r, 'width') / 2 - 1 && !el.querySelector('[data-n="ikon/sensor"]')) { const R = angka(r, 'width') / 2, x = angka(r, 'x') + R, y = angka(r, 'y') + R; if (/^#|white|black/.test(r.getAttribute('fill'))) { pasang(h, el, { x: x - R * 1.3, y: y - R * 1.3 }, LB.lambang(x, y, R, r.getAttribute('fill'), js), { delay: cfg.puncak ? puncak : 80 }); continue; } }
      muncul(h, el, 80, .3); isian(el, 120); continue; }
    const d = cfg.puncak && el !== teksAngka && !/dari 3$|^Merekam$/.test(el.textContent) ? puncak + (n++ % 5) * 60 : urut();
    if (el.tagName === 'text') { if (el !== teksAngka || !cfg.angka) naik(h, el, d); continue; }
    if (/^(Label|Titik|Tanda|Tombol kembali|Tombol hapus|Tombol atur)/.test(nm)) muncul(h, el, d + 120, .4); else naik(h, el, d, 22);
    if (el.tagName === 'g') isian(el, d);
  }
  function isianDiam(g) { if (g.tagName !== 'g') return; g.querySelectorAll('[data-pita]').forEach(e => lottieUntuk(e, 0)); }
  // Pita di dalam kelompok yang tidak tersentuh aturan di atas.
  svg.querySelectorAll('[data-pita]').forEach(e => { const o = JSON.parse(e.dataset.pita); pasang(h, e, { x: Math.min(o.x, ...o.e.map(q => q[0])) - 2, y: o.b - o.H * 1.3 - 4 }, LB.pita(o, { satu: 5 }), { delay: 300 }); });

  function geserTab(tab, lama) {
    const g = [...tab.children].filter(e => e.tagName === 'g'), aktif = g.find(e => e.firstElementChild?.tagName === 'rect'), dari = g.find(e => nama(e) === lama);
    if (!aktif || !dari || aktif === dari) return;
    const pil = aktif.firstElementChild, jarak = dari.getBBox().x + dari.getBBox().width / 2 - (angka(pil, 'x') + angka(pil, 'width') / 2);
    main(h, pil, [{ translate: `${jarak}px 0` }, { translate: '0 0' }], { duration: 460, easing: KURVA.pegas });
    main(h, aktif.querySelector('text'), [{ opacity: 0 }, { opacity: 1 }], { delay: 140, duration: 240 });
    const ik = [...aktif.children].find(e => nama(e).startsWith('ikon/')); if (ik) lottieUntuk(ik, 180);
  }

  if (cfg.mundur) {
    adaUtama = true;
    const g = L.querySelector('[data-n="Cincin repetisi"]'), hm = L.querySelector('[data-n="Hitung mundur"]'), r = hm.querySelector('rect'), t = hm.querySelector('text'), js = goresan(g);
    const R = angka(r, 'width') / 2; ketengah(t); r.remove(); g.after(hm);
    pasang(h, g, LB.kotakJalur(js, 14), LB.mundur(js, angka(r, 'x') + R, angka(r, 'y') + R, R), { delay: 200, selesai: siap, tiap: f => { if (!atur.diam) tulisAngka(h, t, Math.max(1, 3 - Math.floor(f / 60))); } });
  }
  if (!cfg.angka && !cfg.mundur) for (const t of L.querySelectorAll(':scope > text')) {
    if (!/^\d+$/.test(t.textContent) || angka(t, 'font-size') < 40 || id.includes('koreksi') || atur.diam) continue;
    const akhir = +t.textContent; for (let i = 0; i <= 12; i++) h.waktu.push(setTimeout(() => tulisAngka(h, t, Math.round(akhir * (1 - (1 - i / 12) ** 3)), i === 12), (120 + i * 45) / atur.laju));
  }
  if (!adaUtama) siap();
  return usai;
};

// Set atau rekaman dihapus: lipatannya rebah satu per satu dari kanan.
const rebah = h => new Promise(r => { if (atur.diam || !h.pita) return r(); const { g, o, x, y } = h.pita; h.pita = null; pasang(h, g, { x, y }, LB.pita(o, { jatuh: true, satu: 2, mulai: 0 }), { selesai: r }); });
const hidupBaru = () => ({ waapi: [], lottie: [], waktu: [] });
const matikan = h => { h.waktu.forEach(clearTimeout); h.waapi.forEach(a => a.cancel()); h.lottie.forEach(a => a.destroy()); };
const lajukan = h => { h.waapi.forEach(a => a.playbackRate = atur.laju); h.lottie.forEach(a => a.setSpeed(atur.laju)); };

globalThis.Gerak = { atur, rebah, KURVA, hidupkan, hidupBaru, matikan, lajukan, pasang, main, jeda, nama, latar, isiLayar, tulisAngka, ketengah, goresan };
})();
