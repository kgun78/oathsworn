--!strict
-- Layer 3 (Server Mapper): turns the PascalCase room shape and dungeon layout tables into the
-- camelCase rules `Core/` reads. It uses nothing from the engine, so tests load it directly.

local LayoutRulesMapper = {}

-- `config` is RoomShapeConfig. Returns `RoomShapeRules.ShapeRules`.
function LayoutRulesMapper.shapes(config: any)
	local shapes: { [string]: { form: string, width: number, height: number, enemies: number } } = {}
	for name, shape in pairs(config.Shapes) do
		shapes[name] = { form = shape.Form, width = shape.Width, height = shape.Height, enemies = shape.Enemies }
	end
	return { minArmSquares = config.MinArmSquares :: number, shapes = shapes }
end

-- `config` is DungeonLayoutConfig. Returns `DungeonLayoutComposer.LayoutRules`.
function LayoutRulesMapper.layout(config: any)
	return {
		sequence = config.Sequence :: { string },
		soloShapes = config.SoloShapes :: { string },
		partyShapes = config.PartyShapes :: { string },
		partyFrom = config.PartyFrom :: number,
		maxPlacements = config.MaxPlacements :: number,
		maxRestarts = config.MaxRestarts :: number,
	}
end

return LayoutRulesMapper
