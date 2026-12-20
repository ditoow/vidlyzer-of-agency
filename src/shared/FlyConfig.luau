--!strict
-- Nama atribut dan batas kecepatan untuk perintah /fly dan /flyspeed.

return {
	ENABLED = "FlyEnabled", -- atribut Player: boolean
	SPEED = "FlySpeed", -- atribut Player: stud per detik
	NOTICE = "FlyNotice", -- atribut Player: "<nomor>|<teks>" untuk pesan sistem ke pemain itu

	DEFAULT_SPEED = 50,
	MIN_SPEED = 5,
	MAX_SPEED = 150,
	COMMAND_COOLDOWN = 0.4,
}
