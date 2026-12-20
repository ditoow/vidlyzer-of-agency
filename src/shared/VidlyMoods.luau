-- Environment presets are local to the viewer. No server replication or polling.
local Lighting = game:GetService("Lighting")
local rgb = Color3.fromRGB

local presets = {
    Pagi = {time = 9, sun = 2.45, ambient = rgb(133, 134, 143), sky = rgb(173, 184, 202),
        tint = rgb(255, 253, 247), exposure = -0.12, haze = 0.7, rays = 0.035},
    Sore = {time = 16.25, sun = 2.9, ambient = rgb(122, 104, 105), sky = rgb(169, 153, 154),
        tint = rgb(255, 242, 226), exposure = -0.06, haze = 1.25, rays = 0.065},
    Hujan = {time = 20.5, sun = 1.55, ambient = rgb(72, 68, 99), sky = rgb(67, 85, 129),
        tint = rgb(226, 227, 255), exposure = 0.02, haze = 2.3, rays = 0},
}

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
    Lighting.Brightness = mood.sun
    Lighting.GlobalShadows = true
    Lighting.ShadowSoftness = 0.38
    Lighting.GeographicLatitude = 23
    Lighting.Ambient = mood.ambient
    Lighting.OutdoorAmbient = mood.sky
    Lighting.ExposureCompensation = mood.exposure
    Lighting.EnvironmentDiffuseScale = 0.52
    Lighting.EnvironmentSpecularScale = 0.48

    local air = effect("Atmosphere")
    air.Density = if name == "Hujan" then 0.39 else 0.27
    air.Haze = mood.haze
    air.Color = if name == "Hujan" then rgb(158, 174, 224) else rgb(255, 237, 215)
    local grade = effect("ColorCorrectionEffect")
    grade.Enabled = true
    grade.TintColor = mood.tint
    grade.Contrast = 0.045
    grade.Saturation = 0.035
    local bloom = effect("BloomEffect")
    bloom.Enabled = true
    bloom.Intensity = if name == "Hujan" then 0.32 else 0.14
    bloom.Size = 23
    bloom.Threshold = 1.65
    local sun = effect("SunRaysEffect")
    sun.Enabled = true
    sun.Intensity = mood.rays
    local focus = effect("DepthOfFieldEffect")
    focus.Enabled = true
    focus.FocusDistance = 50
    focus.InFocusRadius = 72
    focus.NearIntensity = 0
    focus.FarIntensity = 0.14
end

return {apply = apply}
