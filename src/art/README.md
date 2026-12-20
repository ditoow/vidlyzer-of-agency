# Vidly Agency V2

Bangunan dua lantai berukuran 64 × 44 stud dengan tinggi ruang 18 stud per lantai dan teras 64 × 24 stud menghadap jalan Blok M (+Z). Titik tengah permukaan lantai kafe di Roblox adalah (0, 1.14, -51). Satu unit Blender setara dengan satu stud.

- Lantai 1 memuat WFC Cafe, bar espresso, meja bersama untuk 10 orang, meja bistro dan akses teras.
- Lantai 2 memuat Agency Studio, enam stasiun kerja, meja bersama untuk 10 orang, ruang pitching dan papan Kanban.
- Reading Corner terinspirasi Gramedia Jalma, dengan rak kubus kayu, bukaan bundar jingga, gerbang biru kobalt, dek berlampu LED hangat, sofa bergaya Togo, meja bundar, boneka, lampu sorot dan cermin cembung. Chill Corner memiliki beanbag, sofa dan TV.

V2 memakai tepi membulat tanpa garis kontur cel shading. Aksen warna primer mengilap dipadukan dengan plester, kayu dan kain dof. Pencahayaan awal mengikuti suasana sore pukul 16.15.

## Ekspor lokal

Jalankan dari root repo dengan Blender 5.0 dan Rojo versi proyek.

```powershell
$blender = 'C:\Program Files\Blender Foundation\Blender 5.0'
& "$blender\5.0\python\bin\python.exe" -B src/art/export_roblox.py
rojo build target/check.project.json -o target/validate.rbxlx
rojo build -o target/code.rbxlx
& "$blender\blender.exe" --background --factory-startup --python-exit-code 1 --python src/art/export_blender.py -- --preview
```

Hilangkan `-- --preview` untuk membuat file Blender tanpa merender PNG. Ekspor ulang menimpa hasil di `target/`. Simpan edit manual di salinan terpisah.

## Sumber dan hasil

- `vidly.py` mengatur geometri dan palet. `assets.json` memetakan aset mesh, tekstur dan varian material Roblox. Tampilan aset di Studio bergantung pada izin pemuatan aset.
- `target/VidlyAgency.rbxlx` adalah place mandiri dengan spawn, Lighting, MaterialService dan salinan skrip suasana. `src/shared/VidlyMoods.luau` menentukan preset Pagi, Sore dan Hujan. `src/client/VidlySky.client.luau` menyediakan tombol pilihan per pemain dan partikel hujan di luar gedung.
- `target/VidlyAgency.rbxmx` hanya memuat model untuk Workspace. Hindari duplikasi model. Skrip suasana dan varian MaterialService terpisah dari model ini.
- `target/check.project.json` dan `target/validate.rbxlx` memeriksa impor model melalui Rojo. `target/code.rbxlx` memeriksa pemetaan proyek utama. Workspace tidak disinkronkan kembali ke generator.
- `target/vidly.json` menjadi masukan Blender. `target/VidlyAgency.blend` memakai bentuk proksi lokal untuk MeshPart sehingga tampilannya dapat berbeda dari aset Roblox. Koleksi Views memuat kamera Street, Cafe, Studio dan Lounge. Opsi pratinjau menghasilkan empat PNG bernama sama di `target/` dengan Cycles 12 sampel.

Jam Pomodoro, indikator ON AIR, marka antrean dan MRT merupakan elemen visual.
