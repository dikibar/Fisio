// Uji di halaman: tiap layar dibuka dengan animasi (dipercepat), lalu keadaan akhirnya diperiksa.
globalThis.Uji = async (dari, sampai) => {
  const P = Prototipe, salah = [], tunggu = ms => new Promise(r => setTimeout(r, ms)), lama = console.error; console.error = (...a) => salah.push('console ' + a.join(' '));
  Gerak.atur.laju = 10; P.keadaan.tahan = true; let tombol = 0, lot = 0, wa = 0, kecil = [];
  const L = Object.fromEntries((await (await fetch('layar.json')).json()).map(l => [l.id, l]));
  for (const id of P.URUT.slice(dari, sampai)) {
    try { P.buka(id); } catch (e) { salah.push(id + ' ' + e.message); continue; }
    const a = P.alat[id[0]], t0 = performance.now(); let tenang = 0;
    while (performance.now() - t0 < 5000 && tenang < 2) { await tunggu(60); const q = a.kini.h, jalan = a.el.querySelectorAll('.layar').length > 1 || q.lottie.some(x => !x.loop && x.currentFrame < x.totalFrames - 2) || q.waapi.some(x => x.effect.getTiming().iterations !== Infinity && x.playState === 'running'); tenang = jalan ? 0 : tenang + 1; }
    const w = a.kini.w; if (a.kini.id !== id) { salah.push(id + ' tergeser ke ' + a.kini.id); continue; }
    if (a.el.querySelectorAll('.layar').length !== 1) salah.push(id + ' layar lama tersisa');
    scrollTo(0, 0); const k = a.el.querySelector('.kaca').getBoundingClientRect();
    for (const b of w.querySelectorAll('.titik')) { tombol++; scrollTo(0, 0); const r = DOMRect.fromRect(b.getBoundingClientRect()); if (r.width < 43 || r.height < 43) kecil.push(`${id} ${b.getAttribute('aria-label')} ${Math.round(r.width)}x${Math.round(r.height)}`); if (r.left < k.left - 3 || r.right > k.right + 3 || r.top < k.top - 3 || r.bottom > k.bottom + 3) salah.push(id + ' tombol keluar ' + b.getAttribute('aria-label'));
      b.scrollIntoView({ block: 'nearest' }); { const q = b.getBoundingClientRect(); r.x = q.x; r.y = q.y; } const t = document.elementFromPoint(r.x + r.width / 2, r.y + r.height / 2); if (t !== b) salah.push(id + ' tombol tertutup ' + b.getAttribute('aria-label') + ' oleh ' + (t?.getAttribute('aria-label') || t?.tagName)); }
    if (!w.querySelector('.titik') && !Alur.hidup[id]?.lanjut) salah.push(id + ' tanpa tombol');
    lot += a.kini.h.lottie.length; wa += a.kini.h.waapi.length;
    a.kini.h.lottie.forEach(x => { if (!x.loop && x.currentFrame < x.totalFrames - 2) salah.push(`${id} lottie ${x.animationData.nm} berhenti di ${x.currentFrame.toFixed()}/${x.totalFrames}`); });
    const d = new DOMParser().parseFromString(L[id].svg, 'image/svg+xml'), asli = [...d.querySelectorAll('tspan')].map(t => t.textContent.trim().replace(/^Set \d dari 3$/, 'Set n dari 3')).filter(Boolean).sort().join('|'), kini = [...w.querySelectorAll('svg tspan')].map(t => t.textContent.trim().replace(/^Set \d dari 3$/, 'Set n dari 3')).filter(Boolean).sort().join('|');
    if (asli !== kini && id !== 'j-bersiap') salah.push(id + ' teks beda');
    w.querySelectorAll('svg text').forEach(t => { if (+getComputedStyle(t).opacity < .99) salah.push(id + ' teks pudar ' + t.textContent); });
  }
  console.error = lama; return { tombol, lot, wa, kecil, salah };
};

globalThis.Jalan = async (awal, langkah, laju = 6) => {
  const P = Prototipe, jejak = [], sabar = async f => { const t = performance.now(); while (!f() && performance.now() - t < 6000) await new Promise(r => setTimeout(r, 25)); return f(); };
  Gerak.atur.diam = false; Gerak.atur.laju = laju; P.keadaan.tahan = false; P.buka(awal);
  for (const l of langkah) {
    if (l[0] === '@') { jejak.push(await sabar(() => P.keadaan.id === l.slice(1)) ? l : 'GAGAL ' + l + ' ada di ' + P.keadaan.id); continue; }
    const cari = () => [...P.alat[P.keadaan.id[0]].kini.w.querySelectorAll('.titik')].find(b => b.getAttribute('aria-label').startsWith(l));
    const b = await sabar(cari); if (!b) { jejak.push('TIDAK ADA ' + l + ' di ' + P.keadaan.id); break; } b.click(); jejak.push(P.keadaan.id);
  }
  return jejak.join(' > ');
};
