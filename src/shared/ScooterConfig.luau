--!strict
-- Konfigurasi bersama untuk fitur skuter listrik (tombol E).

return {
	ACTIVE_ATTRIBUTE = "ScooterActive",
	BASE_HIP_ATTRIBUTE = "ScooterBaseHipHeight",
	REMOTE_NAME = "VidlyScooter",
	MODEL_NAME = "VidlyScooterModel",

	TOGGLE_COOLDOWN = 0.35,
	DECK_LIFT = 0.56, -- tambahan HipHeight agar kaki berdiri tepat di atas dek skuter

	WALK_SPEED = 16,
	CRUISE_SPEED = 36, -- kecepatan jelajah nyaman di jalur sepeda SCBD
	BOOST_SPEED = 46, -- kecepatan saat menahan Shift
	MIN_MOVE_SPEED = 14,
	ACCELERATION = 4.2,
	DECELERATION = 5.5,
}
