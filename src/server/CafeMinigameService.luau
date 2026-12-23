--!strict
-- Service server-authoritative untuk minigame meracik & menjual minuman di 02 Cafe.
-- Terintegrasi langsung dengan EconomyService dan Rupiah milik Agency Of Vidlyzer.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CafeDrinks = require(Shared:WaitForChild("CafeDrinks"))
local NpcScript = require(Shared:WaitForChild("NpcScript"))
local Rupiah = require(Shared:WaitForChild("Rupiah"))
local EconomyService = require(script.Parent:WaitForChild("EconomyService"))

type ActiveBrew = {
	id: number,
	drink: CafeDrinks.DrinkDefinition,
	stepIndex: number,
	stepStartServerTime: number,
	targetCenter: number,
	stepGrades: { CafeDrinks.QualityTier },
}

type CraftedDrink = {
	id: number,
	drink: CafeDrinks.DrinkDefinition,
	quality: CafeDrinks.QualityTier,
	label: string,
	multiplier: number,
	basePrice: number,
	createdAt: number,
	tool: Tool?,
}

export type OrderState = {
	id: number,
	drinkId: string,
	drinkName: string,
	buyerName: string,
	line: string,
	bonus: number,
	expiresAt: number,
}

local CafeMinigameService = {}

local activeBrews: { [Player]: ActiveBrew } = {}
local craftedDrinks: { [Player]: CraftedDrink } = {}
local lastActionAt: { [Player]: number } = {}
local inFlight: { [Player]: boolean } = {}
local charConns: { [Player]: RBXScriptConnection } = {}
local brewSerial = 0
local orderSerial = 0
local currentOrder: OrderState? = nil
local orderListeners: { (OrderState) -> () } = {}

local espressoPart: BasePart? = nil
local registerPart: BasePart? = nil
local orderLoopStarted = false

local rng = Random.new()

local FALLBACK_BUYERS = { "Kak Dito", "Nadia", "Raka", "Tessa", "Bima", "Salsa" }

