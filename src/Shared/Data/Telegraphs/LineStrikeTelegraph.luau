--!strict
-- Layer 1 (Data): straight line strike starting at the attacker and running along its facing.

return {
	Id = "LineStrike",
	Shape = "Line",
	Length = 18, -- Studs
	Width = 4, -- Studs
	WindupSeconds = 1.2,

	Icon = "➤",
	LabelKey = "LineWarning",
	OuterRGB = { r = 180, g = 90, b = 255 },
	InnerRGB = { r = 225, g = 185, b = 255 },
	LabelRGB = { r = 240, g = 220, b = 255 },
}
