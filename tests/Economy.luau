-- Offline Luau harness. Insert module sources at the two markers before running.
local Rupiah = (function()
	-- RUPIAH
end)()

local stored = { Balance = 123456, Playtime = 321 }
local player = { UserId = 42 }
function player:SetAttribute(key, value)
	self[key] = value
end

local services = {
	RunService = { IsStudio = function() return true end },
	ReplicatedStorage = { Shared = { Rupiah = Rupiah } },
	HttpService = { GenerateGUID = function() return "session" end },
	DataStoreService = { GetDataStore = function()
		return { UpdateAsync = function(_, _, transform)
			local result = transform(stored and table.clone(stored))
			if result then stored = result end
		end }
	end },
}
local Instance = { new = function() return {} end }
local game = { GetService = function(_, name) return services[name] end }
local require = function(module) return module end
local warn = print
local autosave
local task = {
	spawn = function(callback) autosave = coroutine.create(callback) end,
	wait = coroutine.yield,
}
local economy = (function()
	-- SERVICE
end)()

assert(economy.openSession(player))
assert(player.RupiahStatus == "Ready" and player.Rupiah == 123456)
assert(math.floor(economy.getPlaytime(player)) == 321)
assert(player.CreatorReputation == 0, "legacy reputation")
assert(next(economy.getCollection(player)) == nil)

economy.closeSession(player)
stored = nil
assert(economy.openSession(player) and player.Rupiah == 100000)
assert(economy.award(player, 52000, 25))
assert(economy.tryPurchase(player, "glasses", 60000, 0))
assert(not economy.tryPurchase(player, "glasses", 60000, 0))
assert(not economy.tryPurchase(player, "bag", 100, 60))
economy.getCollection(player).bag = true
economy.closeSession(player)
assert(economy.openSession(player))
assert(player.Rupiah == 92000 and player.CreatorReputation == 25)
assert(economy.getCollection(player).glasses and not economy.getCollection(player).bag)
assert(economy.isReady(player))
assert(economy.add(player, 5000))
assert(coroutine.resume(autosave))
assert(coroutine.resume(autosave))
stored.LockId = "other"
assert(coroutine.resume(autosave))
assert(player.RupiahStatus == "Temporary")
local function blocked()
	assert(not economy.isReady(player))
	assert(not economy.award(player, 8000, 0))
	assert(not economy.tryPurchase(player, "bag", 10, 0))
	assert(not economy.trySpend(player, 10))
end
blocked()
economy.closeSession(player)
local loading = coroutine.create(economy.openSession)
assert(coroutine.resume(loading, player))
assert(player.RupiahStatus == "Loading")
blocked()
stored.LockId = nil
assert(coroutine.resume(loading))
assert(player.Rupiah == 97000 and player.CreatorReputation == 25)
assert(economy.getCollection(player).glasses)
assert(Rupiah.progressText("Loading", 0) == "Memuat data\nTransaksi ditunda")
assert(Rupiah.progressText("Ready", 25) == "Reputasi 25\nPenyimpanan aktif")
assert(Rupiah.progressText("Temporary", 25) == "Reputasi 25  |  Tidak disimpan\nTransaksi ditunda")

-- Exercise the real passive salary loop with a simulated minute.
economy.closeSession(player)
stored = nil
local joined
services.Players = {
	PlayerAdded = { Connect = function(_, callback) joined = callback end },
	PlayerRemoving = { Connect = function() end },
	GetPlayers = function() return {} end,
}
game.BindToClose = function() end
local script = { Parent = { EconomyService = economy } }
local Enum = { PlayerPresence = { Connected = "Connected" } }
player.Parent = services.Players
player.Presence = "Connected"
do
	-- SALARY
end
local salary = coroutine.create(joined)
local ok, seconds = coroutine.resume(salary, player)
assert(ok and seconds == 60 and player.Rupiah == 100000)
assert(coroutine.resume(salary))
assert(player.Rupiah == 105000)
