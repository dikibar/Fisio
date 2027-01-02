# Animasi panduan gerak

Gambar bergerak di layar "Cara" (iPhone dan jam) dirender dari model anatomi [BodyParts3D](https://dbarchive.biosciencedbc.jp/en/bodyparts3d/) (© The Database Center for Life Science, CC Attribution 4.0 International). `render.py` menggerakkan lengan dan menyalakan otot yang dilatih. `export.py` memasukkan 37 gambar per latihan ke `app/Shared/Design/Guide.xcassets`, serta letak tangan di tiap gambar ke `GuidePoints.swift`.

## Gerak dan sudutnya

| Latihan | Gerak | Sudut di gambar | Sumber |
|---|---|---|---|
| Angkat depan | Siku lurus, angkat ke depan, tahan sebentar, turunkan pelan | 0° sampai 90° | Mass General: sampai setinggi bahu, tahan satu detik, turunkan pelan |
| Rotasi luar | Siku menempel badan dan ditekuk 90°, putar tangan ke luar | 0° sampai 45° | MOON, Mass General, AAOS: siku 90° di samping badan, sejauh yang nyaman. **Angka 45° pilihan kami**; tidak ada sumber yang menyebut sudut akhir |
| Tarikan trapezius | Siku lurus, tarik pita dari depan ke belakang badan | 35° di depan sampai 25° di belakang | MOON, "Low Trapezius Exercise". **Kedua angka pilihan kami**; sumbernya hanya gambar tanpa sudut |

Data latih SPAR menyebut latihan ketiga "trapezius extension" di makalah dan "lower trapezius row" di README, tanpa menjelaskan geraknya. Keduanya merujuk ke protokol MOON (Kuhn dkk. 2013), sehingga gambar mengikuti protokol itu. AAOS punya tarikan lain dengan siku ditekuk; itu bukan gerak yang digambar di sini.

**Belum diperiksa fisioterapis.** Tanyakan ketiga gerak dan sudutnya di tiket M3, sebelum dipakai peserta.

- MOON: [Rotator Cuff Home Exercise Program](https://www.vumc.org/sports-medicine/sites/vumc.org.sports-medicine/files/public_files/documents/MOON%20Nonoperative%20Rotator%20Cuff%20Tear%20Home%20Protocol.pdf)
- Mass General: [Shoulder Rotator Cuff and Scapular Strengthening Program](https://www.massgeneralbrigham.org/content/dam/unified-xwalk/pdf/patient-education/english/mass-general-shoulder-twelve-strengthening-program.pdf)
- AAOS: [Rotator Cuff and Shoulder Conditioning Program](https://orthoinfo.aaos.org/link/ce5a7057057c4693a636d4c344a32b87.aspx)
- SPAR: [makalah](https://arxiv.org/abs/1802.01489), [data](https://github.com/dmbee/SPAR-dataset)

## Membuat ulang

Model 3D-nya sekitar 280 MB dan tidak disimpan di git. Unduh setiap `id` di `parts.json` dari [salinan BodyParts3D ini](https://github.com/Kevin-Mattheus-Moerman/BodyParts3D/tree/main/assets/BodyParts3D_data/stl) ke `<model>/stl/<id>.stl`. Yang dibutuhkan hanya Blender (dicoba dengan 4.4.3) dan `sips` dari macOS.

```bash
blender -b --factory-startup -P design/guide/render.py -- <model> <hasil> --frames 0,18,36 --draft   # coba dulu, setengah menit
blender -b --factory-startup -P design/guide/render.py -- <model> <hasil>
python3 design/guide/export.py <hasil>
```

Mengubah sudut: ganti `GUIDES` di `render.py`, render ulang, lalu samakan `MovementGuide.swift`.
