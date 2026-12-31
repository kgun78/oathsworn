--!strict
-- Layer 3 (Server Presentation - Single Responsibility): the ring of Doric columns and lit
-- braziers around the combat zone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)
-- Shared anchored-Part helper keeps smoothing/collision defaults identical across builders.
local PartFactory = require(script.Parent.PartFactory)
local CourtyardPalette = require(script.Parent.CourtyardPalette)
local makePart = PartFactory.makePart

local CourtyardPerimeter = {}

local BRAZIER = ArenaConfig.Brazier

local function toVector3(size: { x: number, y: number, z: number }): Vector3
	return Vector3.new(size.x, size.y, size.z)
end

-- Helper: constructs a lit bronze fire brazier at (bx, bz).
local function buildBrazier(parent: Instance, index: number, bx: number, bz: number)
	makePart(
		parent,
		"BronzeBrazier_" .. tostring(index),
		toVector3(BRAZIER.BowlSize),
		CFrame.new(bx, BRAZIER.BowlSize.y / 2, bz),
		CourtyardPalette.GILDED_BRONZE,
		Enum.Material.Metal
	)

	local ember = makePart(
		parent,
		"BrazierFlame_" .. tostring(index),
		toVector3(BRAZIER.FlameSize),
		CFrame.new(bx, BRAZIER.FlameHeight, bz),
		CourtyardPalette.BRAZIER_EMBER,
		Enum.Material.Neon,
		Enum.PartType.Ball,
		false
	)

	local fire = Instance.new("Fire")
	fire.Heat = BRAZIER.FireHeat
	fire.Size = BRAZIER.FireSize
	fire.Color = CourtyardPalette.BRAZIER_FIRE
	fire.SecondaryColor = CourtyardPalette.BRAZIER_FIRE_SECONDARY
	fire.Parent = ember

	local pointLight = Instance.new("PointLight")
	pointLight.Color = CourtyardPalette.BRAZIER_LIGHT
	pointLight.Brightness = BRAZIER.LightBrightness
	pointLight.Range = BRAZIER.LightRange
	pointLight.Parent = ember
end

-- Places the columns, with alternating braziers, outside the combat zone.
function CourtyardPerimeter.build(parent: Instance)
	for i = 1, ArenaConfig.ColumnCount do
		local angle = ((i - 1) / ArenaConfig.ColumnCount) * math.pi * 2
		local cx = math.cos(angle) * ArenaConfig.PerimeterColumnRadius
		local cz = math.sin(angle) * ArenaConfig.PerimeterColumnRadius

		makePart(
			parent,
			"ColumnPlinth_" .. tostring(i),
			Vector3.new(
				ArenaConfig.ColumnDiameter * ArenaConfig.PlinthWidthRatio,
				ArenaConfig.PlinthHeight,
				ArenaConfig.ColumnDiameter * ArenaConfig.PlinthWidthRatio
			),
			CFrame.new(cx, ArenaConfig.PlinthHeight / 2, cz),
			CourtyardPalette.WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		makePart(
			parent,
			"DoricColumn_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnHeight, ArenaConfig.ColumnDiameter, ArenaConfig.ColumnDiameter),
			CFrame.new(cx, ArenaConfig.PlinthHeight + ArenaConfig.ColumnHeight / 2, cz)
				* CFrame.Angles(0, 0, math.rad(90)),
			CourtyardPalette.IVORY_MARBLE,
			Enum.Material.Marble,
			Enum.PartType.Cylinder
		)

		makePart(
			parent,
			"ColumnCapital_" .. tostring(i),
			Vector3.new(
				ArenaConfig.ColumnDiameter * ArenaConfig.CapitalWidthRatio,
				ArenaConfig.CapitalHeight,
				ArenaConfig.ColumnDiameter * ArenaConfig.CapitalWidthRatio
			),
			CFrame.new(cx, ArenaConfig.PlinthHeight + ArenaConfig.ColumnHeight + ArenaConfig.CapitalHeight / 2, cz),
			CourtyardPalette.WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		if (i - 1) % BRAZIER.EveryNthColumn == 0 then
			local bx = math.cos(angle) * (ArenaConfig.PerimeterColumnRadius - BRAZIER.Inset)
			local bz = math.sin(angle) * (ArenaConfig.PerimeterColumnRadius - BRAZIER.Inset)
			buildBrazier(parent, i, bx, bz)
		end
	end
end

return CourtyardPerimeter
