-- Layer 1 (Data): sizes and placeholder colors for building a room from its text map.
-- All lengths are in studs. Themes replace the look in ROADMAP Slice 14.5.

return {
	FolderName = "TestRoom", -- The built room's folder; its WalkMap value holds its map
	WalkMapName = "WalkMap", -- Value inside the built folder that holds the map's text rows
	CellSize = 4, -- One map square
	FloorThickness = 1, -- The floor's top surface sits at Y = 0
	WallHeight = 4, -- Low, so the isometric camera can see past
	BarrierHeight = 20, -- Invisible walls over pits and outside doorways
	PitDepth = 8,
	DoorMarkThickness = 0.1,
	-- Enemy spot markers differ by shape as well as color: squares melee, discs ranged.
	SpotSize = 2.4,
	SpotThickness = 0.1,
	-- Slow ground carries raised ripples, so it never relies on color alone.
	RippleSize = { x = 2.4, y = 0.1, z = 0.3 },
	RippleSpacing = 1.4,
	HeroLift = 3, -- Root height above the floor when a hero is placed
	HeroSpacing = 3, -- Gap between party members at the start

	FloorRGB = { r = 192, g = 180, b = 162 },
	WallRGB = { r = 110, g = 100, b = 92 },
	DoorRGB = { r = 186, g = 142, b = 74 },
	PitRGB = { r = 14, g = 12, b = 18 },
	SlowRGB = { r = 98, g = 92, b = 62 },
	RippleRGB = { r = 150, g = 142, b = 100 },
	MeleeRGB = { r = 198, g = 56, b = 52 },
	RangedRGB = { r = 48, g = 135, b = 225 },
}
