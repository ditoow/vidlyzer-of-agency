-- Standalone coffee trial. Production entry points belong to the project UI.
-- Set Workspace attribute TestCoffeeCamera = true before starting a solo test.
if not game:GetService("RunService"):IsStudio() or workspace:GetAttribute("TestCoffeeCamera") ~= true then
	return
end

local player = game:GetService("Players").LocalPlayer
local JobCamera = require(script.Parent.JobCamera)
local gui = Instance.new("ScreenGui")
gui.ResetOnSpawn = false
gui.Name = "JobCameraTest"
gui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Size = UDim2.fromOffset(116, 42)
button.Position = UDim2.new(0, 10, 0.5, -21)
button.BackgroundColor3 = Color3.fromRGB(21, 55, 43)
button.TextColor3 = Color3.fromRGB(255, 245, 218)
button.Text = "Uji foto kopi"
button.TextSize = 14
Instance.new("UICorner", button)
button.Parent = gui

local function resolveCup()
	local world = workspace:FindFirstChild("VidlyAgency")
	local cafe = world and world:FindFirstChild("02 Cafe")
	local props = cafe and cafe:FindFirstChild("BaristaProps")
	return props and props:FindFirstChild("ServeCup")
end

button.Activated:Connect(function()
	gui.Enabled = false
	local opened = JobCamera.open({
		id = "testCoffee",
		label = "gelas di meja barista",
		example = "Contoh • Gelas kopi di tengah kotak",
		resolve = resolveCup,
		minDistance = 2,
		maxDistance = 14,
		onClosed = function()
			gui.Enabled = true
		end,
		onSaved = function()
			button.Text = "Tersimpan • Uji lagi"
		end,
	})
	if not opened then
		gui.Enabled = true
	end
end)
