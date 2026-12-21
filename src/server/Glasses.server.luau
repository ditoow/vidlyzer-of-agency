local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Glasses = require(ReplicatedStorage.Shared.Glasses)
local Shop = require(script.Parent.GlassesShop)

local function update(player, character)
	if not character or character ~= player.Character then
		return
	end
	local head = character:FindFirstChild("Head")
	if not head then
		return
	end
	local existing = head:FindFirstChild("VidlyGlasses")
	if player:GetAttribute("WearingGlasses") then
		if not existing then
			Glasses.attach(head)
		end
	elseif existing then
		existing:Destroy()
	end
end

local function bind(player)
	local Shop = require(script.Parent.GlassesShop)
	player:GetAttributeChangedSignal("WearingGlasses"):Connect(function()
		update(player, player.Character)
	end)
	local function restore()
		if player:GetAttribute("RupiahStatus") == "Ready" and Shop.owns(player) then
			player:SetAttribute("WearingGlasses", true)
		elseif player:GetAttribute("RupiahStatus") == "Ready" then
			player:SetAttribute("WearingGlasses", false)
		end
	end
	player:GetAttributeChangedSignal("RupiahStatus"):Connect(restore)
	local function spawned(character)
		if character:WaitForChild("Head", 10) then
			update(player, character)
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
remote.OnServerEvent:Connect(function(player, action)
	if player.Parent == Players and (action == "Sync" or action == "Buy" or action == "Wear" or action == "Remove") then
		remote:FireClient(player, Shop.request(player, action))
	end
end)
remote.Parent = ReplicatedStorage
