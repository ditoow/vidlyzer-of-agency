-- Smooth procedural R15 coffee-making animation + milk pitcher & steam FX for the Vidlyzer Barista.
local RunService = game:GetService("RunService")

local world = workspace:WaitForChild("VidlyAgency", 20)
if not world then return end
local cafe = world:WaitForChild("02 Cafe", 20)
if not cafe then return end
local barista = cafe:WaitForChild("VidlyBarista", 20)
if not barista then return end

-- Prevent duplicate drivers if both embedded and Rojo client scripts exist
if barista:GetAttribute("VidlyBaristaActive") then return end
barista:SetAttribute("VidlyBaristaActive", true)

local function waitMotor(partName, motorName)
    local part = barista:WaitForChild(partName, 15)
    if not part then return nil end
    return part:WaitForChild(motorName, 15)
end

local joints = {
    waist = waitMotor("UpperTorso", "Waist"),
    neck = waitMotor("Head", "Neck"),
    lShoulder = waitMotor("LeftUpperArm", "LeftShoulder"),
    lElbow = waitMotor("LeftLowerArm", "LeftElbow"),
    lWrist = waitMotor("LeftHand", "LeftWrist"),
    rShoulder = waitMotor("RightUpperArm", "RightShoulder"),
    rElbow = waitMotor("RightLowerArm", "RightElbow"),
    rWrist = waitMotor("RightHand", "RightWrist"),
}

-- Capture neutral rest C0 for every joint and reset Transform so C0 drives smoothly at 60 FPS
local baseC0 = {}
for k, m in pairs(joints) do
    if m then
        baseC0[k] = m.C0
        m.Transform = CFrame.new()
    end
end

local rHand = barista:WaitForChild("RightHand", 10)
local pitcher = rHand and rHand:FindFirstChild("MilkPitcher") or barista:FindFirstChild("MilkPitcher", true)
local props = cafe:WaitForChild("BaristaProps", 10)
local steamNozzle = props and props:FindFirstChild("SteamNozzle")
local steamEmitter = steamNozzle and steamNozzle:FindFirstChild("EspressoSteam")
local serveCup = props and props:FindFirstChild("ServeCup")
local cupSteam = serveCup and serveCup:FindFirstChild("CupSteam")
local pourStream = props and props:FindFirstChild("PourStream")
local baseCupCF = serveCup and serveCup:IsA("BasePart") and serveCup.CFrame or nil

local function smoothstep(t)
    t = math.clamp(t, 0, 1)
    return t * t * (3 - 2 * t)
end

local function ang(rx, ry, rz)
    return CFrame.Angles(math.rad(rx), math.rad(ry), math.rad(rz))
end

local function poseAngles(cfg)
    return {
        waist = ang(cfg.wX or 0, cfg.wY or 0, cfg.wZ or 0),
        neck = ang(cfg.nX or 0, cfg.nY or 0, cfg.nZ or 0),
        lShoulder = ang(cfg.lsX or 0, cfg.lsY or 0, cfg.lsZ or 0),
        lElbow = ang(cfg.leX or 0, 0, 0),
        lWrist = ang(cfg.lwX or 0, cfg.lwY or 0, cfg.lwZ or 0),
        rShoulder = ang(cfg.rsX or 0, cfg.rsY or 0, cfg.rsZ or 0),
        rElbow = ang(cfg.reX or 0, 0, 0),
        rWrist = ang(cfg.rwX or 0, cfg.rwY or 0, cfg.rwZ or 0),
    }
end

local function lerpPose(a, b, alpha)
    local u = smoothstep(alpha)
    local out = {}
    for k, v in pairs(a) do
        out[k] = v:Lerp(b[k], u)
    end
    return out
end

local function applyPose(p)
    for k, m in pairs(joints) do
        if m and baseC0[k] and p[k] then
            m.C0 = baseC0[k] * p[k]
        end
    end
end

local CYCLE = 14.0
local t0 = os.clock()

