-- Layer 1 (Data): how a dungeon's rooms are chosen. See docs/DUNGEON_DESIGN.md.

return {
	-- Room kinds in walking order. Each step is a different room.
	Sequence = { "Start", "Combat", "Combat", "Combat", "Rest", "Boss" },
	-- Combat room shapes by party size.
	SoloShapes = { "SquareSmall", "SquareMedium", "RectangleShort", "LMedium" },
	PartyShapes = { "SquareMedium", "SquareLarge", "SquareHuge", "RectangleLong", "LLarge" },
	PartyFrom = 2, -- Heroes needed to count as a party

	-- Limits that stop a search that cannot fit its rooms.
	MaxPlacements = 300, -- Rooms tried before starting the search over
	MaxRestarts = 5,
	SeedRetries = 5, -- Following seeds tried if one cannot be chained
}
