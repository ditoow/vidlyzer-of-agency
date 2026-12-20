--!strict
-- Sisi server panel admin. Klien hanya menampilkan; semua izin dan perubahan saldo dicek di sini.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local EconomyService = require(script.Parent.EconomyService)
local AdminConfig = require(ReplicatedStorage.Shared.AdminConfig)
local Rupiah = require(ReplicatedStorage.Shared.Rupiah)

-- Tambahkan UserId anggota tim di sini untuk memberi akses admin.
local ADMIN_USER_IDS: { [number]: boolean } = {
	[113628456] = true, -- Raxtionz
	[3135941269] = true, -- R4DSKIE
}

local function isAdmin(player: Player): boolean
	return ADMIN_USER_IDS[player.UserId] == true
end

local remote = Instance.new("RemoteFunction")
remote.Name = AdminConfig.REMOTE_NAME
remote.Parent = ReplicatedStorage

local lastRequestAt: { [Player]: number } = {}

type Reply = { [string]: any }

local function fail(message: string): Reply
	return { ok = false, message = message }
end

local function describe(target: Player): Reply
	local total, current = EconomyService.getPlaytime(target)
	return {
		ok = true,
		userId = target.UserId,
		balance = EconomyService.getBalance(target),
		status = target:GetAttribute(Rupiah.STATUS_ATTRIBUTE),
		totalSeconds = total,
		sessionSeconds = current,
	}
end

local function grant(admin: Player, target: Player, amount: unknown): Reply
	if type(amount) ~= "number" or amount ~= amount or amount % 1 ~= 0 or amount < 1 then
		return fail("Nominal harus bilangan bulat positif")
	end
	if amount > AdminConfig.MAX_GRANT then
		return fail(`Maksimal {Rupiah.format(AdminConfig.MAX_GRANT)} sekali tambah`)
	end
	local ok, added = pcall(EconomyService.add, target, amount)
	if not ok or not added then
		return fail("Saldo pemain belum siap")
	end
	warn(`[Admin] {admin.Name} ({admin.UserId}) menambah {Rupiah.format(amount)} ke {target.Name} ({target.UserId})`)
	local reply = describe(target)
	reply.message = `{Rupiah.formatChange(amount)} untuk {target.DisplayName}`
	if target:GetAttribute(Rupiah.STATUS_ATTRIBUTE) == "Temporary" then
		reply.message ..= " (data pemain tidak disimpan)"
	end
	return reply
end

remote.OnServerInvoke = function(player: Player, action: unknown, userId: unknown, amount: unknown): Reply
	if not isAdmin(player) then
		return fail("Tidak diizinkan")
	end
	local now = os.clock()
	if now - (lastRequestAt[player] or 0) < AdminConfig.REQUEST_COOLDOWN then
		return fail("Terlalu cepat, coba lagi")
	end
	lastRequestAt[player] = now

	if type(userId) ~= "number" then
		return fail("Permintaan tidak valid")
	end
	local target = Players:GetPlayerByUserId(userId)
	if not target then
		return fail("Pemain sudah keluar")
	end

	if action == "details" then
		return describe(target)
	elseif action == "addBalance" then
		return grant(player, target, amount)
	end
	return fail("Permintaan tidak dikenal")
end

local function setup(player: Player)
	player:SetAttribute(AdminConfig.ADMIN_ATTRIBUTE, isAdmin(player))
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end
Players.PlayerRemoving:Connect(function(player)
	lastRequestAt[player] = nil
end)
