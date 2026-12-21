-- Offline Luau harness. Insert module sources before running.
local Rupiah = (function()
	-- RUPIAH
end)()

local stored = { Balance = 123456, Playtime = 321 }
local player = { UserId = 42 }
function player:GetAttribute(key)
	return self[key]
end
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
local script = { Parent = { EconomyService = economy } }
local shop = (function()
	-- SHOP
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
	local balance = player.Rupiah
	assert(shop.request(player, "Buy").error == "Unavailable" and player.Rupiah == balance)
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
economy.closeSession(player)
stored = nil
assert(economy.openSession(player))
assert(not shop.request(player, "Sync").owned and player.Rupiah == 100000)
assert(shop.request(player, "Wear").wearing == false)
assert(shop.request(player, "Buy").owned and player.Rupiah == 40000)
assert(shop.request(player, "Wear").wearing)
assert(not shop.request(player, "Remove").wearing)
economy.closeSession(player)
assert(economy.openSession(player))
assert(shop.request(player, "Wear").wearing and player.Rupiah == 40000)
assert(not shop.request(player, "Remove").wearing)
assert(economy.add(player, 20000))
assert(shop.request(player, "Buy").error == "Owned" and player.Rupiah == 60000)
economy.closeSession(player)
stored = nil
assert(economy.openSession(player) and economy.trySpend(player, 40001))
assert(shop.request(player, "Buy").error == "Insufficient" and player.Rupiah == 59999)
assert(not shop.request(player, "Sync").owned)
-- The server catalog gates the bag at 60 reputation and never grants it for access.
assert(shop.request(player, "Sync").items.bag.locked)
assert(shop.request(player, "Buy", "bag").error == "Reputation" and player.Rupiah == 59999)
assert(economy.award(player, 1, 1))
assert(shop.request(player, "Sync").items.bag.locked)
assert(economy.award(player, 1, 59))
local catalog = shop.request(player, "Sync").items
assert(not catalog.bag.locked and not catalog.bag.owned and player.Rupiah == 60001)
assert(shop.request(player, "Buy", "bag").error == "Insufficient" and player.Rupiah == 60001)
assert(economy.add(player, 500000))
assert(shop.request(player, "Buy", "headphones").owned)
assert(shop.request(player, "Buy", "bag").owned)
economy.closeSession(player)
assert(economy.openSession(player))
assert(shop.request(player, "Sync").items.headphones.owned and shop.request(player, "Sync").items.bag.owned)
economy.closeSession(player)
assert(economy.openSession(player))
assert(shop.request(player, "Wear", "headphones").wearing)
assert(shop.request(player, "Wear", "bag").wearing)
local wearing = shop.request(player, "Sync").items
assert(wearing.headphones.wearing and wearing.bag.wearing and not wearing.glasses.owned)
assert(shop.request(player, "Remove", "headphones").wearing == false)
wearing = shop.request(player, "Sync").items
assert(wearing.bag.wearing and not wearing.headphones.wearing)
local beforeFailed = player.Rupiah
assert(shop.request(player, "Buy", "unknown").error == "Invalid" and player.Rupiah == beforeFailed)
assert(shop.request(player, "Buy", "bag").error == "Owned" and player.Rupiah == beforeFailed)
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
