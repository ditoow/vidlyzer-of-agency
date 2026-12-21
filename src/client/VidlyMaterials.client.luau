-- Restrict finishes to the original map's plain parts, including streamed-in ones.
local material = Enum.Material
local finishes = {
    ["01 Structure"] = {["Cafe 64x44"] = material.Limestone},
    ["02 Cafe"] = {
        Stone = material.Marble,
        ["Tile splash"] = material.CeramicTiles,
        Upholstery = material.Fabric,
        Banquette = material.Fabric,
    },
    ["03 Terrace"] = {Board = material.Wood},
    ["04 Studio"] = {Rug = material.Carpet},
    ["06 Blok M"] = {
        Street = material.Asphalt,
        Kerb = material.Concrete,
        Plaza = material.Concrete,
    },
    ["11 Taman Literasi"] = {["Cream paving"] = material.Limestone},
}

local agency = workspace:WaitForChild("VidlyAgency")

local function applyFinish(part)
    -- Limit overlapping pools of light on the pavement and terrace.
    if part:IsA("PointLight") then
        local fixture = part.Parent
        local group = fixture and fixture.Parent
        if group and group.Name == "Garden" and fixture.Name == "Glow" then
            part.Brightness = math.min(part.Brightness, 1.15)
            part.Range = math.min(part.Range, 21)
        elseif group and group.Name == "Deck" and fixture.Name == "Festoon" then
            part.Brightness = math.min(part.Brightness, 0.55)
            part.Range = math.min(part.Range, 10)
        end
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
        part.Material = finish
    end
end

agency.DescendantAdded:Connect(applyFinish)
for _, part in agency:GetDescendants() do
    applyFinish(part)
end
