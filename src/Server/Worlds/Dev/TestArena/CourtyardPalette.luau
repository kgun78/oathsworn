--!strict
-- Layer 3 (Server Presentation - Single Responsibility): courtyard colors, converted once from
-- Layer 1 ArenaConfig so visual tuning stays data-driven.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)

local CourtyardPalette = {}

CourtyardPalette.IVORY_MARBLE =
	Color3.fromRGB(ArenaConfig.IvoryMarbleRGB.r, ArenaConfig.IvoryMarbleRGB.g, ArenaConfig.IvoryMarbleRGB.b)
CourtyardPalette.WARM_LIMESTONE =
	Color3.fromRGB(ArenaConfig.WarmLimestoneRGB.r, ArenaConfig.WarmLimestoneRGB.g, ArenaConfig.WarmLimestoneRGB.b)
CourtyardPalette.GILDED_BRONZE =
	Color3.fromRGB(ArenaConfig.GildedBronzeRGB.r, ArenaConfig.GildedBronzeRGB.g, ArenaConfig.GildedBronzeRGB.b)
CourtyardPalette.DARK_SLATE_TRIM =
	Color3.fromRGB(ArenaConfig.DarkSlateTrimRGB.r, ArenaConfig.DarkSlateTrimRGB.g, ArenaConfig.DarkSlateTrimRGB.b)
CourtyardPalette.BRAZIER_EMBER =
	Color3.fromRGB(ArenaConfig.BrazierEmberRGB.r, ArenaConfig.BrazierEmberRGB.g, ArenaConfig.BrazierEmberRGB.b)
CourtyardPalette.BRAZIER_FIRE =
	Color3.fromRGB(ArenaConfig.BrazierFireRGB.r, ArenaConfig.BrazierFireRGB.g, ArenaConfig.BrazierFireRGB.b)
CourtyardPalette.BRAZIER_FIRE_SECONDARY = Color3.fromRGB(
	ArenaConfig.BrazierFireSecondaryRGB.r,
	ArenaConfig.BrazierFireSecondaryRGB.g,
	ArenaConfig.BrazierFireSecondaryRGB.b
)
CourtyardPalette.BRAZIER_LIGHT =
	Color3.fromRGB(ArenaConfig.BrazierLightRGB.r, ArenaConfig.BrazierLightRGB.g, ArenaConfig.BrazierLightRGB.b)

return CourtyardPalette
