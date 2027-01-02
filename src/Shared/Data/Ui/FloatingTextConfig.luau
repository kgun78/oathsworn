--!strict
-- Layer 1 (Data): floating combat text popups: motion, size and per-event colors.

local FloatingTextConfig = {
	AnchorSize = 0.2, -- Invisible anchor Part dimensions (studs)
	SpawnHeightOffset = 3.5, -- Studs above the target position
	StackedHeightOffset = 1.5, -- Extra studs for a second popup on the same event
	JitterBound = 15, -- Horizontal jitter bound in tenths of a stud
	JitterScale = 0.1,
	RandomSeed = 1729,
	BillboardWidth = 160,
	BillboardHeight = 40,
	TextSize = 20,
	TextStrokeTransparency = 0.2,
	RiseDistance = 2.88,
	RiseSteps = 24,
	LifetimeSeconds = 0.6,

	Colors = {
		IncomingDamageRGB = { r = 255, g = 75, b = 75 },
		StaticSurgeRGB = { r = 95, g = 215, b = 255 },
		PrimaryDamageRGB = { r = 255, g = 225, b = 110 },
		HealingRGB = { r = 90, g = 240, b = 130 },
		RallyChargeRGB = { r = 255, g = 210, b = 80 },
		DodgedRGB = { r = 225, g = 230, b = 245 },
	},
}

return FloatingTextConfig
