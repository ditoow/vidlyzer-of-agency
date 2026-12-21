-- The road and plaza meet at grade. Keep the crossing clear and walkable.
local district = workspace:WaitForChild("VidlyAgency"):WaitForChild("06 Blok M")
local details = {}
local vec = Vector3.new
local rgb = Color3.fromRGB

local function dressRoad(road)
    if road.Name ~= "Street" or not road:IsA("Part") or details[road]
        or road.Parent.Name ~= "Plaza" or road.Size.X < 160 then
        return
    end
    local model = Instance.new("Model")
    model.Name = "Street edging"
    local surface = road.CFrame * CFrame.new(0, road.Size.Y / 2, 0)
    local edge = road.Size.Z / 2

    local function block(name, position, size, material, color)
        local part = Instance.new("Part")
        part.Name = name
        part.Size = size
        part.CFrame = surface * CFrame.new(position)
        part.Material = material
        part.Color = color
        part.Anchored = true
        part.CanCollide = false
        part.CanQuery = false
        part.CanTouch = false
        part.Parent = model
    end

    for _, side in {-1, 1} do
        local count = math.floor(road.Size.X / 5)
        local width = road.Size.X / count
        for i = 1, count do
            local x = (i - (count + 1) / 2) * width
            -- The painted zebra crossing spans x = -24.5 to -15.5 in road space.
            if math.abs(x + 20) > 4.5 + width / 2 then
                local value = 154 + (i * 7) % 13
                block("Kerbstone", vec(x, 0.045, side * edge), vec(width - 0.04, 0.16, 0.54),
                    Enum.Material.Concrete, rgb(value, value - 4, value - 11))
            end
        end
        for x = -80, 80, 40 do
            local z = side * (edge - 0.98)
            block("Drain", vec(x, 0, z), vec(2.8, 0.055, 1.25), Enum.Material.Metal, rgb(34, 33, 31))
            for i = -5, 5 do
                block("Grate", vec(x + i * 0.24, 0.035, z), vec(0.12, 0.055, 1.12),
                    Enum.Material.CorrodedMetal, rgb(103, 98, 90))
            end
        end
    end
    details[road] = model
    model.Parent = workspace
end

district.DescendantRemoving:Connect(function(road)
    if details[road] then
        details[road]:Destroy()
        details[road] = nil
    end
end)
district.DescendantAdded:Connect(dressRoad)
for _, road in district:GetDescendants() do
    dressRoad(road)
end
