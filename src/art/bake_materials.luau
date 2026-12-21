-- Run in the Studio Command Bar after importing the map.
assert(game:GetService("RunService"):IsEdit(), "Stop Play before applying finishes")
local agency = assert(workspace:FindFirstChild("VidlyAgency"), "Import VidlyAgency first")
local material = Enum.Material
local finishes = {
    ["01 Structure"] = {
        ["Cafe 64x44"] = material.Limestone,
        Column = material.Plaster,
        Mullion = material.Metal,
        Transom = material.Metal,
        ["Air duct"] = material.Metal,
        Joist = material.Wood,
        Rail = material.Metal,
    },
    ["02 Cafe"] = {
        Stone = material.Marble,
        ["Tile splash"] = material.CeramicTiles,
        Upholstery = material.Fabric,
        Banquette = material.Fabric,
        ["Oak top"] = material.Wood,
        Pedestal = material.Metal,
        Shade = material.Metal,
    },
    ["03 Terrace"] = {
        Board = material.Wood,
        ["Oak top"] = material.Wood,
        Pedestal = material.Metal,
        ["Festoon pole"] = material.Metal,
    },
    ["04 Studio"] = {Rug = material.Carpet},
    ["05 Facade"] = {Hedge = material.Grass, Ivy = material.Grass, Pier = material.Plaster},
    ["06 Blok M"] = {
        Street = material.Asphalt,
        Kerb = material.Concrete,
        Plaza = material.Concrete,
        Pond = material.Limestone,
        Water = material.Glass,
        Shrub = material.Grass,
        Grass = material.Grass,
        Crossing = material.Concrete,
    },
    ["07 MRT"] = {Pier = material.Concrete, Track = material.Metal},
    ["08 Skyline"] = {Tower = material.Concrete, ["Ribbon window"] = material.Glass},
    ["10 Boundaries"] = {
        ["Park hedge"] = material.Grass,
        ["Gate shrub"] = material.Grass,
        ["Border rail"] = material.Metal,
        ["Border plinth"] = material.Concrete,
    },
    ["11 Taman Literasi"] = {
        ["Cream paving"] = material.Limestone,
        ["Guard rail"] = material.Metal,
        ["Bridge pier"] = material.Concrete,
        Trunk = material.Wood,
        Foliage = material.Grass,
    },
    ["12 Surrounding Buildings"] = {
        ["Sky tower"] = material.Concrete,
        ["Sky window"] = material.Glass,
        ["Window frame"] = material.Metal,
        ["Window pane"] = material.Glass,
        Cornice = material.Plaster,
    },
}

-- Adjacent pendants overlap at the corner of the counter and the banquette.
local cafePendants = {
    Wall = {brightness = 0.95, range = 16, angle = 90},
    ["Retro espresso"] = {brightness = 1.25, range = 19, angle = 96},
}

local function applyFinish(part)
    if part:IsA("ParticleEmitter") and part.Name == "FineDust" then
        part.Texture = "rbxasset://textures/particles/smoke_main.dds"
        part.Rate = math.min(part.Rate, 7)
        part.LightEmission = 0.35
        return
    end
    -- Limit overlapping pools of light without dimming the whole scene.
    if part:IsA("Light") then
        local fixture = part.Parent
        local group = fixture and fixture.Parent
        if group and group.Name == "NessinoLamp" and fixture.Name == "WarmDiffuser" then
            part.Shadows = true
        elseif fixture and fixture.Name == "Diffuser" and part:IsA("SpotLight") then
            part.Shadows = true
            local limits = group and cafePendants[group.Name]
            if limits and group.Parent == agency:FindFirstChild("02 Cafe") then
                part.Brightness = math.min(part.Brightness, limits.brightness)
                part.Range = math.min(part.Range, limits.range)
                part.Angle = math.min(part.Angle, limits.angle)
            end
        elseif group and group.Name == "Garden" and fixture.Name == "Glow" then
            part.Brightness = math.min(part.Brightness, 1.15)
            part.Range = math.min(part.Range, 21)
        elseif group and group.Name == "Deck" and fixture.Name == "Festoon" then
            part.Brightness = math.min(part.Brightness, 0.55)
            part.Range = math.min(part.Range, 10)
        end
        return
    end

    if part:IsA("MeshPart") and part.Name == "plant" and part.TextureID == "rbxassetid://98869100890526" then
        part.Color = Color3.fromRGB(180, 202, 164)
        return
    end
    if not part:IsA("Part") or part.Material ~= material.SmoothPlastic
        or part.MaterialVariant ~= "" or part.Transparency ~= 0 then
        return
    end

    local section = part.Parent
    while section and section.Parent ~= agency do
        section = section.Parent
    end
    local palette = section and finishes[section.Name]
    local finish = palette and palette[part.Name]
    if finish then
        -- Preserve the original contact friction and elasticity on walkable surfaces.
        if part.CanCollide and not part.CustomPhysicalProperties then
            part.CustomPhysicalProperties = part.CurrentPhysicalProperties
        end
        part.Material = finish
        if finish == material.Glass then
            part.Reflectance = if part.Name == "Water" then 0.32 else 0.19
        elseif finish == material.Grass then
            part.Color = part.Color:Lerp(Color3.fromRGB(46, 80, 39), 0.42)
        elseif finish == material.Asphalt then
            part.Color = Color3.fromRGB(79, 78, 77)
        end
    end
end

for index, part in agency:GetDescendants() do
    applyFinish(part)
    if index % 500 == 0 then
        task.wait()
    end
end
