-- Run once in the Studio Command Bar after importing the map.
assert(game:GetService("RunService"):IsEdit(), "Stop Play before baking trees")
local agency = assert(workspace:FindFirstChild("VidlyAgency"), "Import VidlyAgency first")
local vec = Vector3.new

local function buildTree(anchor)
    local height = anchor.Size.Y
    local origin = anchor.Position - Vector3.yAxis * height * 0.5
    local random = Random.new(math.round(origin.X * 7919 + origin.Z * 101))
    local model = Instance.new("Model")
    model.Name = "RainTree"

    local function piece(shape, size, frame, color, material)
        local part = Instance.new("Part")
        part.Name = if shape == Enum.PartType.Cylinder then "Branch" else "Foliage"
        part.Anchored = true
        part.CanCollide = false
        part.CanTouch = false
        part.CanQuery = false
        part.Shape = shape
        part.Size = size * height
        part.CFrame = frame
        part.Color = color
        part.Material = material
        part.Parent = model
    end

    local function branch(a, b, width)
        local direction = b - a
        local frame = CFrame.lookAt(origin + (a + b) * (height / 2), origin + b * height)
        piece(Enum.PartType.Cylinder, vec(direction.Magnitude + width * 0.55, width, width),
            frame * CFrame.Angles(0, math.pi / 2, 0), Color3.fromRGB(92, 71, 54), Enum.Material.Wood)
    end

    local function crown(center, radius)
        local frame = CFrame.new(origin + center * height)
            * CFrame.Angles(random:NextNumber(-0.3, 0.3), random:NextNumber(0, 6), random:NextNumber(-0.3, 0.3))
        local color = Color3.fromRGB(39, 76, 42):Lerp(Color3.fromRGB(133, 157, 65),
            math.clamp((center.Y - 0.55) * 1.7 + random:NextNumber(-0.2, 0.2), 0, 1))
        piece(Enum.PartType.Ball, vec(1, 0.55, 0.86) * radius * 2, frame, color, Enum.Material.Grass)
    end

    local rotation = random:NextNumber(0, math.pi * 2)
    local fork = vec(random:NextNumber(-0.04, 0.04), random:NextNumber(0.28, 0.34), -0.02)
    branch(vec(0, -0.04, 0), fork, 0.09)
    for i = 1, 8 do
        local angle = rotation + i * 2.4 + random:NextNumber(-0.18, 0.18)
        local out = vec(math.cos(angle), 0, math.sin(angle))
        local side = out:Cross(Vector3.yAxis)
        local joint = fork + out * 0.115 + Vector3.yAxis * random:NextNumber(0.13, 0.24)
        local tip = out * (0.40 - i * 0.036) + Vector3.yAxis * (0.55 + i * 0.044)
        branch(fork, joint, 0.046)
        branch(joint, tip, 0.028)
        crown(tip, 0.145)
        for _, sign in {-1, 1} do
            local twig = tip + side * sign * 0.105 + Vector3.yAxis * random:NextNumber(-0.04, 0.06)
            branch(joint:Lerp(tip, 0.55), twig, 0.015)
            crown(twig, random:NextNumber(0.125, 0.17))
            for j = 1, 3 do
                crown(twig + random:NextUnitVector() * vec(0.125, 0.065, 0.125), random:NextNumber(0.07, 0.11))
            end
        end
    end
    return model
end

local storage = game:GetService("ServerStorage")
local originals = storage:FindFirstChild("VidlyTreeOriginals")
local anchors = {}
for _, anchor in agency:GetDescendants() do
    if anchor.Name == "tree" and anchor:IsA("MeshPart")
        and anchor.TextureID == "rbxassetid://131578226871167" then
        table.insert(anchors, anchor)
    end
end

if #anchors == 0 then
    return 0
end
if not originals then
    originals = Instance.new("Folder")
    originals.Name = "VidlyTreeOriginals"
    originals.Parent = storage
end

for _, anchor in anchors do
    local model = buildTree(anchor)
    model.WorldPivot = CFrame.new(anchor.Position - Vector3.yAxis * anchor.Size.Y * 0.5)
    model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
    local source = Instance.new("ObjectValue")
    source.Name = "Replacement"
    source.Value = model
    source.Parent = anchor
    model.Parent = anchor.Parent
    anchor.Parent = originals
    task.wait()
end
return #anchors
