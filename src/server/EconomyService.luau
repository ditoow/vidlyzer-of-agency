--!strict
-- Pemilik tunggal saldo Rupiah. Sistem lain (toko, pekerjaan) mengubah saldo lewat modul ini.
--
-- Setiap sesi mengunci data pemain di DataStore (LockId) supaya dua server tidak saling
-- menimpa saldo. Sesi yang gagal memuat data berstatus "Temporary" dan tidak pernah menyimpan.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Rupiah = require(ReplicatedStorage.Shared.Rupiah)

local STARTING_BALANCE = 100_000
local MAX_BALANCE = 999_999_999_999_999 -- masih presisi sebagai double

local STORE_NAME = if RunService:IsStudio() then "PlayerEconomy_Studio" else "PlayerEconomy"
local AUTOSAVE_INTERVAL = 180
local MAX_ATTEMPTS = 4
local LOCK_RETRY_DELAY = 3
local MAX_LOCK_WAITS = 8 -- setelah ini kunci dianggap milik server yang mati dan diambil alih
local SHUTDOWN_TIMEOUT = 28

type Collection = { [string]: boolean }
type SavedData = {
	Balance: number,
	LockId: string?,
	Playtime: number?,
	Reputation: number?,
	Collection: Collection?,
}

local function validCollection(items: any): boolean
	if type(items) ~= "table" then
		return false
	end
	for id, owned in items do
		if type(id) ~= "string" or id == "" or owned ~= true then
			return false
		end
	end
	return true
end

type Session = {
	player: Player,
	key: string,
	lockId: string,
	balance: number,
	reputation: number,
	collection: Collection,
	playtimeBase: number, -- detik bermain yang sudah tersimpan sebelum sesi ini
	joinedAt: number, -- os.clock() saat data selesai dimuat
	status: Rupiah.Status,
	ownsLock: boolean,
	saving: boolean,
	closing: boolean,
	leaderstat: IntValue?,
}

local EconomyService = {}

local sessions: { [Player]: Session } = {}
local store: DataStore? = nil

local function getStore(): DataStore
	local current = store
	if not current then
		current = DataStoreService:GetDataStore(STORE_NAME)
		store = current
	end
	return current :: DataStore
end

