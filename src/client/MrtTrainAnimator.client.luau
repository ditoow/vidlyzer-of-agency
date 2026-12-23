--!strict
-- Animasi kereta MRT bergaya SMRT yang melintas berkala di jalur layang (kadang muncul, kadang kosong).
-- Sinkron antar pemain memakai workspace:GetServerTimeNow().

local RunService = game:GetService("RunService")

local CRUISE_SPEED = 56
local SLOT_DURATION = 34
local PORTAL_HALF_SPAN = 212

local HEADLIGHT_COLOR = Color3.fromHex("FFF4D2")
local TAILLIGHT_COLOR = Color3.fromHex("FF3838")

type CarData = {
	model: Model,
	baseOffsetX: number,
	basePivot: CFrame,
	parts: { { part: BasePart, origTransparency: number } },
	visible: boolean,
}

type LampData = {
	part: BasePart,
	spot: SpotLight,
}

local function deterministicHash(n: number): number
	local x = math.sin(n * 127.1 + 311.7) * 43758.5453
	return x - math.floor(x)
end

local function init()
	local agency = workspace:WaitForChild("VidlyAgency", 30)
	if not agency then return end
	local mrt = agency:WaitForChild("07 MRT", 30)
	if not mrt then return end
	local track = mrt:WaitForChild("Track", 15)
	local train = mrt:WaitForChild("SMRT Train", 15)
	if not track or not track:IsA("BasePart") or not train then return end

	local trackCenterX = track.Position.X
	local halfSpan = math.min(PORTAL_HALF_SPAN, track.Size.X * 0.5 - 8)

	local cars: { CarData } = {}
	local westLamps: { LampData } = {}
	local eastLamps: { LampData } = {}

	for i = 1, 6 do
		local car = train:FindFirstChild("Car_" .. tostring(i))
		if car and car:IsA("Model") then
			local body = car:FindFirstChild("CarBody")
			if body and body:IsA("BasePart") then
				car.PrimaryPart = body
			end
			local basePivot = car:GetPivot()
			local parts: { { part: BasePart, origTransparency: number } } = {}
			for _, d in car:GetDescendants() do
				if d:IsA("BasePart") then
					table.insert(parts, { part = d, origTransparency = d.Transparency })
					if d.Name == "WestCabLight" or d.Name == "EastCabLight" then
						local spot = d:FindFirstChildOfClass("SpotLight")
						if not spot then
							spot = Instance.new("SpotLight")
							spot.Face = if d.Name == "WestCabLight" then Enum.NormalId.Left else Enum.NormalId.Right
							spot.Brightness = 2.4
							spot.Range = 36
							spot.Angle = 55
							spot.Color = HEADLIGHT_COLOR
							spot.Shadows = false
							spot.Parent = d
						end
						local entry = { part = d, spot = spot }
						if d.Name == "WestCabLight" then
							table.insert(westLamps, entry)
						else
							table.insert(eastLamps, entry)
						end
					end
				end
			end
			table.insert(cars, {
				model = car,
				baseOffsetX = basePivot.Position.X - trackCenterX,
				basePivot = basePivot,
				parts = parts,
				visible = true,
			})
		end
	end

	if #cars == 0 then return end

	local consistHalfLen = 74
	local travelDist = (halfSpan + consistHalfLen + 14) * 2
	local travelTime = travelDist / CRUISE_SPEED

	local currentDir = 0
	local function setCarVisible(car: CarData, show: boolean)
		if car.visible == show then return end
		car.visible = show
		for _, item in car.parts do
			item.part.Transparency = if show then item.origTransparency else 1
		end
		for _, d in car.model:GetDescendants() do
			if d:IsA("SurfaceGui") then
				d.Enabled = show
			elseif d:IsA("SpotLight") then
				local p = d.Parent
				local isLead = p ~= nil
					and ((p.Name == "EastCabLight" and currentDir > 0) or (p.Name == "WestCabLight" and currentDir < 0))
				d.Enabled = show and isLead
			end
		end
	end

	local function setDirectionLights(dir: number)
		if dir == currentDir then return end
		currentDir = dir
		local eastLeading = dir > 0
		for _, lamp in eastLamps do
			lamp.part.Color = if eastLeading then HEADLIGHT_COLOR else TAILLIGHT_COLOR
			lamp.spot.Enabled = eastLeading and lamp.part.Transparency < 0.9
		end
		for _, lamp in westLamps do
			lamp.part.Color = if eastLeading then TAILLIGHT_COLOR else HEADLIGHT_COLOR
			lamp.spot.Enabled = (not eastLeading) and lamp.part.Transparency < 0.9
		end
	end

	RunService.PreSimulation:Connect(function()
		local now = workspace:GetServerTimeNow()
		local slot = math.floor(now / SLOT_DURATION)
		local elapsed = now - slot * SLOT_DURATION

		local roll = deterministicHash(slot)
		local hasTrain = roll > 0.25
		local startDelay = 2.0 + deterministicHash(slot + 19) * 9.0
		local dir = if deterministicHash(slot + 53) >= 0.5 then 1 else -1

		local runT = elapsed - startDelay
		if not hasTrain or runT < 0 or runT > travelTime then
			for _, car in cars do
				setCarVisible(car, false)
			end
			return
		end

		setDirectionLights(dir)
		local progress = runT / travelTime
		local startX = -dir * (halfSpan + consistHalfLen + 14)
		local endX = dir * (halfSpan + consistHalfLen + 14)
		local trainShiftX = startX + (endX - startX) * progress

		for _, car in cars do
			local carX = car.baseOffsetX + trainShiftX
			local insidePortals = math.abs(carX) <= (halfSpan - 4)
			setCarVisible(car, insidePortals)
			if insidePortals then
				car.model:PivotTo(car.basePivot + Vector3.new(trainShiftX, 0, 0))
			end
		end
	end)
end

task.spawn(init)
