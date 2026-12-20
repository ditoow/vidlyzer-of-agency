-- Environment presets are local to the viewer. No server replication or polling.
-- Soft Cozy Realism: Early Dusk ("Sore") default with warm amber pools & cool twilight depth.
local Lighting = game:GetService("Lighting")
local Terrain = workspace:FindFirstChildOfClass("Terrain")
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
        -- Warm Orange Sunset (Senja Hangat): luminous golden-orange sky, soft shadows, cozy warm interior
        time = 17.30,
        lat = 18,
        sun = 2.45,
        softness = 0.60,
        ambient = rgb(118, 92, 84),
        sky = rgb(164, 128, 114),
        shiftTop = rgb(255, 190, 126),
        shiftBot = rgb(146, 108, 104),
        exposure = 0.04,
        diffuse = 0.56,
        specular = 0.62,
        airDensity = 0.30,
        airOffset = 0.14,
        airColor = rgb(255, 196, 146),
        airDecay = rgb(224, 142, 118),
        airGlare = 0.55,
        haze = 1.85,
        cloudCover = 0.52,
        cloudDensity = 0.42,
        cloudColor = rgb(255, 208, 162),
        tint = rgb(255, 240, 220),
        ccBright = 0.02,
        contrast = 0.06,
        sat = 0.08,
        bloomInt = 0.30,
        bloomSize = 32,
        bloomThr = 1.25,
        rays = 0.14,
        raySpread = 0.88,
        dofDist = 46,
        dofRad = 68,
        dofFar = 0.16,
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

    local air = effect("Atmosphere")
    air.Density = mood.airDensity
    air.Offset = mood.airOffset
    air.Color = mood.airColor
    air.Decay = mood.airDecay
    air.Glare = mood.airGlare
    air.Haze = mood.haze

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
    focus.Enabled = true
    focus.FocusDistance = mood.dofDist
    focus.InFocusRadius = mood.dofRad
    focus.NearIntensity = 0
    focus.FarIntensity = mood.dofFar
end

return {apply = apply, presets = presets}
