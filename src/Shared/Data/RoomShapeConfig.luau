-- Layer 1 (Data): the base room shapes. A room file names one of these and fills it in.
-- Sizes are in map squares and include the outer walls. They are provisional until the first
-- three rooms have been walked (docs/DUNGEON_DESIGN.md).

return {
	-- Narrowest arm of an L shape, walls included.
	MinArmSquares = 8,

	Shapes = {
		SquareSmall = { Form = "Rectangle", Width = 20, Height = 20, Enemies = 3 },
		SquareMedium = { Form = "Rectangle", Width = 25, Height = 25, Enemies = 5 },
		SquareLarge = { Form = "Rectangle", Width = 30, Height = 30, Enemies = 7 },
		-- Only parties of two or more draw this one when dungeons are generated.
		SquareHuge = { Form = "Rectangle", Width = 35, Height = 35, Enemies = 9, PartyOnly = true },
		-- Rectangles may be drawn either way round.
		RectangleShort = { Form = "Rectangle", Width = 20, Height = 25, Enemies = 4 },
		RectangleLong = { Form = "Rectangle", Width = 20, Height = 35, Enemies = 6 },
		-- An L must fit inside these and have one corner missing.
		LMedium = { Form = "L", Width = 25, Height = 25, Enemies = 5 },
		LLarge = { Form = "L", Width = 30, Height = 30, Enemies = 7 },
	},
}
