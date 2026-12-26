--!strict
-- Layer 3 (Server Presentation & World Builder): Builds the sunlit Greek Temple Courtyard,
-- configures Roblox Future lighting + golden-hour Atmosphere, places perimeter Doric columns
-- and fire braziers outside the combat zone, and constructs the glowing cyan Waystone checkpoint.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

-- Require Layer 1 Data via static dot path so luau-lsp resolves types cleanly.
local Shared = ReplicatedStorage.Shared
local ArenaConfig = require(Shared.Data.ArenaConfig)

-- 1. Configure Roblox Future Lighting & Golden-Hour Mediterranean Atmosphere.
local function setupTempleLighting()
	Lighting.ClockTime = ArenaConfig.SunClockTime
	Lighting.GeographicLatitude = ArenaConfig.SunGeographicLatitude
	Lighting.Brightness = ArenaConfig.Brightness
	Lighting.Ambient = Color3.fromRGB(ArenaConfig.AmbientRGB.r, ArenaConfig.AmbientRGB.g, ArenaConfig.AmbientRGB.b)
	Lighting.OutdoorAmbient = Color3.fromRGB(
		ArenaConfig.OutdoorAmbientRGB.r,
		ArenaConfig.OutdoorAmbientRGB.g,
		ArenaConfig.OutdoorAmbientRGB.b
	)
	Lighting.ColorShift_Top =
		Color3.fromRGB(ArenaConfig.SunColorRGB.r, ArenaConfig.SunColorRGB.g, ArenaConfig.SunColorRGB.b)
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.85
	Lighting.EnvironmentSpecularScale = 0.9

	-- Clear existing post-processing effects so studio restarts stay clean.
	for _, child in ipairs(Lighting:GetChildren()) do
		if
			child:IsA("Atmosphere")
			or child:IsA("BloomEffect")
			or child:IsA("ColorCorrectionEffect")
			or child:IsA("SunRaysEffect")
		then
			child:Destroy()
		end
	end

	-- Warm golden atmospheric haze for depth in the 45-degree isometric view.
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = ArenaConfig.AtmosphereDensity
	atmosphere.Offset = 0.2
	atmosphere.Color = Color3.fromRGB(245, 215, 175)
	atmosphere.Decay = Color3.fromRGB(165, 130, 115)
	atmosphere.Glare = 0.35
	atmosphere.Haze = ArenaConfig.AtmosphereHaze
	atmosphere.Parent = Lighting

	-- Subtle bloom so cyan Waystone energy, bronze braziers, and Zeus lightning pop.
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.45
	bloom.Size = 24
	bloom.Threshold = 1.15
	bloom.Parent = Lighting

	-- Painterly contrast and warm highlight grading.
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Brightness = 0.03
	colorCorrection.Contrast = 0.14
	colorCorrection.Saturation = 0.16
	colorCorrection.TintColor = Color3.fromRGB(255, 248, 238)
	colorCorrection.Parent = Lighting
end

