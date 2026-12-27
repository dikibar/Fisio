{
const { atur, KURVA, hidupkan, hidupBaru, matikan, lajukan, main, rebah, nama, latar, isiLayar, tulisAngka } = Gerak;
const $ = s => document.querySelector(s), NS = 'http://www.w3.org/2000/svg';
const LAYAR = {}, JUDUL = {}, URUT = [];
const alat = { p: { el: $('#ponsel') }, j: { el: $('#jam') } };
const ingat = { ubah: false, rekam: false, ganti: false, set: 2 };
const keadaan = { id: null, tahan: false, giliran: 0, antar: null, getar: null };
const LABEL = { 'Tombol kembali': 'Kembali', 'Tombol hapus': 'Hapus', 'Tombol atur': 'Kelola data', 'Gambar jam': 'Lanjut di Apple Watch', Layar: 'Nyalakan layar' };
const tuju = ke => typeof ke === 'function' ? ke(ingat) : ke;
const kurangiSistem = matchMedia('(prefers-reduced-motion: reduce)');

// ---------- Mencari yang bisa disentuh ----------
const teks = el => [...el.querySelectorAll('text')].map(t => [...t.children].map(s => s.textContent.trim()).join(' ')).filter(Boolean).join(', ');
const kotak = el => { // kartu bergambar lebih besar dari tepinya, jadi pakai alas pertamanya
  let r = el; do r = [...r.children].find(e => e.tagName !== 'mask'); while (r?.tagName === 'g' && !r.dataset.n);
  if (r?.tagName === 'rect' && !r.dataset.l && +r.getAttribute('width') >= 30 && el.querySelectorAll('rect,g').length) return { x: +r.getAttribute('x'), y: +r.getAttribute('y'), w: +r.getAttribute('width'), h: +r.getAttribute('height') };
  const b = el.getBBox(); return { x: b.x, y: b.y, w: b.width, h: b.height };
};
const cariTombol = (svg, id) => {
  const L = isiLayar(latar(svg)), lapis = [...L.children], ada = [], redup = lapis.findIndex(e => nama(e) === 'Peredup');
  const semua = (redup < 0 ? [latar(svg), ...lapis] : lapis.slice(redup + 1)).flatMap((e, i) => i === 0 && redup < 0 ? [e] : [e, ...e.querySelectorAll('[data-n]')]).filter(e => e.tagName === 'g');
  for (const [k, ke] of Object.entries(Alur.tujuan[id] || {})) {
    let kena = semua.filter(e => { const n = nama(e); return k.endsWith('*') ? n.startsWith(k.slice(0, -1)) : n === k || (/^(Tombol|Label)/.test(n) && teks(e) === k); });
    kena = kena.filter(e => !kena.some(f => f !== e && f.contains(e)));
    if (!kena.length) console.error('Tombol tidak ditemukan:', id, k);
    kena.forEach(el => ada.push({ el, ke, label: LABEL[k] || teks(el) || k }));
  }
  if (redup < 0) { const tab = lapis.find(e => nama(e) === 'Tab'); if (tab) for (const e of tab.children) if (Alur.tab[nama(e)]) { const aktif = e.firstElementChild.tagName === 'rect'; ada.push({ el: e, ke: Alur.tab[nama(e)], label: nama(e), aktif, tab: true }); } }
  for (const el of semua) if (/^Tombol (kurang|tambah)$/.test(nama(el))) ada.push({ el, langkah: nama(el).endsWith('tambah') ? 1 : -1, label: nama(el).endsWith('tambah') ? 'Tambah' : 'Kurangi' });
  if (id === 'p-pilih-latihan') for (const el of semua) if (['Angkat depan', 'Rotasi luar', 'Tarikan trapezius'].includes(nama(el))) ada.push({ el, pilih: true, label: teks(el) });
  return ada;
};

// ---------- Interaksi di dalam layar ----------
const ubahAngka = (h, svg, t) => {
  const b = kotak(t.el), cy = b.y + b.h / 2;
  const s = [...svg.querySelectorAll('text')].filter(e => /^\d+$/.test(e.textContent) && +e.getAttribute('font-size') >= 30)
    .sort((p, q) => Math.abs(p.getBBox().y + p.getBBox().height / 2 - cy) - Math.abs(q.getBBox().y + q.getBBox().height / 2 - cy))[0];
  if (!s) return; const n = Math.min(30, Math.max(1, +s.textContent + t.langkah)); tulisAngka(h, s, n); return n;
};
const pilihKartu = (h, t, tombol) => {
  const tanda = t.el.querySelector('[data-n="Dipilih"]'), pakai = t.el.dataset.lepas === '1';
  t.el.dataset.lepas = pakai ? '0' : '1'; tombol.setAttribute('aria-pressed', pakai);
  tanda.style.opacity = pakai ? 1 : .18;
  main(h, tanda, [{ scale: pakai ? .4 : 1.15 }, { scale: 1 }], { duration: 300, easing: KURVA.pegas, fill: 'none' });
};
const tekan = (h, el, turun) => { if (atur.diam) return; el.style.transition = `scale ${turun ? 120 : 300}ms ${turun ? 'ease-out' : KURVA.pegas}`; el.style.scale = turun ? '.95' : '1'; };

// ---------- Memasang layar ----------
const buatLayar = id => {
  const d = LAYAR[id], w = document.createElement('div'); w.className = 'layar'; w.dataset.id = id; w.innerHTML = d.svg;
  const svg = w.firstElementChild, r = latar(svg).querySelector('rect');
  if (id[0] === 'j') svg.querySelectorAll('tspan').forEach(t => { if (t.textContent === 'Set 2 dari 3') t.textContent = `Set ${ingat.set} dari 3`; });
  svg.setAttribute('viewBox', ['x', 'y', 'width', 'height'].map(k => r.getAttribute(k)).join(' ')); svg.setAttribute('aria-hidden', 'true');
  svg.removeAttribute('width'); svg.removeAttribute('height');
  return { w, svg };
};
const pasangTombol = (w, svg, id, h) => {
  const v = svg.viewBox.baseVal, jam = id[0] === 'j', kaca = w.parentElement, min = 44 / (kaca.clientWidth / v.width || 1);
  const sr = document.createElement('p'); sr.className = 'sr'; sr.textContent = teks(svg); w.append(sr);
  const daftar = cariTombol(svg, id).map(t => ({ t, b: kotak(t.el) })).sort((p, q) => p.b.y - q.b.y || p.b.x - q.b.x);
  for (const { t, b } of daftar) {
    const e = document.createElement('button'); e.type = 'button'; e.className = 'titik'; e.setAttribute('aria-label', t.label);
    const bw = Math.max(b.w, Math.min(min, 64)), bh = Math.max(b.h, Math.min(min, 64)), x = b.x - (bw - b.w) / 2, y = b.y - (bh - b.h) / 2;
    e.style.cssText = `left:${(x - v.x) / v.width * 100}%;top:${(y - v.y) / v.height * 100}%;width:${bw / v.width * 100}%;height:${bh / v.height * 100}%`;
    if (t.aktif) e.setAttribute('aria-current', 'page');
    if (t.pilih) e.setAttribute('aria-pressed', 'true');
    e.addEventListener('pointerdown', () => tekan(h, t.el, true));
    for (const n of ['pointerup', 'pointerleave', 'pointercancel']) e.addEventListener(n, () => tekan(h, t.el, false));
    e.addEventListener('click', async () => {
      if (t.langkah) { const n = ubahAngka(h, svg, t); $('#judul').dataset.nilai = n; return; }
      if (t.pilih) return pilihKartu(h, t, e);
      const ke = tuju(t.ke); if (ke === id) return;
      const mundur = /^(Kembali|Batal|Nanti)/.test(t.label) || Alur.dasar[id] === ke;
      if (jam && /^(Hapus|Buang)$/.test(t.label)) { const g = keadaan.giliran; await rebah(h); if (g !== keadaan.giliran) return; }
      buka(ke, { arah: t.tab ? 'tab' : mundur ? 'mundur' : 'maju', fokus: e.matches(':focus-visible') });
    });
    w.append(e);
  }
};

const namaTab = w => { const t = w?.querySelector('[data-n="Tab"]'); if (!t) return null; const a = [...t.children].find(e => e.firstElementChild?.tagName === 'rect' && e.tagName === 'g'); return a ? nama(a) : null; };

function buka(id, { arah = 'maju', fokus = false, antar = true } = {}) {
  if (!LAYAR[id]) return;
  const giliran = ++keadaan.giliran, sebelum = keadaan.id, a = alat[id[0]], lama = a.kini, lintas = sebelum && sebelum[0] !== id[0];
  Alur.ingat(id, ingat, sebelum || ''); keadaan.id = id;
  const naikLembar = lama && Alur.dasar[id] && (Alur.dasar[id] === lama.id || lama.id === 'p-detail-set-mirip' && id !== 'p-ganti-acuan'), turunLembar = lama && Alur.dasar[lama.id] === id;
  for (const k of 'pj') { alat[k].el.classList.toggle('aktif', k === id[0]); alat[k].el.inert = k !== id[0]; }
  a.sisa?.();
  const h = hidupBaru(), { w, svg } = buatLayar(id), kaca = a.el.querySelector('.kaca');
  a.kini = { id, w, h };
  const tabLama = namaTab(lama?.w), diTempat = naikLembar || turunLembar || (tabLama && svg.querySelector('[data-n="Tab"]') && arah === 'tab') || lama?.id === id;
  if (turunLembar) kaca.prepend(w); else kaca.append(w);
  pasangTombol(w, svg, id, h);
  const cfg = Alur.hidup[id] || {};
  const usai = hidupkan(h, svg, id, { hidup: cfg, tanpaDasar: !!naikLembar, tabLama: diTempat && arah === 'tab' ? tabLama : null });

  if (lama) {
    lama.w.classList.add('pergi'); lama.w.inert = true;
    let sudah = false; const beres = () => { if (sudah) return; sudah = true; matikan(lama.h); lama.w.remove(); a.sisa = null; }; a.sisa = beres;
    if (atur.diam) beres();
    else {
      const tanda = arah === 'mundur' ? -1 : 1, o = { duration: arah === 'mundur' ? 380 : 460, easing: KURVA.halus };
      let akhir;
      if (turunLembar) { const l = lama.w.querySelector('[data-n^="Lembar "]'), p = lama.w.querySelector('[data-n="Peredup"]');
        if (l) main(lama.h, l, [{ translate: '0 0' }, { translate: '0 110%' }], { duration: 300, easing: KURVA.keluar, fill: 'forwards' });
        if (p) main(lama.h, p, [{ opacity: getComputedStyle(p).opacity }, { opacity: 0 }], { duration: 300, fill: 'forwards' });
        akhir = main(lama.h, lama.w, [{ opacity: 1 }, { opacity: 1, offset: .7 }, { opacity: 0 }], { duration: 320, easing: 'linear', fill: 'forwards' });
      } else if (diTempat) akhir = main(lama.h, lama.w, [{ opacity: 1 }, { opacity: 1 }], { duration: 40 });
      else {
        main(h, w, [{ translate: `${100 * tanda}% 0` }, { translate: '0 0' }], o);
        akhir = main(lama.h, lama.w, [{ translate: '0 0', filter: 'brightness(1)' }, { translate: `${-28 * tanda}% 0`, filter: 'brightness(.9)' }], { ...o, fill: 'forwards' });
      }
      akhir.finished.then(beres, () => {});
    }
  }

  // Berpindah dari iPhone ke jam, atau sebaliknya
  if (lintas && antar && !atur.diam) {
    keadaan.antar?.destroy(); const el = $('#antar'); el.style.scale = id[0] === 'p' ? '-1 1' : '1 1';
    keadaan.antar = lottie.loadAnimation({ container: el, renderer: 'svg', loop: false, autoplay: true, animationData: LottieBangun.kirim(240, 120) });
    keadaan.antar.setSpeed(atur.laju); keadaan.antar.addEventListener('complete', () => { keadaan.antar?.destroy(); keadaan.antar = null; });
  }
  usai.then(() => {
    if (giliran !== keadaan.giliran) return;
    if (cfg.getar && !atur.diam) {
      keadaan.getar?.destroy(); keadaan.getar = lottie.loadAnimation({ container: $('#getar'), renderer: 'svg', loop: false, autoplay: true, animationData: LottieBangun.getar(300, 272) }); keadaan.getar.setSpeed(atur.laju);
      main(h, a.el.querySelector('.bingkai'), [0, -4, 4, -3, 3, -1, 0].map(x => ({ translate: `${x}px 0` })), { duration: 420, easing: 'linear', fill: 'none' });
    }
    if (cfg.lanjut) h.waktu.push(setTimeout(() => { if (giliran === keadaan.giliran && !keadaan.tahan) buka(tuju(cfg.lanjut)); }, (cfg.jeda || 0) / atur.laju));
  });
  tandai(id); if (fokus) w.querySelector('.titik')?.focus({ preventScroll: true });
}

// ---------- Daftar alur, keterangan, dan kendali ----------
const tandai = id => {
  const [alur] = Alur.daftar.find(([, l]) => l.some(([i]) => i === id));
  $('#judul').textContent = JUDUL[id]; $('#lompat').value = id;
  document.querySelectorAll('#alur li button').forEach(b => { const kena = b.dataset.id === id; if (kena) { b.setAttribute('aria-current', 'true'); } else b.removeAttribute('aria-current'); });
  document.querySelectorAll('#alur details').forEach(d => { if (d.dataset.nama === alur) d.open = true; });
  const c = Alur.cabang[id], el = $('#cabang'); el.replaceChildren();
  if (c) { const p = document.createElement('p'); p.textContent = 'Kemungkinan lain dari layar ini'; el.append(p, ...c.map(([t, ke]) => { const b = document.createElement('button'); b.type = 'button'; b.textContent = t; b.onclick = () => buka(ke); return b; })); }
  if (location.hash.slice(1) !== id) { keadaan.sendiri = true; location.hash = id; }
};
const buatDaftar = () => {
  for (const [alur, l] of Alur.daftar) {
    const d = document.createElement('details'); d.name = 'alur'; d.dataset.nama = alur;
    const s = document.createElement('summary'), n = document.createElement('span'); s.textContent = alur; n.textContent = l.length; s.append(n);
    const ul = document.createElement('ul'), g = document.createElement('optgroup'); g.label = alur;
    for (const [id, j] of l) {
      JUDUL[id] = j; URUT.push(id);
      const li = document.createElement('li'), b = document.createElement('button'), k = document.createElement('small'); b.type = 'button'; b.dataset.id = id; b.textContent = j; k.textContent = id[0] === 'j' ? 'Jam' : 'iPhone'; b.append(k); b.onclick = () => buka(id); li.append(b); ul.append(li);
      g.append(new Option(`${j} (${id[0] === 'j' ? 'jam' : 'iPhone'})`, id));
    }
    d.append(s, ul); $('#alur').append(d); $('#lompat').append(g);
  }
};
const kinikan = () => { for (const k of 'pj') if (alat[k].kini) lajukan(alat[k].kini.h); };
$('#lompat').onchange = e => buka(e.target.value);
$('#ulang').onclick = () => buka(keadaan.id, { arah: 'tab' });
$('#lambat').onclick = e => { atur.laju = atur.laju === 1 ? .25 : 1; e.currentTarget.setAttribute('aria-pressed', atur.laju !== 1); kinikan(); };
$('#tahan').onclick = e => { keadaan.tahan = !keadaan.tahan; e.currentTarget.setAttribute('aria-pressed', keadaan.tahan); if (!keadaan.tahan) { const f = Alur.hidup[keadaan.id]?.lanjut; if (f) buka(tuju(f)); } };
const setDiam = d => { atur.diam = d; $('#diam').setAttribute('aria-pressed', d); };
$('#diam').onclick = () => { setDiam(!atur.diam); buka(keadaan.id, { arah: 'tab' }); };
kurangiSistem.addEventListener('change', e => setDiam(e.matches));
addEventListener('hashchange', () => { if (keadaan.sendiri) { keadaan.sendiri = false; return; } const id = location.hash.slice(1); if (LAYAR[id] && id !== keadaan.id) buka(id, { arah: 'mundur' }); });

// ---------- Katalog ----------
let katalogSiap = false;
const katalog = () => {
  if (katalogSiap) return; katalogSiap = true;
  const baris = (dl, a, b) => { const t = document.createElement('dt'), d = document.createElement('dd'); t.textContent = a; d.textContent = b; dl.append(t, d); };
  for (const k of Katalog.lottie) {
    const s = document.createElement('article'), b = document.createElement('button'), h3 = document.createElement('h3'), dl = document.createElement('dl');
    b.type = 'button'; b.className = 'coba'; b.setAttribute('aria-label', 'Putar ' + k.nama); h3.textContent = k.nama;
    baris(dl, 'Pemicu', k.pemicu); baris(dl, 'Durasi', k.lama); baris(dl, 'Kurva', k.kurva); baris(dl, 'Jam', k.jam); baris(dl, 'File', k.id + '.json');
    s.append(b, h3, dl); $('#kisi').append(s);
    const data = k.data(LAYAR), kotakku = document.createElement('div'); kotakku.style.cssText = `width:min(100%,${Math.round(Math.min(230, 158 * data.w / data.h))}px);aspect-ratio:${data.w}/${data.h}`; b.append(kotakku);
    const a = lottie.loadAnimation({ container: kotakku, renderer: 'svg', loop: k.loop, autoplay: false, animationData: data });
    const tampil = /^(pita-hapus|kirim|getar)/.test(k.id) ? Math.round(data.op * .4) : data.op - 1; a.goToAndStop(k.loop ? data.op / 2 : tampil, true);
    a.addEventListener('complete', () => a.goToAndStop(tampil, true));
    b.onclick = () => { a.setSpeed(atur.laju); a.goToAndPlay(0, true); };
    if (!atur.diam) new IntersectionObserver((es, o) => { if (es[0].isIntersecting) { a.goToAndPlay(0, true); if (!k.loop) o.disconnect(); } else a.pause(); }, { threshold: .6 }).observe(b);
  }
  for (const g of Katalog.antarmuka) { const tr = document.createElement('tr'); for (const v of [g.nama, g.pemicu, g.gerak, g.lama, g.kurva, g.swift]) { const td = document.createElement('td'); td.textContent = v; tr.append(td); } $('#tabel tbody').append(tr); }
  for (const [n, v] of Object.entries({ ...KURVA, lurus: 'linear' })) baris($('#kurva'), n, v);
};
const tabHal = [$('#tab-prototipe'), $('#tab-katalog')];
const pilihTab = i => { tabHal.forEach((t, j) => { t.setAttribute('aria-selected', i === j); t.tabIndex = i === j ? 0 : -1; $('#' + t.getAttribute('aria-controls')).hidden = i !== j; }); if (i) { keadaan.giliran++; katalog(); } else buka(keadaan.id, { arah: 'tab' }); };
tabHal.forEach((t, i) => { t.onclick = () => pilihTab(i); t.onkeydown = e => { if (/^Arrow(Left|Right)$/.test(e.key)) { tabHal[1 - i].focus(); pilihTab(1 - i); } }; });

(async () => {
  try {
    const [l] = await Promise.all([fetch('layar.json').then(r => r.json()), document.fonts.load('600 20px Urbanist').catch(() => {})]);
    l.forEach(d => LAYAR[d.id] = d);
    // Gambar disiapkan dulu supaya animasi masuk tidak menampilkan kotak kosong.
    const gambar = [...new Set(l.flatMap(d => d.svg.match(/gambar\/[\w-]+\.webp/g) || []))].map(s => new Promise(r => { const i = new Image(); i.onload = r; i.onerror = () => { console.error('Gambar gagal dimuat:', s); r(); }; i.src = s; }));
    await Promise.race([Promise.all(gambar), new Promise(r => setTimeout(r, 4000))]);
  } catch (e) { $('#judul').textContent = 'Layar gagal dimuat. Muat ulang halaman ini.'; console.error(e); return; }
  buatDaftar(); setDiam(kurangiSistem.matches);
  const awal = LAYAR[location.hash.slice(1)] ? location.hash.slice(1) : 'p-pembuka';
  const lain = awal[0] === 'p' ? 'j-jam-siap' : 'p-hari-ini', diam = atur.diam;
  atur.diam = true; keadaan.sendiri = true; buka(lain); atur.diam = diam; buka(awal, { antar: false });
  globalThis.Prototipe = { buka, alat, keadaan, ingat, cariTombol, URUT };
})();
}
