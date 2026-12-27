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
	Lighting.EnvironmentDiffuseScale = ArenaConfig.EnvironmentDiffuseScale
	Lighting.EnvironmentSpecularScale = ArenaConfig.EnvironmentSpecularScale

	clearPostProcessing()

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = ArenaConfig.AtmosphereDensity
	atmosphere.Offset = ArenaConfig.AtmosphereOffset
	atmosphere.Color = Color3.fromRGB(
		ArenaConfig.AtmosphereColorRGB.r,
		ArenaConfig.AtmosphereColorRGB.g,
		ArenaConfig.AtmosphereColorRGB.b
	)
	atmosphere.Decay = Color3.fromRGB(
		ArenaConfig.AtmosphereDecayRGB.r,
		ArenaConfig.AtmosphereDecayRGB.g,
		ArenaConfig.AtmosphereDecayRGB.b
	)
	atmosphere.Glare = ArenaConfig.AtmosphereGlare
	atmosphere.Haze = ArenaConfig.AtmosphereHaze
	atmosphere.Parent = Lighting

	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = ArenaConfig.BloomIntensity
	bloom.Size = ArenaConfig.BloomSize
	bloom.Threshold = ArenaConfig.BloomThreshold
	bloom.Parent = Lighting

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Brightness = ArenaConfig.ColorCorrectionBrightness
	colorCorrection.Contrast = ArenaConfig.ColorCorrectionContrast
	colorCorrection.Saturation = ArenaConfig.ColorCorrectionSaturation
	colorCorrection.TintColor = Color3.fromRGB(
		ArenaConfig.ColorCorrectionTintRGB.r,
		ArenaConfig.ColorCorrectionTintRGB.g,
		ArenaConfig.ColorCorrectionTintRGB.b
	)
	colorCorrection.Parent = Lighting
end

return TempleLighting
