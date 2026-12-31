--!strict
-- Layer 3 (Server Presentation - Single Responsibility):
-- Builds the snag-free Greek marble plaza inside a self-contained zone Folder: floor, perimeter
-- balustrades and bronze inlays. CourtyardPerimeter adds the columns and braziers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)
-- Shared anchored-Part helper keeps smoothing/collision defaults identical across builders.
local PartFactory = require(script.Parent.PartFactory)
local CourtyardPalette = require(script.Parent.CourtyardPalette)
local makePart = PartFactory.makePart
local CourtyardPerimeter = require(script.Parent.CourtyardPerimeter)

local CourtyardGeometry = {}

-- Turns a Cylinder part's axis upright so it reads as a flat disc.
local FLAT_DISC = CFrame.Angles(0, 0, math.rad(90))

local function buildFloor(arenaFolder: Folder)
	-- Main marble plaza floor slab (top sits at Y = 0).
	local floorSize = Vector3.new(ArenaConfig.CourtyardSize, ArenaConfig.FloorThickness, ArenaConfig.CourtyardSize)
	makePart(
		arenaFolder,
		"MarbleCourtyardFloor",
		floorSize,
		CFrame.new(0, -ArenaConfig.FloorThickness / 2, 0),
		CourtyardPalette.IVORY_MARBLE,
		Enum.Material.Marble
	)
end

local function buildBalustrades(arenaFolder: Folder)
	-- Raised perimeter balustrades so players cannot walk off the terrace.
	local halfSpan = ArenaConfig.CourtyardSize / 2
	local borderHeight, borderThick = ArenaConfig.BalustradeHeight, ArenaConfig.BalustradeThickness
	local fullSpan = ArenaConfig.CourtyardSize + borderThick
	local walls = {
		{ pos = Vector3.new(0, borderHeight / 2, -halfSpan), size = Vector3.new(fullSpan, borderHeight, borderThick) },
		{ pos = Vector3.new(0, borderHeight / 2, halfSpan), size = Vector3.new(fullSpan, borderHeight, borderThick) },
		{
			pos = Vector3.new(-halfSpan, borderHeight / 2, 0),
			size = Vector3.new(borderThick, borderHeight, ArenaConfig.CourtyardSize),
		},
		{
			pos = Vector3.new(halfSpan, borderHeight / 2, 0),
			size = Vector3.new(borderThick, borderHeight, ArenaConfig.CourtyardSize),
		},
	}
	for i, wall in ipairs(walls) do
		makePart(
			arenaFolder,
			"TempleBalustrade_" .. tostring(i),
			wall.size,
			CFrame.new(wall.pos),
			CourtyardPalette.WARM_LIMESTONE,
			Enum.Material.Limestone
		)
	end
end

local function buildInlays(arenaFolder: Folder)
	-- Non-colliding flush floor inlays for isometric spatial orientation.
	local outerDiam = ArenaConfig.OuterArenaRingRadius * 2
	makePart(
		arenaFolder,
		"OuterBronzeRing",
		Vector3.new(ArenaConfig.OuterRingThickness, outerDiam, outerDiam),
		CFrame.new(0, ArenaConfig.OuterRingLift, 0) * FLAT_DISC,
		CourtyardPalette.GILDED_BRONZE,
		Enum.Material.Metal,
		Enum.PartType.Cylinder,
		false
	)

	local innerDiam = outerDiam - ArenaConfig.BronzeBandWidth
	makePart(
		arenaFolder,
		"InnerMarbleField",
		Vector3.new(ArenaConfig.InnerFieldThickness, innerDiam, innerDiam),
		CFrame.new(0, ArenaConfig.InnerFieldLift, 0) * FLAT_DISC,
		CourtyardPalette.IVORY_MARBLE,
		Enum.Material.Marble,
		Enum.PartType.Cylinder,
		false
	)

	local medallionDiam = ArenaConfig.CenterMedallionRadius * 2
	makePart(
		arenaFolder,
		"CenterSunMedallion",
		Vector3.new(ArenaConfig.MedallionThickness, medallionDiam, medallionDiam),
		CFrame.new(0, ArenaConfig.MedallionLift, 0) * FLAT_DISC,
		CourtyardPalette.DARK_SLATE_TRIM,
		Enum.Material.Slate,
		Enum.PartType.Cylinder,
		false
	)
end

-- Builds the Greek Temple Courtyard and returns its containing Folder for clean Zone management.
function CourtyardGeometry.build(): Folder
	local defaultBaseplate = Workspace:FindFirstChild("Baseplate")
	if defaultBaseplate and defaultBaseplate:IsA("BasePart") then
		defaultBaseplate:Destroy()
	end

	local existingArena = Workspace:FindFirstChild("GreekTempleArena")
	if existingArena then
		existingArena:Destroy()
	end

	local arenaFolder = Instance.new("Folder")
	arenaFolder.Name = "GreekTempleArena"
	arenaFolder.Parent = Workspace

	buildFloor(arenaFolder)
	buildBalustrades(arenaFolder)
	buildInlays(arenaFolder)
	CourtyardPerimeter.build(arenaFolder)
	return arenaFolder
end

return CourtyardGeometry
