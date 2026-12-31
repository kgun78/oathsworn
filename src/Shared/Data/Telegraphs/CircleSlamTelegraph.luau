--!strict
-- Layer 1 (Data): circular ground slam. One entry drives both the damage area and its marker.

return {
	Id = "CircleSlam",
	Shape = "Circle",
	Radius = 8.5, -- Studs
	ForwardOffsetRatio = 0.45, -- Center sits this fraction of the radius ahead of the attacker
	WindupSeconds = 1.5,

	-- Accessibility: the icon and label pair with the colors and ground shape.
	Icon = "⚠",
	LabelKey = "SlamWarning", -- Key in Glossary
	OuterRGB = { r = 255, g = 85, b = 55 },
	InnerRGB = { r = 255, g = 190, b = 60 },
	LabelRGB = { r = 255, g = 235, b = 120 },
}