local function pickBuyerName(): string
	local cast = NpcScript and NpcScript.cast
	if type(cast) == "table" and #cast > 0 then
		local entry = cast[rng:NextInteger(1, #cast)]
		if type(entry) == "table" and type(entry.displayName) == "string" and entry.displayName ~= "" then
			return entry.displayName
		elseif type(entry) == "table" and type(entry.name) == "string" and entry.name ~= "" then
			return entry.name
		end
	end
	return FALLBACK_BUYERS[rng:NextInteger(1, #FALLBACK_BUYERS)]
end

local function isNearPart(player: Player, target: BasePart?): boolean
	if not target then
		return true
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root or not root:IsA("BasePart") then
		return false
	end
	return (root.Position - target.Position).Magnitude <= CafeDrinks.MAX_INTERACT_DISTANCE
end

local function checkCooldown(player: Player): boolean
	local now = os.clock()
	local prev = lastActionAt[player] or 0
	if now - prev < CafeDrinks.ACTION_COOLDOWN then
		return false
	end
	lastActionAt[player] = now
	return true
end

local function pickTargetCenter(): number
	return rng:NextNumber(0.32, 0.72)
end

local function isCafeDrinkTool(inst: Instance): boolean
	return inst:IsA("Tool") and inst:GetAttribute("VidlyCafeDrink") == true
end

local function hasPlayerDrinkTool(player: Player, record: CraftedDrink?): boolean
	if record and record.tool and record.tool.Parent then
		local char = player.Character
		local bp = player:FindFirstChildOfClass("Backpack")
		if (char and record.tool:IsDescendantOf(char)) or (bp and record.tool:IsDescendantOf(bp)) then
			return true
		end
	end
	local char = player.Character
	if char then
		for _, child in char:GetChildren() do
			if isCafeDrinkTool(child) then
				return true
			end
		end
	end
	local bp = player:FindFirstChildOfClass("Backpack")
	if bp then
		for _, child in bp:GetChildren() do
			if isCafeDrinkTool(child) then
				return true
			end
		end
	end
	return false
end

local function destroyPlayerDrinkTool(player: Player, record: CraftedDrink?)
	-- Unequip terlebih dahulu bila yang sedang dipegang adalah gelas kafe agar hotbar/client tidak menyisakan ghost slot.
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if character and humanoid then
		local holdingCafeDrink = false
		for _, child in character:GetChildren() do
			if isCafeDrinkTool(child) or (record and child == record.tool) then
				holdingCafeDrink = true
				break
			end
		end
		if holdingCafeDrink then
			pcall(function()
				humanoid:UnequipTools()
			end)
		end
	end

	local function purgeContainer(container: Instance?)
		if not container then
			return
		end
		for _, child in container:GetChildren() do
			if isCafeDrinkTool(child) or (record and child == record.tool) then
				child.Parent = nil
				child:Destroy()
			end
		end
	end

	purgeContainer(character)
	purgeContainer(player:FindFirstChildOfClass("Backpack"))
	purgeContainer(player:FindFirstChildOfClass("StarterGear"))

	if record and record.tool then
		local tool = record.tool
		record.tool = nil
		if tool.Parent then
			tool.Parent = nil
		end
		pcall(function()
			tool:Destroy()
		end)
	end
end

local function bindPlayerLifecycle(player: Player)
	if charConns[player] then
		return
	end
	charConns[player] = player.CharacterAdded:Connect(function()
		activeBrews[player] = nil
		local old = craftedDrinks[player]
		craftedDrinks[player] = nil
		destroyPlayerDrinkTool(player, old)
	end)
end

local function weldParts(a: BasePart, b: BasePart)
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = a
	weld.Part1 = b
	weld.Parent = b
end

local function buildDrinkTool(drink: CafeDrinks.DrinkDefinition, quality: CafeDrinks.QualityTier, craftId: number): Tool
	local tool = Instance.new("Tool")
	tool.Name = `{drink.name}`
	tool.ToolTip = if quality == "Perfect"
		then `{drink.name} (Perfect Brew!) - Jual di Kasir`
		else `{drink.name} - Jual di Kasir`
	tool.CanBeDropped = false
	tool.RequiresHandle = true
	tool:SetAttribute("VidlyCafeDrink", true)
	tool:SetAttribute("DrinkId", drink.id)
	tool:SetAttribute("CraftId", craftId)
	tool:SetAttribute("Quality", quality)
	tool.Grip = CFrame.new(0, -0.15, 0) * CFrame.Angles(0, 0, 0)

	local handle = Instance.new("Part")
	handle.Name = "Handle"
	handle.Shape = Enum.PartType.Cylinder
	handle.Size = Vector3.new(0.82, 0.56, 0.56)
	handle.Color = drink.cupColor
	handle.Material = Enum.Material.SmoothPlastic
	handle.CanCollide = false
	handle.Massless = true
	handle.CFrame = CFrame.Angles(0, 0, math.rad(90))
	handle.Parent = tool

	-- Cup sleeve (cozy cardboard/pastel accent)
	local sleeve = Instance.new("Part")
	sleeve.Name = "Sleeve"
	sleeve.Shape = Enum.PartType.Cylinder
	sleeve.Size = Vector3.new(0.36, 0.60, 0.60)
	sleeve.Color = drink.sleeveColor
	sleeve.Material = Enum.Material.SmoothPlastic
	sleeve.CanCollide = false
	sleeve.Massless = true
	sleeve.CFrame = handle.CFrame * CFrame.new(-0.04, 0, 0)
	sleeve.Parent = tool
	weldParts(handle, sleeve)

	-- Drink liquid peek band
	local liquid = Instance.new("Part")
	liquid.Name = "Liquid"
	liquid.Shape = Enum.PartType.Cylinder
	liquid.Size = Vector3.new(0.22, 0.58, 0.58)
	liquid.Color = drink.liquidColor
	liquid.Material = Enum.Material.SmoothPlastic
	liquid.CanCollide = false
	liquid.Massless = true
	liquid.CFrame = handle.CFrame * CFrame.new(0.24, 0, 0)
	liquid.Parent = tool
	weldParts(handle, liquid)

	-- Foam/Lid rim
	local lid = Instance.new("Part")
	lid.Name = "Lid"
	lid.Shape = Enum.PartType.Cylinder
	lid.Size = Vector3.new(0.10, 0.64, 0.64)
	lid.Color = if quality == "Perfect" then Color3.fromRGB(255, 244, 214) else Color3.fromRGB(74, 53, 47)
	lid.Material = Enum.Material.SmoothPlastic
	lid.CanCollide = false
	lid.Massless = true
	lid.CFrame = handle.CFrame * CFrame.new(0.42, 0, 0)
	lid.Parent = tool
	weldParts(handle, lid)

	-- Foam top cap
	local foam = Instance.new("Part")
	foam.Name = "Foam"
	foam.Shape = Enum.PartType.Cylinder
	foam.Size = Vector3.new(0.06, 0.52, 0.52)
	foam.Color = drink.foamColor
	foam.Material = Enum.Material.SmoothPlastic
	foam.CanCollide = false
	foam.Massless = true
	foam.CFrame = handle.CFrame * CFrame.new(0.46, 0, 0)
	foam.Parent = tool
	weldParts(handle, foam)

	if quality == "Perfect" then
		local sparkles = Instance.new("Sparkles")
		sparkles.SparkleColor = Color3.fromRGB(255, 224, 130)
		sparkles.Parent = lid
	end

	return tool
end

local function emitOrder()
	if not currentOrder then
		return
	end
	for _, listener in orderListeners do
		task.spawn(listener, currentOrder)
	end
end

function CafeMinigameService.rotateOrder(avoidDrinkId: string?): OrderState
	local list = CafeDrinks.list()
	local pool: { CafeDrinks.DrinkDefinition } = {}
	for _, drink in list do
		if not avoidDrinkId or drink.id ~= avoidDrinkId or #list == 1 then
			table.insert(pool, drink)
		end
	end
	local picked = pool[rng:NextInteger(1, #pool)]
	orderSerial += 1
	local line = picked.orderLines[rng:NextInteger(1, #picked.orderLines)]
	local state: OrderState = {
		id = orderSerial,
		drinkId = picked.id,
		drinkName = picked.name,
		buyerName = pickBuyerName(),
		line = line,
		bonus = CafeDrinks.ORDER_BONUS,
		expiresAt = workspace:GetServerTimeNow() + CafeDrinks.ORDER_ROTATE_SECONDS,
	}
	currentOrder = state
	emitOrder()
	return state
end

function CafeMinigameService.getOrder(): OrderState
	if not currentOrder then
		return CafeMinigameService.rotateOrder(nil)
	end
	return currentOrder
end

function CafeMinigameService.onOrderChanged(listener: (OrderState) -> ())
	table.insert(orderListeners, listener)
end

function CafeMinigameService.bindWorld(espresso: BasePart?, register: BasePart?)
	espressoPart = espresso
	registerPart = register
	if not orderLoopStarted then
		orderLoopStarted = true
		CafeMinigameService.rotateOrder(nil)
		task.spawn(function()
			while true do
				task.wait(CafeDrinks.ORDER_ROTATE_SECONDS)
				local prevId = if currentOrder then currentOrder.drinkId else nil
				CafeMinigameService.rotateOrder(prevId)
			end
		end)
	end
end

function CafeMinigameService.getStatus(player: Player)
	bindPlayerLifecycle(player)
	local crafted = craftedDrinks[player]
	if crafted and not hasPlayerDrinkTool(player, crafted) then
		craftedDrinks[player] = nil
		destroyPlayerDrinkTool(player, crafted)
		crafted = nil
	end
	local order = CafeMinigameService.getOrder()
	local heldSummary = nil
	if crafted then
		local matchesOrder = order.drinkId == crafted.drink.id
		local bonus = if matchesOrder then order.bonus else 0
		heldSummary = {
			id = crafted.id,
			drinkId = crafted.drink.id,
			drinkName = crafted.drink.name,
			quality = crafted.quality,
			label = crafted.label,
			basePrice = crafted.basePrice,
			orderBonus = bonus,
			totalPayout = crafted.basePrice + bonus,
			matchesOrder = matchesOrder,
		}
	end
	return {
		ok = true,
		order = order,
		heldDrink = heldSummary,
		economyReady = EconomyService.isReady(player),
	}
end

function CafeMinigameService.startBrew(player: Player, drinkId: unknown)
	bindPlayerLifecycle(player)
	if inFlight[player] then
		return { ok = false, message = "Tunggu sebentar ya..." }
	end
	if not checkCooldown(player) then
		return { ok = false, message = "Sabar dikit ya, mesin lagi panas!" }
	end
	if type(drinkId) ~= "string" then
		return { ok = false, message = "Menu nggak valid." }
	end
	local drink = CafeDrinks.get(drinkId)
	if not drink then
		return { ok = false, message = "Menu belum tersedia." }
	end
	if not isNearPart(player, espressoPart) then
		return { ok = false, message = "Dekati mesin espresso dulu ya!" }
	end

	brewSerial += 1
	local startTime = workspace:GetServerTimeNow()
	local targetCenter = pickTargetCenter()
	local session: ActiveBrew = {
		id = brewSerial,
		drink = drink,
		stepIndex = 1,
		stepStartServerTime = startTime,
		targetCenter = targetCenter,
		stepGrades = {},
	}
	activeBrews[player] = session

	return {
		ok = true,
		sessionId = session.id,
		drinkId = drink.id,
		drinkName = drink.name,
		totalSteps = #drink.steps,
		stepIndex = 1,
		stepLabel = drink.steps[1],
		targetCenter = targetCenter,
		perfectHalf = drink.perfectHalf,
		goodHalf = drink.goodHalf,
		speed = drink.speed,
		stepStartServerTime = startTime,
	}
end

function CafeMinigameService.hitStep(player: Player, sessionId: unknown, stepIndex: unknown, clientElapsed: unknown)
	if inFlight[player] then
		return { ok = false, message = "Tunggu sebentar ya..." }
	end
	if type(sessionId) ~= "number" or type(stepIndex) ~= "number" then
		return { ok = false, message = "Sesi racik nggak valid." }
	end
	local session = activeBrews[player]
	if not session or session.id ~= sessionId or session.stepIndex ~= stepIndex then
		return { ok = false, message = "Sesi racik sudah berakhir." }
	end

	local serverElapsed = workspace:GetServerTimeNow() - session.stepStartServerTime
	if serverElapsed < CafeDrinks.MIN_STEP_SECONDS then
		return { ok = false, message = "Kecepetan nih! Tunggu jarum jalan dulu." }
	end
	if serverElapsed > CafeDrinks.MAX_STEP_SECONDS then
		activeBrews[player] = nil
		return { ok = false, message = "Waktu racik habis, ulang dari awal ya." }
	end

	-- Server-authoritative timing check dengan toleransi latensi wajar agar terasa responsif.
	local effectiveElapsed = serverElapsed
	if type(clientElapsed) == "number" and clientElapsed == clientElapsed then
		local delta = serverElapsed - clientElapsed
		if delta >= -0.02 and delta <= CafeDrinks.MAX_LATENCY_ALLOWANCE and clientElapsed >= CafeDrinks.MIN_STEP_SECONDS then
			effectiveElapsed = clientElapsed
		end
	end

	local drink = session.drink
	local pos = CafeDrinks.indicatorPosition(effectiveElapsed, drink.speed)
	local grade = CafeDrinks.evaluateStep(pos, session.targetCenter, drink.perfectHalf, drink.goodHalf)
	table.insert(session.stepGrades, grade)

	-- Jika masih ada tahap berikutnya (mis. steam oat milk / whisk matcha)
	if session.stepIndex < #drink.steps then
		session.stepIndex += 1
		session.stepStartServerTime = workspace:GetServerTimeNow()
		session.targetCenter = pickTargetCenter()
		return {
			ok = true,
			done = false,
			stepGrade = grade,
			stepPosition = pos,
			sessionId = session.id,
			drinkId = drink.id,
			drinkName = drink.name,
			totalSteps = #drink.steps,
			stepIndex = session.stepIndex,
			stepLabel = drink.steps[session.stepIndex],
			targetCenter = session.targetCenter,
			perfectHalf = drink.perfectHalf,
			goodHalf = drink.goodHalf,
			speed = drink.speed,
			stepStartServerTime = session.stepStartServerTime,
		}
	end

	-- Selesai meracik! Berikan Tool gelas ke pemain.
	activeBrews[player] = nil
	local order = CafeMinigameService.getOrder()
	local matchesOrder = order.drinkId == drink.id
	local outcome = CafeDrinks.calculateOutcome(drink, session.stepGrades, matchesOrder)

	local prevCraft = craftedDrinks[player]
	craftedDrinks[player] = nil
	destroyPlayerDrinkTool(player, prevCraft)
	local tool = buildDrinkTool(drink, outcome.quality, session.id)
	local backpack = player:FindFirstChildOfClass("Backpack")
	if backpack then
		tool.Parent = backpack
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and tool.Parent == backpack then
		humanoid:EquipTool(tool)
	end

	craftedDrinks[player] = {
		id = session.id,
		drink = drink,
		quality = outcome.quality,
		label = outcome.label,
		multiplier = outcome.multiplier,
		basePrice = outcome.basePrice,
		createdAt = os.clock(),
		tool = tool,
	}

	return {
		ok = true,
		done = true,
		stepGrade = grade,
		stepPosition = pos,
		drinkId = drink.id,
		drinkName = drink.name,
		quality = outcome.quality,
		label = outcome.label,
		multiplier = outcome.multiplier,
		basePrice = outcome.basePrice,
		orderBonus = outcome.orderBonus,
		totalPayout = outcome.totalPayout,
		reputation = outcome.reputation,
		matchesOrder = matchesOrder,
		order = order,
	}
end

function CafeMinigameService.cancelBrew(player: Player)
	activeBrews[player] = nil
	return { ok = true }
end

function CafeMinigameService.sellDrink(player: Player)
	bindPlayerLifecycle(player)
	if inFlight[player] then
		return { ok = false, message = "Transaksi sedang diproses..." }
	end
	if not checkCooldown(player) then
		return { ok = false, message = "Tunggu sebentar ya..." }
	end
	if not isNearPart(player, registerPart) then
		return { ok = false, message = "Bawa gelasnya ke Kasir Kopi dulu ya!" }
	end
	local record = craftedDrinks[player]
	if not record then
		-- Pastikan tidak ada gelas sisa yang tertinggal di tas/tangan
		destroyPlayerDrinkTool(player, nil)
		return { ok = false, message = "Kamu belum punya minuman. Racik dulu di mesin espresso!" }
	end
	if not hasPlayerDrinkTool(player, record) then
		craftedDrinks[player] = nil
		destroyPlayerDrinkTool(player, record)
		return { ok = false, message = "Minumanmu sudah nggak ada di tas. Racik lagi yuk!" }
	end
	inFlight[player] = true

	local order = CafeMinigameService.getOrder()
	local matchesOrder = order.drinkId == record.drink.id
	local orderBonus = if matchesOrder then order.bonus else 0
	local totalPayout = record.basePrice + orderBonus
	local reputation = if record.quality == "Miss"
		then 1
		else record.drink.baseReputation + CafeDrinks.QUALITY_META[record.quality].extraRep

	local granted = false
	local mode = "saved"
	if EconomyService.isReady(player) then
		granted = EconomyService.award(player, totalPayout, reputation)
	elseif RunService:IsStudio() then
		-- Di Studio saat DataStore offline ("Temporary"), tetap izinkan uji alur jual tanpa disimpan permanen.
		granted = EconomyService.add(player, totalPayout)
		reputation = 0
		mode = "temporary"
	end

	if not granted then
		inFlight[player] = nil
		return {
			ok = false,
			message = "Data saldo belum siap disimpan, coba lagi sebentar ya.",
		}
	end

	craftedDrinks[player] = nil
	activeBrews[player] = nil
	destroyPlayerDrinkTool(player, record)
	task.defer(function()
		if player.Parent == Players and not craftedDrinks[player] then
			destroyPlayerDrinkTool(player, nil)
		end
	end)
	inFlight[player] = nil

	if matchesOrder then
		CafeMinigameService.rotateOrder(record.drink.id)
	end

	local formatted = Rupiah.format(totalPayout)
	local msg = if mode == "temporary"
		then `{record.drink.name} terjual! +{formatted} (mode uji sementara)`
		elseif matchesOrder
		then `Pesanan cocok! {record.drink.name} terjual +{formatted} (+{reputation} Rep)`
		else `{record.drink.name} terjual! +{formatted} (+{reputation} Rep)`

	return {
		ok = true,
		drinkName = record.drink.name,
		quality = record.quality,
		label = record.label,
		basePrice = record.basePrice,
		orderBonus = orderBonus,
		totalPayout = totalPayout,
		reputation = reputation,
		matchesOrder = matchesOrder,
		mode = mode,
		order = CafeMinigameService.getOrder(),
		message = msg,
	}
end

function CafeMinigameService.sipDrink(player: Player)
	if inFlight[player] then
		return { ok = false, message = "Tunggu sebentar ya..." }
	end
	if not checkCooldown(player) then
		return { ok = false, message = "Pelan-pelan minumnya~" }
	end
	local record = craftedDrinks[player]
	if not record then
		destroyPlayerDrinkTool(player, nil)
		return { ok = false, message = "Belum ada minuman di tangan." }
	end
	inFlight[player] = true
	craftedDrinks[player] = nil
	destroyPlayerDrinkTool(player, record)
	task.defer(function()
		if player.Parent == Players and not craftedDrinks[player] then
			destroyPlayerDrinkTool(player, nil)
		end
	end)
	inFlight[player] = nil
	return {
		ok = true,
		message = `Slurp~ {record.drink.name} bikinanmu segar banget!`,
	}
end

function CafeMinigameService.cleanupPlayer(player: Player)
	activeBrews[player] = nil
	local record = craftedDrinks[player]
	craftedDrinks[player] = nil
	lastActionAt[player] = nil
	inFlight[player] = nil
	if charConns[player] then
		charConns[player]:Disconnect()
		charConns[player] = nil
	end
	destroyPlayerDrinkTool(player, record)
end

Players.PlayerRemoving:Connect(CafeMinigameService.cleanupPlayer)

return CafeMinigameService
