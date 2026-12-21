-- Environment presets are local to the viewer. No server replication or polling.
-- Senja shares the Sore preset.
local Lighting = game:GetService("Lighting")
local Terrain = workspace:FindFirstChildOfClass("Terrain")
local initialWind = workspace.GlobalWind
local rgb = Color3.fromRGB

local presets = {
    Pagi = {
        time = 8.5,
        lat = 21,
        sun = 1.95,
        softness = 0.55,
        ambient = rgb(108, 104, 114),
        sky = rgb(146, 158, 178),
        shiftTop = rgb(255, 240, 214),
        shiftBot = rgb(148, 162, 188),
        exposure = -0.14,
        diffuse = 0.50,
        specular = 0.52,
        airDensity = 0.28,
        airOffset = 0.12,
        airColor = rgb(246, 234, 220),
        airDecay = rgb(196, 188, 184),
        airGlare = 0.25,
        haze = 1.15,
        cloudCover = 0.44,
        cloudDensity = 0.36,
        cloudColor = rgb(255, 248, 238),
        tint = rgb(255, 248, 238),
        ccBright = 0.0,
        contrast = 0.05,
        sat = 0.04,
        bloomInt = 0.22,
        bloomSize = 28,
        bloomThr = 1.35,
        rays = 0.075,
        raySpread = 0.72,
        dofDist = 48,
        dofRad = 70,
        dofFar = 0.14,
    },
    Sore = {
        -- Align the golden cloud bank with the afternoon sun over Blok M.
        time = 16.8,
        lat = 11,
        sun = 3.4,
        softness = 0.24,
        ambient = rgb(72, 51, 44),
        sky = rgb(124, 106, 106),
        shiftTop = rgb(173, 75, 18),
        shiftBot = rgb(8, 10, 16),
        exposure = -0.09,
        diffuse = 1,
        specular = 1,
        airStart = 55,
        airDensity = 0.415,
        airOffset = 0.06,
        airColor = rgb(255, 159, 89),
        airDecay = rgb(178, 108, 94),
        airGlare = 0.4,
        haze = 1.65,
        cloudCover = 0.56,
        cloudDensity = 0.55,
        cloudColor = rgb(255, 178, 124),
        wind = Vector3.new(9, 0, 18),
        tint = rgb(255, 218, 181),
        ccBright = 0,
        contrast = 0.045,
        sat = 0.025,
        bloomInt = 0.31,
        bloomSize = 32,
        bloomThr = 1.38,
        rays = 0.072,
        raySpread = 0.77,
        dofDist = 52,
        dofRad = 58,
        dofFar = 0.09,
        sunSize = 6,
        skyYaw = -55,
        skybox = {
            Bk = "rbxassetid://653719502",
            Dn = "rbxassetid://653718790",
            Ft = "rbxassetid://653719067",
            Lf = "rbxassetid://653719190",
            Rt = "rbxassetid://653718931",
            Up = "rbxassetid://653719321",
        },
    },
    Hujan = {
        -- Malam Hujan Lo-Fi: deep cozy twilight-indigo night with glowing warm sanctuary pools
        time = 20.5,
        lat = 18,
        sun = 0.85,
        softness = 0.68,
        ambient = rgb(36, 33, 54),
        sky = rgb(44, 54, 88),
        shiftTop = rgb(118, 134, 186),
        shiftBot = rgb(42, 38, 68),
        exposure = -0.18,
        diffuse = 0.34,
        specular = 0.72,
        airDensity = 0.42,
        airOffset = 0.24,
        airColor = rgb(116, 132, 182),
        airDecay = rgb(62, 70, 112),
        airGlare = 0.15,
        haze = 2.8,
        cloudCover = 0.78,
        cloudDensity = 0.72,
        cloudColor = rgb(98, 108, 142),
        tint = rgb(224, 228, 255),
        ccBright = -0.02,
        contrast = 0.09,
        sat = 0.05,
        bloomInt = 0.58,
        bloomSize = 42,
        bloomThr = 1.05,
        rays = 0.0,
        raySpread = 0.5,
        dofDist = 38,
        dofRad = 58,
        dofFar = 0.24,
    },
}

presets.Senja = presets.Sore

local function effect(className)
    local existing = Lighting:FindFirstChildOfClass(className)
    if existing then return existing end
    local object = Instance.new(className)
    object.Name = "Vidly" .. className
    object.Parent = Lighting
    return object
end

local function apply(name)
    local mood = assert(presets[name], "Unknown lighting mood")
    pcall(function()
        Lighting.LightingStyle = Enum.LightingStyle.Realistic
        Lighting.PrioritizeLightingQuality = true
    end)
    Lighting.ClockTime = mood.time
    Lighting.GeographicLatitude = mood.lat
    Lighting.Brightness = mood.sun
    Lighting.GlobalShadows = true
    Lighting.ShadowSoftness = mood.softness
    Lighting.Ambient = mood.ambient
    Lighting.OutdoorAmbient = mood.sky
    Lighting.ColorShift_Top = mood.shiftTop
    Lighting.ColorShift_Bottom = mood.shiftBot
    Lighting.ExposureCompensation = mood.exposure
    Lighting.EnvironmentDiffuseScale = mood.diffuse
    Lighting.EnvironmentSpecularScale = mood.specular

    local sky = effect("Sky")
    if mood.skybox then
        sky.SkyboxBk = mood.skybox.Bk
        sky.SkyboxDn = mood.skybox.Dn
        sky.SkyboxFt = mood.skybox.Ft
        sky.SkyboxLf = mood.skybox.Lf
        sky.SkyboxRt = mood.skybox.Rt
        sky.SkyboxUp = mood.skybox.Up
        sky.SkyboxOrientation = Vector3.new(0, mood.skyYaw or 0, 0)
        sky.SunAngularSize = mood.sunSize or 18
        sky.CelestialBodiesShown = true
    end

    local air = effect("Atmosphere")
    air.StartDistance = mood.airStart or 0
    air.Density = mood.airDensity
    air.Offset = mood.airOffset
    air.Color = mood.airColor
    air.Decay = mood.airDecay
    air.Glare = mood.airGlare
    air.Haze = mood.haze

    -- The engine drifts dynamic clouds over the fixed high cloud layer.
    workspace.GlobalWind = mood.wind or initialWind
    if Terrain then
        local clouds = Terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
        clouds.Name = "VidlyClouds"
        clouds.Enabled = true
        clouds.Cover = mood.cloudCover
        clouds.Density = mood.cloudDensity
        clouds.Color = mood.cloudColor
        clouds.Parent = Terrain
    end

    local grade = effect("ColorCorrectionEffect")
    grade.Enabled = true
    grade.TintColor = mood.tint
    grade.Brightness = mood.ccBright
    grade.Contrast = mood.contrast
    grade.Saturation = mood.sat

    local bloom = effect("BloomEffect")
    bloom.Enabled = true
    bloom.Intensity = mood.bloomInt
    bloom.Size = mood.bloomSize
    bloom.Threshold = mood.bloomThr

    local sun = effect("SunRaysEffect")
    sun.Enabled = mood.rays > 0
    sun.Intensity = mood.rays
    sun.Spread = mood.raySpread

    local focus = effect("DepthOfFieldEffect")
    focus.Enabled = mood.dofFar > 0
    focus.FocusDistance = mood.dofDist
    focus.InFocusRadius = mood.dofRad
    focus.NearIntensity = 0
    focus.FarIntensity = mood.dofFar
end

return {apply = apply, presets = presets}
