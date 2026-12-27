// node ekspor.mjs <folder web> <folder keluaran>: menulis semua animasi katalog menjadi file Lottie.
import fs from 'node:fs'; import path from 'node:path'; import vm from 'node:vm';
const [web, keluar] = process.argv.slice(2).map(p => path.resolve(p));
for (const f of ['lottie-bangun.js', 'katalog.js']) vm.runInThisContext(fs.readFileSync(path.join(web, f), 'utf8'));
const L = Object.fromEntries(JSON.parse(fs.readFileSync(path.join(web, 'layar.json'))).map(l => [l.id, l]));
fs.mkdirSync(keluar, { recursive: true });
for (const k of Katalog.lottie) { const d = k.data(L); d.nm = k.id; const s = JSON.stringify(d); if (/null|NaN/.test(s) || !d.layers.length || !(d.w > 0 && d.h > 0)) throw Error(k.id); fs.writeFileSync(path.join(keluar, k.id + '.json'), s + '\n'); console.log(k.id, d.w + 'x' + d.h, (d.op / 60).toFixed(2) + ' dtk', (s.length / 1024).toFixed(0) + ' KB'); }
