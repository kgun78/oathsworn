--!strict
-- Layer 1 (Data): 3D ground indicators for player targeting. A circle marks a move
-- destination and a diamond marks an enemy, so the two differ by shape and not only color.

local WorldIndicatorConfig = {
	ColorRGB = { r = 90, g = 225, b = 255 },

	MoveMarker = { Height = 0.12, Diameter = 2.8, Y = 0.08, Transparency = 0.25 },

	Diamond = {
		Size = 4.6,
		Height = 0.08,
		YawDegrees = 45,
		Transparency = 0.35,
		SelectedY = 0.05, -- Click-to-target selection
		ChaseY = 0.09, -- Sits slightly higher so it wins over the selection diamond
	},
}

return WorldIndicatorConfig
