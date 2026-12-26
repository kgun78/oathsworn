--!strict
-- Layer 3 (Server Presentation - Single Responsibility):
-- Builds the snag-free Greek marble plaza, perimeter balustrades, bronze floor inlays,
-- Doric perimeter columns, and lit fire braziers inside a self-contained zone Folder.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)

local CourtyardGeometry = {}

local IVORY_MARBLE = Color3.fromRGB(224, 216, 202)
local WARM_LIMESTONE = Color3.fromRGB(192, 180, 162)
local GILDED_BRONZE = Color3.fromRGB(186, 142, 74)
local DARK_SLATE_TRIM = Color3.fromRGB(64, 68, 78)

-- Helper: creates an anchored structural Part inside `parent`.
local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?,
	canCollide: boolean?
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Shape = shape or Enum.PartType.Block
	part.Anchored = true
	part.CanCollide = if canCollide ~= nil then canCollide else true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Helper: constructs a lit bronze fire brazier at (bx, bz).
local function buildBrazier(parent: Instance, index: number, bx: number, bz: number)
	makePart(
		parent,
		"BronzeBrazier_" .. tostring(index),
		Vector3.new(3.0, 2.6, 3.0),
		CFrame.new(bx, 1.3, bz),
		GILDED_BRONZE,
		Enum.Material.Metal
	)

	local ember = makePart(
		parent,
		"BrazierFlame_" .. tostring(index),
		Vector3.new(2.1, 0.8, 2.1),
		CFrame.new(bx, 2.8, bz),
		Color3.fromRGB(255, 145, 45),
		Enum.Material.Neon,
		Enum.PartType.Ball,
		false
	)

	local fire = Instance.new("Fire")
	fire.Heat = 6
	fire.Size = 4
	fire.Color = Color3.fromRGB(255, 165, 55)
	fire.SecondaryColor = Color3.fromRGB(255, 85, 25)
	fire.Parent = ember

	local pointLight = Instance.new("PointLight")
	pointLight.Color = Color3.fromRGB(255, 175, 85)
	pointLight.Brightness = 1.6
	pointLight.Range = 26
	pointLight.Parent = ember
end

-- Helper: places the perimeter ring of Doric columns and alternating braziers outside the combat zone.
local function buildPerimeterRing(parent: Instance)
	for i = 1, ArenaConfig.ColumnCount do
		local angle = ((i - 1) / ArenaConfig.ColumnCount) * math.pi * 2
		local cx = math.cos(angle) * ArenaConfig.PerimeterColumnRadius
		local cz = math.sin(angle) * ArenaConfig.PerimeterColumnRadius

		makePart(
			parent,
			"ColumnPlinth_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnDiameter * 1.45, 2.0, ArenaConfig.ColumnDiameter * 1.45),
			CFrame.new(cx, 1.0, cz),
			WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		makePart(
			parent,
			"DoricColumn_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnHeight, ArenaConfig.ColumnDiameter, ArenaConfig.ColumnDiameter),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight / 2, cz) * CFrame.Angles(0, 0, math.rad(90)),
			IVORY_MARBLE,
			Enum.Material.Marble,
			Enum.PartType.Cylinder
		)

		makePart(
			parent,
			"ColumnCapital_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnDiameter * 1.5, 1.8, ArenaConfig.ColumnDiameter * 1.5),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight + 0.9, cz),
			WARM_LIMESTONE,
			Enum.Material.Limestone
		)

		if i % 2 == 1 then
			local bx = math.cos(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)
			local bz = math.sin(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)
			buildBrazier(parent, i, bx, bz)
		end
	end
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

	-- Main marble plaza floor slab (top sits at Y = 0).
	local floorSize = Vector3.new(ArenaConfig.CourtyardSize, ArenaConfig.FloorThickness, ArenaConfig.CourtyardSize)
	makePart(
		arenaFolder,
		"MarbleCourtyardFloor",
		floorSize,
		CFrame.new(0, -ArenaConfig.FloorThickness / 2, 0),
		IVORY_MARBLE,
		Enum.Material.Marble
	)

	-- Raised perimeter balustrades so players cannot walk off the terrace.
	local halfSpan = ArenaConfig.CourtyardSize / 2
	local borderHeight, borderThick = 3.5, 4.0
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
			WARM_LIMESTONE,
			Enum.Material.Limestone
		)
	end

	-- Non-colliding flush floor inlays for isometric spatial orientation.
	local outerDiam = ArenaConfig.OuterArenaRingRadius * 2
	makePart(
		arenaFolder,
		"OuterBronzeRing",
		Vector3.new(0.04, outerDiam, outerDiam),
		CFrame.new(0, 0.01, 0) * CFrame.Angles(0, 0, math.rad(90)),
		GILDED_BRONZE,
		Enum.Material.Metal,
		Enum.PartType.Cylinder,
		false
	)

	local innerDiam = outerDiam - 2.2
	makePart(
		arenaFolder,
		"InnerMarbleField",
		Vector3.new(0.05, innerDiam, innerDiam),
		CFrame.new(0, 0.015, 0) * CFrame.Angles(0, 0, math.rad(90)),
		IVORY_MARBLE,
		Enum.Material.Marble,
		Enum.PartType.Cylinder,
		false
	)

	local medallionDiam = ArenaConfig.CenterMedallionRadius * 2
	makePart(
		arenaFolder,
		"CenterSunMedallion",
		Vector3.new(0.06, medallionDiam, medallionDiam),
		CFrame.new(0, 0.02, 0) * CFrame.Angles(0, 0, math.rad(90)),
		DARK_SLATE_TRIM,
		Enum.Material.Slate,
		Enum.PartType.Cylinder,
		false
	)

	buildPerimeterRing(arenaFolder)
	return arenaFolder
end

return CourtyardGeometry
