--!strict
-- Seat.Occupant mencakup pemain dan NPC. Satu laptop per kursi, terlihat oleh semua pemain.
local buildLaptop = require(script.Parent.SharingLaptop)
local studio = workspace:WaitForChild("VidlyAgency"):WaitForChild("04 Studio")
local team = studio:WaitForChild("Team for 10")
local desk = team:WaitForChild("Community table") :: BasePart
local template = buildLaptop()
local glasses: { BasePart } = {}
for _, prop in team:GetDescendants() do
	if prop.Name == "GlassBase" and prop:IsA("BasePart") then
		table.insert(glasses, prop)
	end
end

local function laptopFrame(seat: Seat): CFrame
	local center = seat.CFrame * CFrame.new(0, 0, -1.95)
	local top = desk.Position.Y + desk.Size.Y / 2
	local frame = center + Vector3.new(0, top - center.Position.Y, 0)
	-- Empat kursi punya gelas bawaan di samping laptop.
	for _, glass in glasses do
		local offset = frame:PointToObjectSpace(glass.Position)
		if math.abs(offset.X) < 1.5 and math.abs(offset.Z) < 1 then
			return frame * CFrame.new(-math.sign(offset.X) * 0.46, 0, 0)
		end
	end
	return frame
end

local function watchSeat(seat: Seat)
	local laptop: Model? = nil
	local function update()
		if seat.Occupant then
			if not laptop then
				local model = template:Clone()
				model:PivotTo(laptopFrame(seat))
				model.Parent = seat
				laptop = model
			end
		elseif laptop then
			laptop:Destroy()
			laptop = nil
		end
	end
	seat:GetPropertyChangedSignal("Occupant"):Connect(update)
	update()
end

for _, seat in team:GetChildren() do
	if seat:IsA("Seat") then
		watchSeat(seat)
	end
end