local function isValidBalance(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value <= MAX_BALANCE and value % 1 == 0
end

local function isValidPlaytime(value: unknown): boolean
	return type(value) == "number" and value >= 0 and value < 1e10
end

local function sessionSeconds(session: Session): number
	return os.clock() - session.joinedAt
end

local function assertValidAmount(amount: number)
	assert(isValidBalance(amount) and amount > 0, "Nominal Rupiah harus bilangan bulat positif")
end

local function backoff(attempt: number)
	task.wait(2 ^ (attempt - 1) + math.random())
end

local function setBalance(session: Session, balance: number)
	session.balance = balance
	session.player:SetAttribute(Rupiah.BALANCE_ATTRIBUTE, balance)
	if session.leaderstat then
		session.leaderstat.Value = balance
	end
end

local function setStatus(session: Session, status: Rupiah.Status)
	session.status = status
	session.player:SetAttribute(Rupiah.STATUS_ATTRIBUTE, status)
end

-- Mengambil saldo dan total waktu bermain sekaligus mengunci data.
-- Mengembalikan nil kalau gagal atau pemain keluar.
local function loadBalance(session: Session): (number?, number)
	local failures = 0
	local lockWaits = 0

	while not session.closing do
		local balance: number? = nil
		local playtime = 0
		local reputation = 0
		local collection: Collection = {}
		local corrupt = false

		local ok, err = pcall(function()
			getStore():UpdateAsync(session.key, function(stored: any)
				balance = nil
				corrupt = false

				local data: SavedData = if stored == nil then { Balance = STARTING_BALANCE } else stored
				if type(data) ~= "table" or not isValidBalance(data.Balance)
					or (data.Reputation ~= nil and not isValidBalance(data.Reputation))
					or (data.Collection ~= nil and not validCollection(data.Collection))
				then
					corrupt = true
					return nil
				end

				local lockedElsewhere = data.LockId ~= nil and data.LockId ~= session.lockId
				if lockedElsewhere and lockWaits < MAX_LOCK_WAITS then
					return nil
				end

				balance = data.Balance
				reputation = data.Reputation or 0
				collection = table.clone(data.Collection or {})
				playtime = if isValidPlaytime(data.Playtime) then data.Playtime :: number else 0
				data.LockId = session.lockId
				return data, { session.player.UserId }
			end)
		end)

		if not ok then
			failures += 1
			warn(`[Economy] Gagal memuat {session.key} ({failures}/{MAX_ATTEMPTS}): {err}`)
			if failures >= MAX_ATTEMPTS then
				return nil, 0
			end
			backoff(failures)
		elseif corrupt then
			warn(`[Economy] Data {session.key} tidak valid dan dibiarkan apa adanya`)
			return nil, 0
		elseif balance then
			session.reputation = reputation
			session.collection = collection
			session.ownsLock = true
			return balance, playtime
		else
			lockWaits += 1
			task.wait(LOCK_RETRY_DELAY)
		end
	end

	return nil, 0
end

local function save(session: Session, release: boolean)
	while session.saving do
		task.wait()
	end
	if not session.ownsLock then
		return
	end
	session.saving = true

	local attempts = if release then MAX_ATTEMPTS else 1
	for attempt = 1, attempts do
		local lostLock = false
		local ok, err = pcall(function()
			getStore():UpdateAsync(session.key, function(stored: any)
				lostLock = type(stored) ~= "table" or stored.LockId ~= session.lockId
				if lostLock then
					return nil
				end
				stored.Balance = session.balance
				stored.Reputation = session.reputation
				stored.Collection = table.clone(session.collection)
				stored.Playtime = math.floor(session.playtimeBase + sessionSeconds(session))
				stored.LockId = if release then nil else session.lockId
				return stored, { session.player.UserId }
			end)
		end)

		if ok then
			if lostLock then
				session.ownsLock = false
				-- Saat melepas kunci, percobaan sebelumnya bisa saja sudah berhasil walau melapor error.
				if not release then
					warn(`[Economy] Kunci {session.key} diambil server lain, sesi ini berhenti menyimpan`)
					setStatus(session, "Temporary")
				end
			elseif release then
				session.ownsLock = false
			end
			break
		end

		warn(`[Economy] Gagal menyimpan {session.key} ({attempt}/{attempts}): {err}`)
		if attempt < attempts then
			backoff(attempt)
		end
	end

	session.saving = false
end

local function createLeaderstat(session: Session)
	local folder = Instance.new("Folder")
	folder.Name = "leaderstats"

	local value = Instance.new("IntValue")
	value.Name = "Rupiah"
	value.Value = session.balance
	value.Parent = folder

	session.leaderstat = value
	folder.Parent = session.player
end

local function startAutosave(session: Session)
	task.spawn(function()
		-- Jeda awal acak supaya penyimpanan semua pemain tidak menumpuk di waktu yang sama.
		task.wait(math.random() * AUTOSAVE_INTERVAL)
		while not session.closing and session.ownsLock do
			save(session, false)
			task.wait(AUTOSAVE_INTERVAL)
		end
	end)
end

-- Memuat saldo pemain. Yield sampai selesai; true kalau pemain siap bermain.
function EconomyService.openSession(player: Player): boolean
	if sessions[player] then
		return false
	end

	local session: Session = {
		player = player,
		key = `User_{player.UserId}`,
		lockId = HttpService:GenerateGUID(false),
		balance = 0,
		reputation = 0,
		collection = {},
		playtimeBase = 0,
		joinedAt = os.clock(),
		status = "Loading",
		ownsLock = false,
		saving = false,
		closing = false,
		leaderstat = nil,
	}
	sessions[player] = session
	setStatus(session, "Loading")

	local balance, playtime = loadBalance(session)
	session.playtimeBase = playtime
	session.joinedAt = os.clock()

	if session.closing then
		if balance then
			session.balance = balance
			save(session, true)
		end
		sessions[player] = nil
		return false
	end

	-- Saldo harus terpasang sebelum status, karena klien mulai menampilkan saat status berubah.
	setBalance(session, balance or STARTING_BALANCE)
	createLeaderstat(session)
	player:SetAttribute(Rupiah.REPUTATION_ATTRIBUTE, session.reputation)
	setStatus(session, if balance then "Ready" else "Temporary")
	if balance then
		startAutosave(session)
	end
	return true
end

-- Menyimpan saldo terakhir dan melepas kunci. Aman dipanggil lebih dari sekali.
function EconomyService.closeSession(player: Player)
	local session = sessions[player]
	if not session or session.closing then
		return
	end
	session.closing = true
	if session.status == "Loading" then
		return -- openSession yang membereskan begitu pemuatannya selesai
	end
	save(session, true)
	sessions[player] = nil
end

-- Dipanggil dari BindToClose.
function EconomyService.closeAll()
	for player in sessions do
		task.spawn(EconomyService.closeSession, player)
	end
	local deadline = os.clock() + SHUTDOWN_TIMEOUT
	while next(sessions) and os.clock() < deadline do
		task.wait()
	end
end

local function getActiveSession(player: Player): Session?
	local session = sessions[player]
	if not session or session.closing or session.status == "Loading" then
		return nil
	end
	return session
end

-- nil selama saldo belum dimuat.
function EconomyService.getBalance(player: Player): number?
	local session = getActiveSession(player)
	return if session then session.balance else nil
end

-- Total detik bermain (semua sesi) dan detik sesi ini; nil selama data belum dimuat.
function EconomyService.getPlaytime(player: Player): (number?, number?)
	local session = getActiveSession(player)
	if not session then
		return nil, nil
	end
	local current = sessionSeconds(session)
	return session.playtimeBase + current, current
end

-- false kalau saldo belum dimuat atau pemain sudah keluar.
function EconomyService.add(player: Player, amount: number): boolean
	assertValidAmount(amount)
	local session = getActiveSession(player)
	if not session then
		return false
	end
	setBalance(session, math.min(session.balance + amount, MAX_BALANCE))
	return true
end

-- false (tanpa perubahan) kalau saldo tidak cukup.
function EconomyService.trySpend(player: Player, amount: number): boolean
	assertValidAmount(amount)
	local session = getActiveSession(player)
	if not session or session.status ~= "Ready" or session.balance < amount then
		return false
	end
	setBalance(session, session.balance - amount)
	return true
end

-- Periksa sebelum menerima proyek atau menjadi model berbayar.
function EconomyService.isReady(player: Player): boolean
	local session = getActiveSession(player)
	return session ~= nil and session.status == "Ready"
end

function EconomyService.getReputation(player: Player): number?
	local session = getActiveSession(player)
	return if session then session.reputation else nil
end

function EconomyService.getCollection(player: Player): Collection?
	local session = getActiveSession(player)
	return if session then table.clone(session.collection) else nil
end

-- Nominal, syarat dan ID berasal dari aturan proyek/katalog di server.
function EconomyService.award(player: Player, amount: number, reputation: number): boolean
	assertValidAmount(amount)
	assert(isValidBalance(reputation))
	local session = getActiveSession(player)
	if not session or session.status ~= "Ready" or session.reputation + reputation > MAX_BALANCE then
		return false
	end
	session.reputation += reputation
	setBalance(session, math.min(session.balance + amount, MAX_BALANCE))
	player:SetAttribute(Rupiah.REPUTATION_ATTRIBUTE, session.reputation)
	return true
end

function EconomyService.tryPurchase(player: Player, id: string, price: number, requiredReputation: number): boolean
	assertValidAmount(price)
	assert(id ~= "" and isValidBalance(requiredReputation))
	local session = getActiveSession(player)
	if not session or session.status ~= "Ready" or session.collection[id]
		or session.reputation < requiredReputation or session.balance < price
	then
		return false
	end
	session.collection[id] = true
	setBalance(session, session.balance - price)
	return true
end

return EconomyService
