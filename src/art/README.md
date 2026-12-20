# Vidly Agency

Model statis dua lantai dengan teras dan latar Blok M. Semua ukuran menggunakan stud. Titik tengah lantai kafe ada di (0, 1.14, -41). Arah depan adalah +Z. Titik spawn ada di sekitar (0, 1, 0).

## Ekspor lokal

Jalankan dari root repo. Python 3 bawaan Blender 5.0 cukup untuk membuat model dan place Roblox. Perintah Blender terakhir bersifat opsional.

```powershell
$blender = 'C:\Program Files\Blender Foundation\Blender 5.0'
& "$blender\5.0\python\bin\python.exe" -B src/art/export_roblox.py
rojo build target/check.project.json -o target/validate.rbxlx
& "$blender\blender.exe" --background --factory-startup --python-exit-code 1 --python src/art/export_blender.py
```

- Buka `target/VidlyAgency.rbxlx` untuk mencoba place mandiri dengan spawn dan pencahayaan sore.
- Gunakan `target/VidlyAgency.rbxmx` untuk memasukkan model saja ke Workspace kosong. Hindari duplikasi jika `VidlyAgency` sudah ada.
- Buka `target/VidlyAgency.blend` untuk mengedit mesh dan material. Kamera Street, Cafe, dan Studio tersedia dalam koleksi Views. Outline pada furnitur memakai modifier Solidify dan material khusus Cycles. Versi Studio memakai Part, Seat, SpecialMesh, dan trim fisik.
- `target/vidly.json` merupakan data geometri perantara. `target/check.project.json` dan `target/validate.rbxlx` hanya untuk verifikasi impor Rojo.

Ubah geometri dan palet di `vidly.py`. Ekspor ulang akan menimpa file hasil di `target`. Simpan salinan terpisah untuk edit manual. Workspace tidak termasuk pemetaan Rojo proyek sehingga perubahan dari Studio tidak tersalin ke generator.

Jam Pomodoro, indikator ON AIR, marka antrean, dan MRT merupakan elemen visual. Model tidak menambahkan skrip permainan.
