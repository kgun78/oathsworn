--!strict
-- Layer 1 (Data): Pure primitive configuration table for Slice 5 Greek Temple Arena & Atmosphere.
-- Contains zero Roblox types or globals so it remains 100% engine-agnostic and testable in Lune.

local ArenaConfig = {
	-- Courtyard Dimensions (Wide & Snag-Free for 45-degree Isometric Camera & Dash Mobility)
	CourtyardSize = 160, -- Total width/depth of the walkable marble temple plaza in studs
	FloorThickness = 2, -- Thickness of the main courtyard slab
	PerimeterColumnRadius = 68, -- Distance from center (0, 0) where outer temple columns stand
	ColumnCount = 12, -- Number of fluted Doric columns ringing the outer edge
	ColumnHeight = 26, -- Height of perimeter columns
	ColumnDiameter = 4.2, -- Diameter of each column shaft

	-- Ceremonial Bronze & Marble Floor Inlays
	CenterMedallionRadius = 18, -- Decorative inner bronze ring at (0, 0)
	OuterArenaRingRadius = 46, -- Outer boundary ring marking the main combat arena

	-- Waystone Checkpoint (South Entrance Plaza, safely clear of Temple Minotaur aggro)
	WaystonePos = { x = 0, z = 34 }, -- 34 studs south of center (Minotaur spawns at z = -22, aggro 28)
	WaystoneHealRadius = 8.0, -- Distance in studs within which the Waystone restores Vitality

	-- Golden-Hour Sunlight & Atmosphere Tuning (Hades / Darksiders Genesis palette)
	SunClockTime = 16.4, -- Late afternoon golden hour for dramatic diagonal shadows
	SunGeographicLatitude = 38.0, -- Mediterranean latitude
	AmbientRGB = { r = 82, g = 78, b = 96 }, -- Cool twilight-violet shadow fill for warm/cool contrast
	OutdoorAmbientRGB = { r = 115, g = 108, b = 122 },
	SunColorRGB = { r = 255, g = 224, b = 175 }, -- Warm golden sunlight
	Brightness = 2.6,
	AtmosphereDensity = 0.28,
	AtmosphereHaze = 1.6,
}

return ArenaConfig