RunService.RenderStepped:Connect(function()
    if not barista.Parent then return end
    local elapsed = os.clock() - t0
    local t = elapsed % CYCLE
    local breath = math.sin(elapsed * 2.2) * 1.6
    local sway = math.sin(elapsed * 1.4) * 3.0

    -- Expressive elevated base stance so arms & silver pitcher stay clearly visible above counter!
    local baseTamp = poseAngles({
        wX = -6 + breath * 0.4, wY = -14 + sway,
        nX = -8, nY = -10, nZ = 3,
        lsX = 56, lsY = 16, lsZ = -12, leX = 54,
        rsX = 68, rsY = -14, rsZ = 12, reX = 58, rwX = -12,
    })

    local p, steaming, pouring, cupSlide = baseTamp, false, false, 0

    if t < 3.2 then
        -- Phase 1: Double-tamp coffee grounds & lock portafilter
        local pulse = math.abs(math.sin((t / 3.2) * math.pi * 2))
        local tampDown = poseAngles({
            wX = -14, wY = -20,
            nX = -16, nY = -14, nZ = 4,
            lsX = 64, lsY = 20, lsZ = -8, leX = 62,
            rsX = 88, rsY = -22, rsZ = 10, reX = 34, rwX = -26,
        })
        p = lerpPose(baseTamp, tampDown, pulse)

    elseif t < 7.0 then
        -- Phase 2: Froth & swirl milk pitcher right under espresso steam wand
        steaming = true
        local u = (t - 3.2) / 3.8
        local sx = math.sin(elapsed * 5.6) * 8.5
        local sz = math.cos(elapsed * 5.6) * 9.5
        local steamPose = poseAngles({
            wX = -5 + breath * 0.5, wY = -24 + sway * 0.8,
            nX = -10 + math.sin(elapsed * 1.9) * 3, nY = -16, nZ = -4,
            lsX = 72 * math.sin(math.min(1, u * 3) * math.pi * 0.5) + 22, lsY = 12, lsZ = -14, leX = 46,
            rsX = 84 + sx, rsY = -20, rsZ = 14 + sz, reX = 66, rwX = -8, rwZ = sz * 1.5,
        })
        p = u < 0.18 and lerpPose(baseTamp, steamPose, u / 0.18) or steamPose

    elseif t < 10.8 then
        -- Phase 3: Pour creamy latte art rosetta into steaming ceramic mug
        pouring = (t > 7.4 and t < 10.4)
        local u = (t - 7.0) / 3.8
        local wig = math.sin(elapsed * 7.8) * 11.0
        local pourPose = poseAngles({
            wX = -9 + breath * 0.3, wY = 8,
            nX = -14, nY = 6, nZ = -4,
            lsX = 64, lsY = 24, lsZ = -8, leX = 64, lwX = 14,
            rsX = 92, rsY = -18, rsZ = 16 + wig * 0.45, reX = 62,
            rwX = -26, rwY = -14, rwZ = 42 + wig,
        })
        local steamEnd = poseAngles({
            wX = -5, wY = -24, nX = -10, nY = -16,
            lsX = 56, lsY = 12, lsZ = -14, leX = 46,
            rsX = 84, rsY = -20, rsZ = 14, reX = 66,
        })
        p = u < 0.2 and lerpPose(steamEnd, pourPose, u / 0.2) or pourPose

    else
        -- Phase 4: Slide steaming latte mug forward & warm friendly cafe wave!
        local u = (t - 10.8) / 3.2
        cupSlide = math.sin(math.min(1, u * 1.6) * math.pi * 0.5) * 0.55
        local wave = math.sin(elapsed * 7.5) * 20.0
        local pourEnd = poseAngles({
            wX = -9, wY = 8, nX = -14, nY = 6, nZ = -4,
            lsX = 64, lsY = 24, lsZ = -8, leX = 64,
            rsX = 92, rsY = -18, rsZ = 16, reX = 62, rwZ = 42,
        })
        local serveWave = poseAngles({
            wX = -2 + breath * 0.4, wY = 2,
            nX = 4, nY = 0, nZ = 6,
            lsX = 64, lsY = 10, lsZ = -6, leX = 32,
            rsX = 128, rsY = -14, rsZ = 22 + wave * 0.5, reX = 44 + wave * 0.8, rwZ = wave,
        })
        if u < 0.25 then
            p = lerpPose(pourEnd, serveWave, u / 0.25)
        elseif u > 0.78 then
            p = lerpPose(serveWave, baseTamp, (u - 0.78) / 0.22)
        else
            p = serveWave
        end
    end

    applyPose(p)

    if steamEmitter and steamEmitter:IsA("ParticleEmitter") then
        steamEmitter.Enabled = steaming
    end
    if cupSteam and cupSteam:IsA("ParticleEmitter") then
        cupSteam.Enabled = (t >= 7.5)
    end
    if serveCup and baseCupCF then
        serveCup.CFrame = baseCupCF * CFrame.new(0, 0, cupSlide)
    end
    if pourStream and pourStream:IsA("BasePart") then
        if pouring and pitcher and serveCup then
            local a = pitcher.Position + Vector3.new(0, -0.1, 0.2)
            local b = serveCup.Position + Vector3.new(0, 0.25, 0)
            local dist = (b - a).Magnitude
            if dist > 0.1 and dist < 4.5 then
                pourStream.Size = Vector3.new(0.08, 0.08, dist)
                pourStream.CFrame = CFrame.lookAt((a + b) / 2, b)
                pourStream.Transparency = 0.12
            else
                pourStream.Transparency = 1
            end
        else
            pourStream.Transparency = 1
        end
    end
end)
