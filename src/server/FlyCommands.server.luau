--!strict
-- Perintah chat /fly dan /flyspeed. Server hanya memvalidasi dan menyimpan status di atribut
-- pemain; klien (FlyController) yang menerbangkan karakternya.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local FlyConfig = require(ReplicatedStorage.Shared.FlyConfig)

local lastCommandAt: { [Player]: number } = {}
local noticeCount: { [Player]: number } = {}

local function notify(player: Player, text: string)
	local count = (noticeCount[player] or 0) + 1
	noticeCount[player] = count
	player:SetAttribute(FlyConfig.NOTICE, `{count}|{text}`)
end

local function playerFrom(source: TextSource): Player?
	return Players:GetPlayerByUserId(source.UserId)
end

-- Mengembalikan false bila pemain terlalu cepat mengulang perintah.
local function allowed(player: Player): boolean
	local now = os.clock()
	if now - (lastCommandAt[player] or 0) < FlyConfig.COMMAND_COOLDOWN then
		return false
	end
	lastCommandAt[player] = now
	return true
end

local function makeCommand(name: string, alias: string, handler: (Player, string) -> ())
	local command = Instance.new("TextChatCommand")
	command.Name = name
	command.PrimaryAlias = alias
	command.Parent = TextChatService
	command.Triggered:Connect(function(source: TextSource, text: string)
		local player = playerFrom(source)
		if player and allowed(player) then
			handler(player, text)
		end
	end)
end

makeCommand("FlyCommand", "/fly", function(player)
	local enabled = not player:GetAttribute(FlyConfig.ENABLED)
	player:SetAttribute(FlyConfig.ENABLED, enabled)
	if enabled then
		local speed = player:GetAttribute(FlyConfig.SPEED) :: number
		notify(player, `Mode terbang aktif (kecepatan {speed}). Tekan E untuk terbang atau mendarat, /flyspeed <angka> untuk kecepatan.`)
	else
		notify(player, "Mode terbang dimatikan.")
	end
end)

makeCommand("FlySpeedCommand", "/flyspeed", function(player, text)
	local argument = string.match(text, "^%S+%s+(%S+)")
	local speed = if argument then tonumber(argument) else nil
	if not speed or speed ~= speed then
		notify(player, `Pakai: /flyspeed <angka {FlyConfig.MIN_SPEED}-{FlyConfig.MAX_SPEED}>`)
		return
	end
	local clamped = math.floor(math.clamp(speed, FlyConfig.MIN_SPEED, FlyConfig.MAX_SPEED) + 0.5)
	player:SetAttribute(FlyConfig.SPEED, clamped)
	if clamped ~= speed then
		notify(player, `Kecepatan terbang diatur ke {clamped} (batas {FlyConfig.MIN_SPEED}-{FlyConfig.MAX_SPEED}).`)
	else
		notify(player, `Kecepatan terbang: {clamped}`)
	end
end)

local function setup(player: Player)
	player:SetAttribute(FlyConfig.ENABLED, false)
	player:SetAttribute(FlyConfig.SPEED, FlyConfig.DEFAULT_SPEED)
	-- Setelah mati dan respawn, pemain kembali berjalan normal.
	player.CharacterAdded:Connect(function()
		player:SetAttribute(FlyConfig.ENABLED, false)
	end)
end

Players.PlayerAdded:Connect(setup)
for _, player in Players:GetPlayers() do
	setup(player)
end
Players.PlayerRemoving:Connect(function(player)
	lastCommandAt[player] = nil
	noticeCount[player] = nil
end)
