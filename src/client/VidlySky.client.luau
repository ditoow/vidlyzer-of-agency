local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local moods = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("VidlyMoods"))
local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
local world = workspace:WaitForChild("VidlyAgency", 15)
if not world then return end

-- Keep rain outside the footprint, including on clients using streaming.
local ground = world:WaitForChild("01 Structure"):WaitForChild("Ground"):WaitForChild("Cafe 64x44")
local rain = Instance.new("Folder")
rain.Name = "LocalRain"
rain.Parent = workspace
local emitters = {}
for _, region in {{0,36,131,27}, {-48,0,30,45}, {48,0,30,45}, {0,-37,131,27}} do
    local roof = Instance.new("Part")
    roof.Name = "Rain"
    roof.Anchored = true
    roof.CanCollide = false
    roof.CanQuery = false
    roof.CanTouch = false
    roof.Transparency = 1
    roof.Size = Vector3.new(region[3], 0.2, region[4])
    roof.CFrame = ground.CFrame * CFrame.new(region[1], 45.45, region[2])
    roof.Parent = rain
    local drops = Instance.new("ParticleEmitter")
    drops.Enabled = false
    drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    drops.Color = ColorSequence.new(Color3.fromRGB(183, 209, 255))
    drops.EmissionDirection = Enum.NormalId.Bottom
    drops.Orientation = Enum.ParticleOrientation.VelocityParallel
    drops.Speed = NumberRange.new(47, 55)
    drops.Lifetime = NumberRange.new(0.99)
    drops.Rate = 260
    drops.Size = NumberSequence.new(0.16)
    drops.Squash = NumberSequence.new(-0.9)
    drops.Transparency = NumberSequence.new(0.34)
    drops.LightEmission = 0.5
    drops.Parent = roof
    table.insert(emitters, drops)
end

local gui = Instance.new("ScreenGui")
gui.Name = "VidlySky"
gui.ResetOnSpawn = false
gui.Parent = playerGui
local panel = Instance.new("Frame")
panel.AnchorPoint = Vector2.new(1, 1)
panel.Size = UDim2.fromOffset(226, 46)
panel.BackgroundColor3 = Color3.fromRGB(42, 32, 57)
panel.Parent = gui
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 15)
-- Bottom right keeps clear of the leaderboard; on touch it sits above the jump button.
local MARGIN = 14
local SMALL_SCREEN = 500
local JUMP_BUTTON_TOP_SMALL = 90
local JUMP_BUTTON_TOP_LARGE = 210
local function placePanel()
    local bottom = MARGIN
    if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
        local isSmall = math.min(gui.AbsoluteSize.X, gui.AbsoluteSize.Y) <= SMALL_SCREEN
        bottom += if isSmall then JUMP_BUTTON_TOP_SMALL else JUMP_BUTTON_TOP_LARGE
    end
    panel.Position = UDim2.new(1, -MARGIN, 1, -bottom)
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(placePanel)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(placePanel)
placePanel()

local buttons = {}
local function selectMood(name)
    moods.apply(name)
    for _, drops in emitters do
        drops.Enabled = name == "Hujan"
        if not drops.Enabled then drops:Clear() end
    end
    local fx = world:FindFirstChild("01 Structure") and world["01 Structure"]:FindFirstChild("AtmosphereFX")
    if fx then
        for _, d in fx:GetDescendants() do
            if d:IsA("Beam") then
                d.Enabled = name ~= "Hujan"
            end
        end
    end
    for key, button in buttons do
        button.BackgroundTransparency = if key == name then 0 else 1
        button.TextColor3 = if key == name then panel.BackgroundColor3 else Color3.fromRGB(255, 245, 231)
    end
    gui:SetAttribute("Mood", name)
end

local labels = {Pagi = "Pagi", Sore = "Senja", Hujan = "Hujan"}
for i, name in {"Pagi", "Sore", "Hujan"} do
    local b = Instance.new("TextButton")
    b.Name = name
    b.Text = labels[name]
    b.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Bold)
    b.TextSize = 14
    b.Position = UDim2.fromOffset(5 + (i-1)*72, 5)
    b.Size = UDim2.fromOffset(72, 36)
    b.BackgroundColor3 = Color3.fromRGB(196, 241, 53)
    b.Parent = panel
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 11)
    b.Activated:Connect(function() selectMood(name) end)
    buttons[name] = b
end
selectMood("Sore")