-- Helper function: creates an anchored structural Part inside the given parent Instance.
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
-- 2. Build the Snag-Free Greek Temple Courtyard & Perimeter Architecture.
local function buildTempleCourtyard(): Part
	-- Remove the default greybox Baseplate if present so our marble plaza takes over.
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

	-- Palette constants (ready to receive ComfyUI SurfaceAppearance PBR textures later).
	local ivoryMarble = Color3.fromRGB(224, 216, 202)
	local warmLimestone = Color3.fromRGB(192, 180, 162)
	local gildedBronze = Color3.fromRGB(186, 142, 74)
	local darkSlateTrim = Color3.fromRGB(64, 68, 78)
	local waystoneCyan = Color3.fromRGB(70, 225, 255)

	-- Main walkable marble floor slab (top surface sits cleanly at Y = 0).
	local floorSize = Vector3.new(ArenaConfig.CourtyardSize, ArenaConfig.FloorThickness, ArenaConfig.CourtyardSize)
	local floorCFrame = CFrame.new(0, -ArenaConfig.FloorThickness / 2, 0)
	makePart(arenaFolder, "MarbleCourtyardFloor", floorSize, floorCFrame, ivoryMarble, Enum.Material.Marble)

	-- Raised perimeter border wall framing the 160x160 temple terrace so players never walk off into void.
	local halfSpan = ArenaConfig.CourtyardSize / 2
	local borderHeight = 3.5
	local borderThick = 4.0
	local borderPositions = {
		{
			pos = Vector3.new(0, borderHeight / 2, -halfSpan),
			size = Vector3.new(ArenaConfig.CourtyardSize + borderThick, borderHeight, borderThick),
		},
		{
			pos = Vector3.new(0, borderHeight / 2, halfSpan),
			size = Vector3.new(ArenaConfig.CourtyardSize + borderThick, borderHeight, borderThick),
		},
		{
			pos = Vector3.new(-halfSpan, borderHeight / 2, 0),
			size = Vector3.new(borderThick, borderHeight, ArenaConfig.CourtyardSize),
		},
		{
			pos = Vector3.new(halfSpan, borderHeight / 2, 0),
			size = Vector3.new(borderThick, borderHeight, ArenaConfig.CourtyardSize),
		},
	}
	for i, wall in ipairs(borderPositions) do
		makePart(
			arenaFolder,
			"TempleBalustrade_" .. tostring(i),
			wall.size,
			CFrame.new(wall.pos),
			warmLimestone,
			Enum.Material.Limestone
		)
	end

	-- Non-colliding flush inlaid bronze rings on the courtyard floor for spatial orientation & visual polish.
	local outerRingDiam = ArenaConfig.OuterArenaRingRadius * 2
	makePart(
		arenaFolder,
		"OuterBronzeRing",
		Vector3.new(0.04, outerRingDiam, outerRingDiam),
		CFrame.new(0, 0.01, 0) * CFrame.Angles(0, 0, math.rad(90)),
		gildedBronze,
		Enum.Material.Metal,
		Enum.PartType.Cylinder,
		false
	)

	local innerFloorDiam = outerRingDiam - 2.2
	makePart(
		arenaFolder,
		"InnerMarbleField",
		Vector3.new(0.05, innerFloorDiam, innerFloorDiam),
		CFrame.new(0, 0.015, 0) * CFrame.Angles(0, 0, math.rad(90)),
		ivoryMarble,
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
		darkSlateTrim,
		Enum.Material.Slate,
		Enum.PartType.Cylinder,
		false
	)

	-- Ring of Doric Columns & Lit Bronze Braziers placed outside PerimeterColumnRadius (snag-free combat zone).
	for i = 1, ArenaConfig.ColumnCount do
		local angle = ((i - 1) / ArenaConfig.ColumnCount) * math.pi * 2
		local cx = math.cos(angle) * ArenaConfig.PerimeterColumnRadius
		local cz = math.sin(angle) * ArenaConfig.PerimeterColumnRadius

		-- Stepped square plinth base
		makePart(
			arenaFolder,
			"ColumnPlinth_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnDiameter * 1.45, 2.0, ArenaConfig.ColumnDiameter * 1.45),
			CFrame.new(cx, 1.0, cz),
			warmLimestone,
			Enum.Material.Limestone
		)

		-- Tall fluted-look marble shaft
		makePart(
			arenaFolder,
			"DoricColumn_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnHeight, ArenaConfig.ColumnDiameter, ArenaConfig.ColumnDiameter),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight / 2, cz) * CFrame.Angles(0, 0, math.rad(90)),
			ivoryMarble,
			Enum.Material.Marble,
			Enum.PartType.Cylinder
		)

		-- Top capital abacus
		makePart(
			arenaFolder,
			"ColumnCapital_" .. tostring(i),
			Vector3.new(ArenaConfig.ColumnDiameter * 1.5, 1.8, ArenaConfig.ColumnDiameter * 1.5),
			CFrame.new(cx, 2.0 + ArenaConfig.ColumnHeight + 0.9, cz),
			warmLimestone,
			Enum.Material.Limestone
		)

		-- Warm glowing bronze brazier every 2nd column
		if i % 2 == 1 then
			local bx = math.cos(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)
			local bz = math.sin(angle) * (ArenaConfig.PerimeterColumnRadius - 5.5)

			makePart(
				arenaFolder,
				"BronzeBrazier_" .. tostring(i),
				Vector3.new(3.0, 2.6, 3.0),
				CFrame.new(bx, 1.3, bz),
				gildedBronze,
				Enum.Material.Metal
			)

			local ember = makePart(
				arenaFolder,
				"BrazierFlame_" .. tostring(i),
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
	end

	-- 3. Build the Glowing Cyan Waystone Checkpoint at ArenaConfig.WaystonePos.
	local wx = ArenaConfig.WaystonePos.x
	local wz = ArenaConfig.WaystonePos.z

	makePart(
		arenaFolder,
		"WaystonePedestal",
		Vector3.new(7.5, 1.0, 7.5),
		CFrame.new(wx, 0.5, wz),
		darkSlateTrim,
		Enum.Material.Slate
	)

	makePart(
		arenaFolder,
		"WaystonePillar",
		Vector3.new(2.2, 6.2, 2.2),
		CFrame.new(wx, 4.1, wz),
		ivoryMarble,
		Enum.Material.Marble
	)

	-- Floating cyan crystal core at the top of the Waystone (CombatServer handles authoritative healing + HUD sync).
	local waystoneCore = makePart(
		arenaFolder,
		"WaystoneCrystalCore",
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(wx, 8.6, wz) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		waystoneCyan,
		Enum.Material.Neon,
		Enum.PartType.Block,
		false
	)

	local waystoneLight = Instance.new("PointLight")
	waystoneLight.Color = waystoneCyan
	waystoneLight.Brightness = 2.0
	waystoneLight.Range = 22
	waystoneLight.Parent = waystoneCore

	-- Overhead Billboard label identifying the Waystone
	local wsGui = Instance.new("BillboardGui")
	wsGui.Name = "WaystoneLabel"
	wsGui.Size = UDim2.new(0, 180, 0, 36)
	wsGui.StudsOffset = Vector3.new(0, 2.6, 0)
	wsGui.AlwaysOnTop = true
	wsGui.Parent = waystoneCore

	local wsText = Instance.new("TextLabel")
	wsText.Size = UDim2.fromScale(1, 1)
	wsText.BackgroundTransparency = 1
	wsText.TextColor3 = Color3.fromRGB(145, 240, 255)
	wsText.TextStrokeTransparency = 0.2
	wsText.Font = Enum.Font.GothamBold
	wsText.TextSize = 14
	wsText.Text = "✦ Sanctuary Waystone ✦"
	wsText.Parent = wsGui

	return waystoneCore
end

-- Execute world & lighting setup on server startup.
setupTempleLighting()
local waystoneCore = buildTempleCourtyard()

-- Animate the floating Waystone crystal gently.
local elapsed = 0
local waystoneOrigin = Vector3.new(ArenaConfig.WaystonePos.x, 8.6, ArenaConfig.WaystonePos.z)

RunService.Heartbeat:Connect(function(dt: number)
	elapsed += dt
	local bobY = math.sin(elapsed * 2.2) * 0.35
	waystoneCore.CFrame = CFrame.new(waystoneOrigin + Vector3.new(0, bobY, 0))
		* CFrame.Angles(math.rad(45), elapsed * 1.2, 0)
end)
