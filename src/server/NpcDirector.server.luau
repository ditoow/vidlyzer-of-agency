--!strict
-- Mengatur keseharian NPC: ngopi berdua di bawah, kerja, menonton TV, dan membaca di atas.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local NpcActor = require(script.Parent.NpcActor)
local NpcScript = require(ReplicatedStorage.Shared.NpcScript)

type Actor = NpcActor.Actor

local QUEUE_SPACING = 3.4
local DIRECTOR_INTERVAL = 2

-- Ujung jalan di sisi barat dan timur, tempat NPC datang dan pulang.
local STREET_ENDS = { Vector3.new(-67, 1.1, 5), Vector3.new(55, 1.1, 5) }

local world = workspace:WaitForChild("VidlyAgency")
local cafe = world:WaitForChild("02 Cafe")
local barista = cafe:WaitForChild("VidlyBarista")
local register = cafe:WaitForChild("Retro espresso"):WaitForChild("Register") :: BasePart
local rng = Random.new()

local function pick<T>(list: { T }): T
	return list[rng:NextInteger(1, #list)]
end

local function shuffled<T>(list: { T }): { T }
	local copy = table.clone(list)
	rng:Shuffle(copy)
	return copy
end

local function pause(range: NumberRange)
	task.wait(rng:NextNumber(range.Min, range.Max))
end

PhysicsService:RegisterCollisionGroup(NpcActor.COLLISION_GROUP)
PhysicsService:CollisionGroupSetCollidable(NpcActor.COLLISION_GROUP, NpcActor.COLLISION_GROUP, false)
CollectionService:AddTag(barista, NpcScript.SPEAKER_TAG)

-- Tandai furnitur supaya rute tidak memotong lewat atas meja dan kursi.
local FURNITURE_NAMES = { chair = true, sofa = true, bean = true, Edge = true, ["Reading table"] = true }
for _, part in world:GetDescendants() do
	if part:IsA("BasePart") and (part:IsA("Seat") or FURNITURE_NAMES[part.Name]) then
		local modifier = Instance.new("PathfindingModifier")
		modifier.Label = NpcActor.FURNITURE_LABEL
		modifier.Parent = part
	end
end

local function findStairs(): NpcActor.Stairs
	local steps = world:WaitForChild("01 Structure"):WaitForChild("Sunflower stairs")
	local first = steps:WaitForChild("Step 01") :: BasePart
	local last = steps:WaitForChild("Step 30") :: BasePart
	local direction = ((last.Position - first.Position) * Vector3.new(1, 0, 1)).Unit
	return {
		bottom = first.Position - direction * 2.6 + Vector3.new(0, 1, 0),
		top = last.Position + direction * 2 + Vector3.new(0, 1.4, 0),
	}
end

-- Kursi ------------------------------------------------------------------------------------

local claimed: { [Seat]: Actor } = {}

local function isFree(seat: Seat): boolean
	return claimed[seat] == nil and seat.Occupant == nil and not seat.Disabled
end

local function releaseSeats(actor: Actor)
	for seat, owner in claimed do
		if owner == actor then
			claimed[seat] = nil
		end
	end
end

local function modelsIn(folderName: string, prefix: string): { Instance }
	local found = {}
	local folder = world:FindFirstChild(folderName)
	if folder then
		for _, model in folder:GetChildren() do
			if string.sub(model.Name, 1, #prefix) == prefix then
				table.insert(found, model)
			end
		end
	end
	return found
end

-- Semua kursi di model yang namanya berawalan salah satu prefix.
local function seatsIn(folderName: string, prefixes: { string }): { Seat }
	local seats: { Seat } = {}
	for _, prefix in prefixes do
		for _, model in modelsIn(folderName, prefix) do
			for _, seat in model:GetDescendants() do
				if seat:IsA("Seat") then
					table.insert(seats, seat)
				end
			end
		end
	end
	return seats
end

-- Duduk di salah satu kursi kosong; pindah ke pilihan lain bila keburu diambil pemain.
local function takeSeat(actor: Actor, seats: { Seat }): boolean
	for _, seat in shuffled(seats) do
		if isFree(seat) then
			claimed[seat] = actor
			if actor:sitAt(seat) then
				return true
			end
			claimed[seat] = nil
		end
	end
	return false
end

-- Meja berdua yang kedua kursinya masih kosong.
local function freeTable(): { Seat }?
	local tables: { { Seat } } = {}
	for _, folderName in { "02 Cafe", "03 Terrace" } do
		for _, model in modelsIn(folderName, "Bistro") do
			local seats: { Seat } = {}
			for _, seat in model:GetDescendants() do
				if seat:IsA("Seat") and isFree(seat) then
					table.insert(seats, seat)
				end
			end
			if #seats == 2 then
				table.insert(tables, seats)
			end
		end
	end
	return if #tables > 0 then pick(tables) else nil
end

-- Memesan ----------------------------------------------------------------------------------

local queue: { Actor } = {}
local baristaSayCount = 0

local function baristaSays(text: string)
	baristaSayCount += 1
	barista:SetAttribute(NpcScript.SAY_ATTRIBUTE, `{baristaSayCount}|{text}`)
end

local function queueSpot(index: number): Vector3
	return Vector3.new(register.Position.X, 2.1, register.Position.Z + 3.6 + (index - 1) * QUEUE_SPACING)
end

local function leaveQueue(actor: Actor)
	local index = table.find(queue, actor)
	if index then
		table.remove(queue, index)
	end
end

local function orderCoffee(actor: Actor)
	table.insert(queue, actor)
	local stoodAt = 0
	while stoodAt ~= 1 do
		local index = table.find(queue, actor) :: number
		if index ~= stoodAt then
			stoodAt = index
			actor:walkTo(queueSpot(index))
			actor:face(register.Position)
		else
			task.wait(0.3)
		end
	end

	task.wait(0.6)
	actor:say(pick(NpcScript.orders))
	task.wait(2.6)
	baristaSays(pick(NpcScript.baristaReplies))
	pause(NumberRange.new(5, 7))
	baristaSays(pick(NpcScript.baristaServes))
	actor:hold("Cup")
	task.wait(1.4)
	leaveQueue(actor)
end

-- Kegiatan ---------------------------------------------------------------------------------

-- Menjalankan aksi untuk semua tokoh sekaligus dan menunggu semuanya selesai.
local function together(actors: { Actor }, action: (Actor, number) -> ())
	local waiting = #actors
	local failure: string? = nil
	for index, actor in actors do
		task.spawn(function()
			local ok, err = pcall(action, actor, index)
			if not ok then
				failure = tostring(err)
			end
			waiting -= 1
		end)
	end
	while waiting > 0 do
		task.wait(0.2)
	end
	if failure then
		error(failure, 0)
	end
end

local function chat(actors: { Actor }, conversation: { NpcScript.Line })
	for _, line in conversation do
		for index, actor in actors do
			actor:setPose(if index == line.speaker then "Talk" else "Listen")
		end
		actors[line.speaker]:say(line.text)
		task.wait(2.2 + #line.text * 0.045)
	end
	for _, actor in actors do
		actor:setPose("Relax")
	end
end

local function sitTogether(actors: { Actor }): boolean
	for _ = 1, 4 do
		local seats = freeTable()
		if not seats then
			return false
		end
		for index, seat in seats do
			claimed[seat] = actors[index]
		end
		local seatedCount = 0
		together(actors, function(actor, index)
			task.wait((index - 1) * 0.8)
			if actor:sitAt(seats[index]) then
				seatedCount += 1
			end
		end)
		if seatedCount == #actors then
			return true
		end
		for _, actor in actors do
			actor:stand()
			releaseSeats(actor)
		end
	end
	return false
end

local function coffeeDate(actors: { Actor })
	together(actors, function(actor, index)
		task.wait((index - 1) * 1.6)
		orderCoffee(actor)
		-- Yang selesai duluan menunggu temannya di samping antrean.
		if index == 1 then
			actor:walkTo(queueSpot(2) + Vector3.new(6, 0, 0))
		end
	end)
	if not sitTogether(actors) then
		return
	end
	for _, actor in actors do
		actor:placeCup()
		actor:setPose("Relax")
	end
	local talks = shuffled(NpcScript.conversations)
	for index = 1, rng:NextInteger(3, 4) do
		pause(NumberRange.new(4, 8))
		chat(actors, talks[index])
	end
	pause(NumberRange.new(4, 7))
	actors[1]:say(pick(NpcScript.goodbyes))
	task.wait(2)
end

local function soloStay(actor: Actor, seats: { Seat }, pose: string, lines: { string }, stay: NumberRange)
	if not takeSeat(actor, seats) then
		return
	end
	if pose == "Type" then
		actor:placeCup()
	elseif pose == "Read" then
		actor:hold("Book")
	end
	actor:setPose(if pose == "Watch" and actor.prop then "WatchCup" else pose)
	local finish = os.clock() + rng:NextNumber(stay.Min, stay.Max)
	while os.clock() < finish do
		pause(NumberRange.new(14, 26))
		actor:say(pick(lines))
	end
	task.wait(2)
end

type Activity = {
	size: number, -- jumlah tokoh yang dibutuhkan
	limit: number, -- berapa banyak yang boleh berjalan bersamaan
	running: number,
	run: (actors: { Actor }, seeded: boolean) -> (),
}

local activities: { [string]: Activity } = {
	coffee = {
		size = 2,
		limit = 1,
		running = 0,
		run = function(actors)
			coffeeDate(actors)
		end,
	},
	work = {
		size = 1,
		limit = 2,
		running = 0,
		run = function(actors, seeded)
			if not seeded then
				orderCoffee(actors[1])
			end
			local seats = seatsIn("04 Studio", { "Desk", "Window bar", "Team" })
			soloStay(actors[1], seats, "Type", NpcScript.workLines, NpcScript.stay.work)
		end,
	},
	watch = {
		size = 1,
		limit = 2,
		running = 0,
		run = function(actors, seeded)
			if not seeded and rng:NextNumber() < 0.6 then
				orderCoffee(actors[1])
			end
			local seats = seatsIn("09 Lounge", { "Chill Corner" })
			soloStay(actors[1], seats, "Watch", NpcScript.watchLines, NpcScript.stay.watch)
		end,
	},
	read = {
		size = 1,
		limit = 1,
		running = 0,
		run = function(actors)
			local seats = seatsIn("09 Lounge", { "Book club" })
			soloStay(actors[1], seats, "Read", NpcScript.readLines, NpcScript.stay.read)
		end,
	},
}

-- Sutradara --------------------------------------------------------------------------------

local actorsFolder = Instance.new("Folder")
actorsFolder.Name = "VidlyNpcs"
actorsFolder.Parent = workspace

-- Ujung jalan yang paling jauh dari pemain, supaya NPC tidak muncul di depan mata.
local function quietStreetEnd(): Vector3
	local best, bestDistance = STREET_ENDS[1], -1
	for _, position in shuffled(STREET_ENDS) do
		local nearest = math.huge
		for _, player in Players:GetPlayers() do
			local character = player.Character
			if character then
				nearest = math.min(nearest, (character:GetPivot().Position - position).Magnitude)
			end
		end
		if nearest > bestDistance then
			best, bestDistance = position, nearest
		end
	end
	return best
end

local idle: { Actor } = {}
local lastActivity: { [Actor]: string } = {}

local function goHome(actor: Actor)
	leaveQueue(actor)
	actor:stand()
	actor:drop()
	releaseSeats(actor)
	if actor.model.Parent then
		actor:walkTo(quietStreetEnd() + Vector3.new(0, 1, rng:NextNumber(-3, 3)))
	end
	actor:leaveWorld()
end

local function start(name: string, actors: { Actor }, seedAt: Vector3?)
	local activity = activities[name]
	activity.running += 1
	for _, actor in actors do
		table.remove(idle, table.find(idle, actor) :: number)
		lastActivity[actor] = name
	end
	task.spawn(function()
		local ok, err = pcall(function()
			local origin = seedAt or quietStreetEnd()
			for index, actor in actors do
				actor:enter(origin + Vector3.new(0, 0, (index - 1) * 3), actorsFolder)
			end
			activity.run(actors, seedAt ~= nil)
		end)
		if not ok then
			warn(`[NpcDirector] Kegiatan {name} berhenti: {err}`)
		end
		activity.running -= 1
		for index, actor in actors do
			task.delay((index - 1) * 1.2, function()
				local homeOk, homeErr = pcall(goHome, actor)
				if not homeOk then
					warn(`[NpcDirector] {actor.name} gagal pulang: {homeErr}`)
					actor:leaveWorld()
				end
				pause(NpcScript.away)
				table.insert(idle, actor)
			end)
		end
	end)
end

local function chooseSolo(actor: Actor): string?
	local options = {}
	for name, activity in activities do
		if activity.size == 1 and activity.running < activity.limit and lastActivity[actor] ~= name then
			table.insert(options, name)
		end
	end
	return if #options > 0 then pick(options) else nil
end

local stairs = findStairs()
for _, member in NpcScript.cast do
	local ok, result = pcall(NpcActor.new, member, stairs)
	if ok then
		table.insert(idle, result)
	else
		warn(`[NpcDirector] {member.name} gagal dimuat: {result}`)
	end
end
rng:Shuffle(idle)

-- Saat server baru menyala, lantai atas langsung berpenghuni.
if #idle >= 4 then
	start("work", { idle[1] }, stairs.top + Vector3.new(-4, -0.9, 0))
	start("watch", { idle[1] }, stairs.top + Vector3.new(-8, -0.9, 0))
end

while true do
	if activities.coffee.running < activities.coffee.limit then
		if #idle >= 2 then
			local pair = shuffled(idle)
			start("coffee", { pair[1], pair[2] })
		end
	elseif #idle >= 1 then
		local actor = pick(idle)
		local name = chooseSolo(actor)
		if name then
			start(name, { actor })
			pause(NumberRange.new(6, 14))
		end
	end
	task.wait(DIRECTOR_INTERVAL)
end
