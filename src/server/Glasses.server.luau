local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Glasses = require(ReplicatedStorage.Shared.Glasses)
local Shop = require(script.Parent.GlassesShop)

local function attachAccessory(character, id, name, slot)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = if id == "headphones" then Vector3.new(1.25, 0.22, 0.34) else Vector3.new(1.3, 1.45, 0.55)
	part.Color = if id == "headphones" then Color3.fromRGB(34, 42, 48) else Color3.fromRGB(111, 74, 48)
	part.Material = Enum.Material.SmoothPlastic
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Massless = true
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = slot
	weld.Part1 = part
	weld.Parent = part
	part.CFrame = slot.CFrame * CFrame.new(0, if id == "headphones" then 0.12 else -0.35, if id == "headphones" then 0 else 0.34)
	part.Parent = character
end

local function updateItem(player, character, id, attribute, targetName)
	if not character or character ~= player.Character then
		return
	end
	local target = character:FindFirstChild(targetName)
	if not target and id == "bag" then
		target = character:FindFirstChild("Torso")
	end
	if not target then
		return
	end
	local modelName = if id == "glasses" then "VidlyGlasses" else (if id == "headphones" then "VidlyHeadphones" else "VidlyCameraBag")
	local existing = character:FindFirstChild(modelName, true)
	if player:GetAttribute(attribute) then
		if not existing and id == "glasses" then
			Glasses.attach(target)
		elseif not existing then
			attachAccessory(character, id, modelName, target)
		end
	elseif existing then
		existing:Destroy()
	end
end

local function bind(player)
	local wearables = {
		{ "glasses", "WearingGlasses", "Head" },
		{ "headphones", "WearingHeadphones", "Head" },
		{ "bag", "WearingCameraBag", "UpperTorso" },
	}
	for _, wearable in wearables do
		local _, attribute, target = table.unpack(wearable)
		player:GetAttributeChangedSignal(attribute):Connect(function()
			updateItem(player, player.Character, wearable[1], attribute, target)
		end)
	end
	local function restore()
		if player:GetAttribute("RupiahStatus") == "Ready" then
			for _, wearable in wearables do
				local id, attribute = table.unpack(wearable)
				player:SetAttribute(attribute, Shop.owns(player, id))
			end
		end
	end
	player:GetAttributeChangedSignal("RupiahStatus"):Connect(restore)
	local function spawned(character)
		if character:WaitForChild("Head", 10) then
			for _, wearable in wearables do
				local id, attribute, target = table.unpack(wearable)
				updateItem(player, character, id, attribute, target)
			end
		end
	end
	player.CharacterAdded:Connect(spawned)
	if player.Character then
		task.spawn(spawned, player.Character)
	end
	restore()
end

Players.PlayerAdded:Connect(bind)
for _, player in Players:GetPlayers() do
	bind(player)
end

local remote = Instance.new("RemoteEvent")
remote.Name = "VidlyGlasses"
remote.OnServerEvent:Connect(function(player, action, id)
	if player.Parent == Players and (action == "Sync" or action == "Buy" or action == "Wear" or action == "Remove") then
		remote:FireClient(player, Shop.request(player, action, id))
	end
end)
remote.Parent = ReplicatedStorage
