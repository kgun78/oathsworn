--!strict
-- Layer 1 (Data): the bottom-right thumb arc. Offsets (dx, dy) are from the bottom-right
-- anchor. Labels and key hints come from `Glossary`. `reserved = true` renders a disabled,
-- unbound button for abilities that are declared but not yet implemented.

local ThumbArcConfig = {
	FrameWidth = 180,
	FrameHeight = 150,
	PrimaryButtonSize = 62,
	SecondaryButtonSize = 46,
	ButtonTransparency = 0.1,
	FillSmoothingRate = 14, -- How quickly bubble fills catch up (higher is snappier)
	SurgeHoldSeconds = 0.4, -- How long ATK must be held to cast Surge
	OathFervorCosts = {}, -- Fervor cost of each Oath ability; add one here as it ships

	Buttons = {
		{ id = "PRIMARY", dx = 0, dy = 0, isPrimary = true, reserved = false },
		{ id = "DODGE", dx = -74, dy = -4, isPrimary = false, reserved = false },
		{ id = "OATH_I", dx = -68, dy = -56, isPrimary = false, reserved = true },
		{ id = "OATH_II", dx = -34, dy = -92, isPrimary = false, reserved = true },
		{ id = "OATH_III", dx = 14, dy = -82, isPrimary = false, reserved = true },
		{ id = "RALLY", dx = -126, dy = -4, isPrimary = false, reserved = false },
	},
}

return ThumbArcConfig
