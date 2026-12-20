--!strict
-- Isi dan pengaturan NPC kafe: siapa saja, berapa lama, dan apa yang mereka ucapkan.

export type Line = { speaker: number, text: string }
export type CastMember = { name: string, userId: number }

local NpcScript = {}

NpcScript.CHARACTER_TAG = "VidlyNpc" -- model yang diberi pose oleh klien
NpcScript.SPEAKER_TAG = "VidlySpeaker" -- model yang bisa memunculkan bubble chat
NpcScript.POSE_ATTRIBUTE = "Pose"
NpcScript.SAY_ATTRIBUTE = "Say" -- berisi "<nomor>|<teks>" supaya teks yang sama tetap terdeteksi

-- Model diambil dari ServerStorage.VidlyNpc[name]; kalau tidak ada, dibuat dari userId.
NpcScript.cast = {
	{ name = "Radhimize", userId = 213464232 },
	{ name = "R4DSKIE", userId = 3135941269 },
	{ name = "mellizizzayani", userId = 118860488 },
	{ name = "JYNXDespair", userId = 695617585 },
	{ name = "matchiaaaaaa", userId = 7974344285 },
	{ name = "chessierv", userId = 6224721370 },
	{ name = "Raxtionz", userId = 113628456 },
} :: { CastMember }

-- Lama kegiatan dan jeda di luar map, dalam detik.
NpcScript.stay = {
	work = NumberRange.new(110, 170),
	watch = NumberRange.new(90, 140),
	read = NumberRange.new(80, 130),
}
NpcScript.away = NumberRange.new(8, 20)

NpcScript.orders = {
	"Kak, oat latte satu ya",
	"Mau matcha-nya satu, less sugar ya",
	"Espresso satu, buat melek deadline",
	"Kopi susu satu, gulanya dikit aja",
	"Yang biasa ya, Kak. Kopi susu!",
	"Oat latte satu, es batunya dikit",
}

NpcScript.baristaReplies = {
	"Siap, ditunggu ya!",
	"Oke, langsung dibikinin!",
	"Siap Kak, sebentar ya",
}

NpcScript.baristaServes = {
	"Ini pesanannya, selamat menikmati!",
	"Silakan, hati-hati masih panas",
	"Pesanan jadi! Makasih ya",
}

NpcScript.conversations = {
	{
		{ speaker = 1, text = "Video kemarin udah tembus 100 ribu views loh" },
		{ speaker = 2, text = "Serius? Padahal hook-nya cuma tiga detik" },
		{ speaker = 1, text = "Justru itu, orang nggak sempat skip" },
		{ speaker = 2, text = "Hahaha, catat buat project berikutnya" },
	},
	{
		{ speaker = 1, text = "Klien minta revisi lagi nih" },
		{ speaker = 2, text = "Revisi keberapa sekarang?" },
		{ speaker = 1, text = "final_final_v7_fix banget" },
		{ speaker = 2, text = "Minum dulu kopinya, baru buka laptop" },
	},
	{
		{ speaker = 1, text = "Senjanya bagus banget ya dari sini" },
		{ speaker = 2, text = "Iya, cocok buat ambil b-roll" },
		{ speaker = 1, text = "Besok bawa kamera, yuk" },
		{ speaker = 2, text = "Gas, aku yang bawa tripod" },
	},
	{
		{ speaker = 1, text = "Kamu naik MRT tadi?" },
		{ speaker = 2, text = "Iya, turun Blok M langsung jalan ke sini" },
		{ speaker = 1, text = "Enak ya, deket banget" },
		{ speaker = 2, text = "Makanya jadi sering ngopi di sini" },
	},
	{
		{ speaker = 1, text = "Kopi susunya enak, manisnya pas" },
		{ speaker = 2, text = "Coba matcha-nya juga deh" },
		{ speaker = 1, text = "Next time aku pesan itu" },
	},
	{
		{ speaker = 1, text = "Weekend ini ada acara nggak?" },
		{ speaker = 2, text = "Belum ada sih, kenapa?" },
		{ speaker = 1, text = "Ada pameran zine di Blok M" },
		{ speaker = 2, text = "Wah, ikut! Ajak yang lain juga" },
	},
} :: { { Line } }

NpcScript.goodbyes = { "Yuk, balik duluan", "Aku pamit ya, makasih kopinya!", "Sampai besok!" }

NpcScript.workLines = {
	"Render dulu, semoga nggak crash",
	"Dikit lagi kelar...",
	"Transisinya kurang smooth nih",
	"Color grading-nya udah cakep",
	"Lupa save lagi, aduh",
	"Oke, export!",
}

NpcScript.watchLines = {
	"Lofi-nya enak buat rebahan",
	"Lima menit lagi, baru lanjut kerja",
	"Episode ini seru banget",
	"Hahaha, kocak",
	"Volumenya pas banget",
}

NpcScript.readLines = {
	"Satu bab lagi deh",
	"Oh, jadi gitu ceritanya",
	"Bukunya bagus, harus pinjam",
	"Tenang banget di sini",
}

return NpcScript
