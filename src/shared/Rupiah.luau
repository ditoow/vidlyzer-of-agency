--!strict
-- Format tampilan Rupiah dan nama atribut Player yang dibaca klien.

local Rupiah = {}

Rupiah.BALANCE_ATTRIBUTE = "Rupiah"
Rupiah.STATUS_ATTRIBUTE = "RupiahStatus"
Rupiah.REPUTATION_ATTRIBUTE = "CreatorReputation"

export type Status = "Loading" | "Ready" | "Temporary"

local BILLION = 1e9
local TRILLION = 1e12

local function groupThousands(amount: number): string
	local digits = string.format("%.0f", amount)
	local grouped = digits:reverse():gsub("(%d%d%d)", "%1."):reverse()
	return (grouped:gsub("^%.", ""))
end

-- Dibulatkan ke bawah supaya saldo tidak pernah terlihat lebih besar dari aslinya.
local function abbreviate(amount: number, unit: number, suffix: string): string
	local tenths = math.floor(amount / (unit / 10))
	local whole = groupThousands(tenths // 10)
	local decimal = tenths % 10
	if decimal == 0 then
		return `{whole} {suffix}`
	end
	return `{whole},{decimal} {suffix}`
end

-- 125000 -> "Rp 125.000", 1250000000 -> "Rp 1,2 M"
function Rupiah.format(amount: number): string
	local value = math.floor(math.abs(amount))
	local sign = if amount < 0 then "-" else ""
	if value >= TRILLION then
		return `{sign}Rp {abbreviate(value, TRILLION, "T")}`
	elseif value >= BILLION then
		return `{sign}Rp {abbreviate(value, BILLION, "M")}`
	end
	return `{sign}Rp {groupThousands(value)}`
end

-- 5000 -> "+Rp 5.000", -18000 -> "-Rp 18.000"
function Rupiah.formatChange(amount: number): string
	return if amount > 0 then `+{Rupiah.format(amount)}` else Rupiah.format(amount)
end

-- 90 -> "REP : 90". Peringatan hanya muncul kalau progres tidak tersimpan.
function Rupiah.progressText(status: Status?, reputation: number?): string
	if not status or status == "Loading" then
		return "REP : ..."
	end
	local value = if reputation then groupThousands(reputation) else "..."
	if status == "Temporary" then
		return `REP : {value} · Tidak disimpan`
	end
	return `REP : {value}`
end

return Rupiah
