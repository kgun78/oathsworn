--!strict
-- Layer 3 (Server Presentation - Single Responsibility):
-- Configures Roblox Future lighting, golden-hour Mediterranean Atmosphere, Bloom, and ColorCorrection.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)

local TempleLighting = {}

-- Removes prior post-processing effects so Studio playtests start cleanly.
local function clearPostProcessing()
	for _, child in ipairs(Lighting:GetChildren()) do
		if
			child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("SunRaysEffect")
		then
			child:Destroy()
		end
	end
end

-- Applies golden-hour sunlight, cool shadow fill, atmospheric haze, bloom, and painterly color grading.
function TempleLighting.apply()
	Lighting.ClockTime = ArenaConfig.SunClockTime
	Lighting.GeographicLatitude = ArenaConfig.SunGeographicLatitude
	Lighting.Brightness = ArenaConfig.Brightness
	Lighting.Ambient = Color3.fromRGB(ArenaConfig.AmbientRGB.r, ArenaConfig.AmbientRGB.g, ArenaConfig.AmbientRGB.b)
	Lighting.OutdoorAmbient = Color3.fromRGB(
		ArenaConfig.OutdoorAmbientRGB.r,
		ArenaConfig.OutdoorAmbientRGB.g,
		ArenaConfig.OutdoorAmbientRGB.b
	)
	Lighting.ColorShift_Top =
		Color3.fromRGB(ArenaConfig.SunColorRGB.r, ArenaConfig.SunColorRGB.g, ArenaConfig.SunColorRGB.b)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.85
	Lighting.EnvironmentSpecularScale = 0.9

	clearPostProcessing()

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = ArenaConfig.AtmosphereDensity
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(245, 215, 175)
	atmosphere.Decay = Color3.fromRGB(165, 130, 115)
	atmosphere.Glare = 0.35
	atmosphere.Haze = ArenaConfig.AtmosphereHaze
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 24
	bloom.Threshold = 1.15
	bloom.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Brightness = 0.03
	colorCorrection.Contrast = 0.14
	colorCorrection.Saturation = 0.16
	colorCorrection.TintColor = Color3.fromRGB(255, 248, 238)
	colorCorrection.Parent = Lighting
end

return TempleLighting
