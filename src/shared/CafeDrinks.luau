--!strict
-- Konfigurasi menu, warna gelas, rumus timing bar, dan evaluasi kualitas minigame 02 Cafe.
-- Harga dasar disamakan dengan papan menu dinding Bar:
-- Espresso 18k | Kopi Susu 22k | Oat Latte 26k | Matcha 28k.

export type QualityTier = "Perfect" | "Good" | "Miss"

export type DrinkDefinition = {
	id: string,
	name: string,
	subtitle: string,
	price: number,
	baseReputation: number,
	difficulty: string,
	steps: { string },
	speed: number,
	perfectHalf: number,
	goodHalf: number,
	cupColor: Color3,
	liquidColor: Color3,
	foamColor: Color3,
	accentColor: Color3,
	sleeveColor: Color3,
	orderLines: { string },
}

export type OutcomeSummary = {
	quality: QualityTier,
	label: string,
	multiplier: number,
	basePrice: number,
	orderBonus: number,
	totalPayout: number,
	reputation: number,
}

local CafeDrinks = {}

CafeDrinks.ORDER_BONUS = 5_000
CafeDrinks.ORDER_ROTATE_SECONDS = 90
CafeDrinks.MAX_INTERACT_DISTANCE = 12
CafeDrinks.MIN_STEP_SECONDS = 0.12
CafeDrinks.MAX_STEP_SECONDS = 25
CafeDrinks.MAX_LATENCY_ALLOWANCE = 0.18
CafeDrinks.ACTION_COOLDOWN = 0.35

local DRINKS: { DrinkDefinition } = {
	{
		id = "Espresso",
		name = "Espresso",
		subtitle = "Singkat & nendang buat melek deadline",
		price = 18_000,
		baseReputation = 2,
		difficulty = "Mudah",
		steps = { "Tarik Shot Espresso" },
		speed = 1.15,
		perfectHalf = 0.09,
		goodHalf = 0.22,
		cupColor = Color3.fromRGB(252, 246, 236),
		liquidColor = Color3.fromRGB(64, 38, 28),
		foamColor = Color3.fromRGB(168, 118, 72),
		accentColor = Color3.fromRGB(132, 84, 56),
		sleeveColor = Color3.fromRGB(108, 74, 58),
		orderLines = {
			"Espresso satu, biar revisi kelar!",
			"Lagi butuh espresso nih, gas racik~",
		},
	},
	{
		id = "KopiSusu",
		name = "Kopi Susu",
		subtitle = "Gula aren legit, andalan WFC sore",
		price = 22_000,
		baseReputation = 2,
		difficulty = "Santai",
		steps = { "Tarik Espresso", "Tuang Gula Aren & Susu" },
		speed = 1.28,
		perfectHalf = 0.08,
		goodHalf = 0.20,
		cupColor = Color3.fromRGB(252, 248, 240),
		liquidColor = Color3.fromRGB(165, 116, 76),
		foamColor = Color3.fromRGB(238, 220, 196),
		accentColor = Color3.fromRGB(196, 134, 72),
		sleeveColor = Color3.fromRGB(184, 128, 88),
		orderLines = {
			"Kopi Susu gula aren dong, less ice~",
			"Pengen yang manis dikit, Kopi Susu satu!",
		},
	},
	{
		id = "OatLatte",
		name = "Oat Latte",
		subtitle = "Creamy oat milk dengan latte art halus",
		price = 26_000,
		baseReputation = 3,
		difficulty = "Sedang",
		steps = { "Tarik Shot Espresso", "Steam Oat Milk" },
		speed = 1.40,
		perfectHalf = 0.075,
		goodHalf = 0.19,
		cupColor = Color3.fromRGB(252, 249, 243),
		liquidColor = Color3.fromRGB(205, 174, 138),
		foamColor = Color3.fromRGB(248, 240, 226),
		accentColor = Color3.fromRGB(214, 170, 112),
		sleeveColor = Color3.fromRGB(210, 184, 152),
		orderLines = {
			"Oat Latte anget buat nemenin pitching!",
			"Lagi pengen Oat Latte creamy nih~",
		},
	},
	{
		id = "Matcha",
		name = "Matcha",
		subtitle = "Oat matcha lembut, adem di hati",
		price = 28_000,
		baseReputation = 3,
		difficulty = "Sedang",
		steps = { "Whisk Matcha", "Tuang Susu Hangat" },
		speed = 1.50,
		perfectHalf = 0.07,
		goodHalf = 0.18,
		cupColor = Color3.fromRGB(246, 250, 244),
		liquidColor = Color3.fromRGB(132, 178, 108),
		foamColor = Color3.fromRGB(224, 240, 212),
		accentColor = Color3.fromRGB(118, 176, 104),
		sleeveColor = Color3.fromRGB(132, 168, 122),
		orderLines = {
			"Matcha-nya satu, less sugar ya!",
			"Sore-sore gini enaknya Matcha dingin~",
		},
	},
}

local BY_ID: { [string]: DrinkDefinition } = {}
for _, drink in DRINKS do
	BY_ID[drink.id] = drink
end

CafeDrinks.QUALITY_META = {
	Perfect = {
		label = "Perfect Brew!",
		multiplier = 2.0,
		extraRep = 2,
		color = Color3.fromRGB(134, 239, 172),
	},
	Good = {
		label = "Mantap!",
		multiplier = 1.0,
		extraRep = 0,
		color = Color3.fromRGB(252, 211, 77),
	},
	Miss = {
		label = "Kurang Pas",
		multiplier = 0.7,
		extraRep = 0,
		color = Color3.fromRGB(252, 165, 165),
	},
}

function CafeDrinks.list(): { DrinkDefinition }
	return DRINKS
end

function CafeDrinks.get(id: string): DrinkDefinition?
	return BY_ID[id]
end

-- Posisi jarum timing bar bolak-balik mulus antara 0 dan 1 (sama persis di server & client).
function CafeDrinks.indicatorPosition(elapsed: number, speed: number): number
	local t = math.max(0, elapsed) * speed
	local phase = t % 2
	return if phase <= 1 then phase else 2 - phase
end

function CafeDrinks.evaluateStep(
	position: number,
	targetCenter: number,
	perfectHalf: number,
	goodHalf: number
): QualityTier
	local dist = math.abs(position - targetCenter)
	if dist <= perfectHalf then
		return "Perfect"
	elseif dist <= goodHalf then
		return "Good"
	end
	return "Miss"
end

function CafeDrinks.calculateOutcome(
	drink: DrinkDefinition,
	stepGrades: { QualityTier },
	matchesBonusOrder: boolean
): OutcomeSummary
	local points = 0
	for _, grade in stepGrades do
		if grade == "Perfect" then
			points += 2
		elseif grade == "Good" then
			points += 1
		end
	end

	local maxPoints = math.max(1, #stepGrades * 2)
	local ratio = points / maxPoints
	local quality: QualityTier
	if points == maxPoints then
		quality = "Perfect"
	elseif ratio >= 0.5 then
		quality = "Good"
	else
		quality = "Miss"
	end

	local meta = CafeDrinks.QUALITY_META[quality]
	local basePayout = math.round((drink.price * meta.multiplier) / 500) * 500
	local orderBonus = if matchesBonusOrder then CafeDrinks.ORDER_BONUS else 0
	local reputation = if quality == "Miss" then 1 else drink.baseReputation + meta.extraRep

	return {
		quality = quality,
		label = meta.label,
		multiplier = meta.multiplier,
		basePrice = basePayout,
		orderBonus = orderBonus,
		totalPayout = basePayout + orderBonus,
		reputation = reputation,
	}
end

return CafeDrinks
