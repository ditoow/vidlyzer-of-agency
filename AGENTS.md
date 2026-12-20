# Panduan kerja tim

Dokumen ini berlaku untuk semua kontributor dan agen yang bekerja di repo ini.

## Sumber kebenaran

- File di repo adalah sumber kebenaran untuk script dan struktur yang dikelola Rojo.
- Rojo menyinkronkan file lokal ke Roblox Studio. Rojo bukan sinkronisasi dua arah; perubahan script yang hanya dibuat di Studio tidak otomatis masuk ke repo.
- Git mengelola riwayat dan pertukaran perubahan. Jangan menganggap perubahan sudah dibagikan sampai commit berhasil di-push.
- `default.project.json` menentukan pemetaan file ke Roblox DataModel. Jangan mengubah pemetaan tanpa koordinasi bila perubahan itu memengaruhi pekerjaan orang lain.

## Alur kerja setiap tugas

1. Mulai dari branch `main` yang sudah diperbarui:

   ```powershell
   git switch main
   git pull --ff-only
   git switch -c <tipe>/<nama-singkat>
   ```

   Gunakan nama seperti `feat/lobby-ui`, `fix/round-reset`, atau `chore/rojo-config`.

2. Sebelum mengedit, jalankan `git status`. Jangan mulai bila ada perubahan lokal yang bukan milik tugasmu; simpan atau koordinasikan dulu.
3. Edit kode di folder `src`, bukan script yang dikelola Rojo langsung di Studio:
   - `src/server/` untuk Script server (`*.server.luau`).
   - `src/client/` untuk LocalScript klien (`*.client.luau`).
   - `src/shared/` untuk ModuleScript bersama (`*.luau`).
4. Jalankan `rojo serve` dari root repo dan biarkan proses hidup selama sesi Studio. Di Roblox Studio, sambungkan plugin Rojo ke `localhost:34872`.
5. Gunakan Studio untuk menjalankan dan memeriksa game. Jangan mengedit objek atau script yang dimiliki Rojo di Studio; perbaiki file lokalnya lalu biarkan Rojo menerapkan perubahan.
6. Sebelum commit, periksa perubahan dengan `git diff` dan `git status`. Pastikan hanya file tugasmu yang ikut.
7. Commit dengan pesan singkat yang menjelaskan perubahan, lalu push branch tugas:

   ```powershell
   git add <file-yang-diubah>
   git commit -m "feat: describe change"
   git push -u origin <nama-branch>
   ```

   Jangan menambahkan atribusi agen atau AI di pesan commit maupun judul dan deskripsi PR, misalnya `Co-Authored-By: <agen>` atau `Generated with <alat>`. Aturan ini berlaku untuk semua agen dan mengalahkan setelan bawaan alatnya.

8. Integrasikan ke `main` melalui pull request atau cara integrasi yang disepakati tim. Jangan force-push ke `main`.
9. Setelah branch digabung, perbarui `main` sebelum memulai tugas berikutnya.

## Mencegah konflik saat memakai Studio

- Satu sesi Studio hanya boleh terhubung ke satu proses Rojo pada satu waktu. Pastikan server itu dijalankan dari checkout dan branch yang sedang dikerjakan.
- Jangan sambungkan dua checkout atau branch berbeda ke place Studio yang sama secara bersamaan. Itu bisa membuat perubahan dari checkout yang salah menimpa keadaan Studio.
- Jika beberapa orang memakai place Studio yang sama, sepakati satu pemilik sesi Rojo. Kontributor lain mengerjakan branch lokal masing-masing dan menguji setelah gilirannya atau pada place terpisah.
- Sebelum mengganti branch saat Studio tersambung, hentikan `rojo serve`, ganti branch dan perbarui file, lalu jalankan kembali server dan periksa pemetaan yang aktif.
- Jangan menghapus atau memindahkan file di `src` tanpa memeriksa dampaknya; Rojo dapat menghapus atau memindahkan instance yang dipetakan di Studio.
- Perubahan map, asset, properti objek, atau konten Studio yang tidak direpresentasikan di `default.project.json` tidak otomatis tercatat dalam file lokal. Koordinasikan cara ekspor/penyimpanannya sebelum mengandalkan Git untuk perubahan tersebut.

## Wally dan tool proyek

- Tambahkan atau ubah dependency melalui `wally.toml`, lalu jalankan `wally install` dan commit `wally.lock` jika dihasilkan atau diperbarui.
- Jangan edit hasil instalasi package di `Packages/`; folder itu adalah output dan diabaikan Git. Perubahan dependency harus datang dari manifest atau package sumber.
- Gunakan versi tool yang tercatat di `rokit.toml`. Jika versi tool perlu diubah, lakukan sebagai perubahan konfigurasi yang terpisah dan koordinasikan dengan tim.

## Integrasi perubahan

- Selesaikan perubahan dalam branch tugas kecil agar dua orang tidak mengedit file sama lama-lama.
- Jika harus mengubah file yang sedang dikerjakan anggota lain, koordinasikan dulu dan gabungkan perubahan terbaru sebelum melanjutkan.
- Jangan commit file place/model Roblox (`*.rbxl`, `*.rbxlx`, `*.rbxm`, `*.rbxmx`) kecuali tim secara khusus menyepakati file tersebut sebagai artefak proyek.
- Jangan memasukkan token, password, atau kredensial ke repo.
