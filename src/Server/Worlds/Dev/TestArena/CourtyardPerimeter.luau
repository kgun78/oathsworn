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

-- Helper: constructs a lit bronze fire brazier at (bx, bz).
local function buildBrazier(parent: Instance, index: number, bx: number, bz: number)
	makePart(
		parent,
		"BronzeBrazier_" .. tostring(index),
		Vector3.new(3.0, 2.6, 3.0),
		CFrame.new(bx, 1.3, bz),
		CourtyardPalette.GILDED_BRONZE,
		Enum.Material.Metal
	)

	local ember = makePart(
		parent,
		"BrazierFlame_" .. tostring(index),
		Vector3.new(2.1, 0.8, 2.1),
		CFrame.new(bx, 2.8, bz),
		CourtyardPalette.BRAZIER_EMBER,
		Enum.Material.Neon,
		Enum.PartType.Ball,
		false
	)

	local fire = Instance.new("Fire")
	fire.Heat = 6
	fire.Size = 4
	fire.Color = CourtyardPalette.BRAZIER_FIRE
	fire.SecondaryColor = CourtyardPalette.BRAZIER_FIRE_SECONDARY
	fire.Parent = ember

	local pointLight = Instance.new("PointLight")
	pointLight.Color = CourtyardPalette.BRAZIER_LIGHT
	pointLight.Brightness = 1.6
	pointLight.Range = 26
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
			Vector3.new(ArenaConfig.ColumnDiameter * 1.45, 2.0, ArenaConfig.ColumnDiameter * 1.45),
			CFrame.new(cx, 1.0, cz),
			CourtyardPalette.WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		makePart(
			parent,
			"DoricColumn_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnHeight, ArenaConfig.ColumnDiameter, ArenaConfig.ColumnDiameter),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight / 2, cz) * CFrame.Angles(0, 0, math.rad(90)),
			CourtyardPalette.IVORY_MARBLE,
			Enum.Material.Marble,
			Enum.PartType.Cylinder
		)

		makePart(
			parent,
			"ColumnCapital_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnDiameter * 1.5, 1.8, ArenaConfig.ColumnDiameter * 1.5),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight + 0.9, cz),
			CourtyardPalette.WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		if i % 2 == 1 then
			local bx = math.cos(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)
			local bz = math.sin(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)
			buildBrazier(parent, i, bx, bz)
		end
	end
end

return CourtyardPerimeter
