--!strict
-- Nama dan batas bersama untuk panel admin. Daftar admin ada di server (AdminPanel.server).

return {
	REMOTE_NAME = "AdminRemote",
	ADMIN_ATTRIBUTE = "IsAdmin", -- atribut Player: boolean, hanya untuk menampilkan tombol
	MAX_GRANT = 1_000_000_000, -- batas sekali tambah, supaya salah ketik tidak merusak ekonomi
	REQUEST_COOLDOWN = 0.2,
}
