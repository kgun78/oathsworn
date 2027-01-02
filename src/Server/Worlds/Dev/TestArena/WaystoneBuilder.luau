--!strict
-- Layer 3 (Server Presentation - Reusable Across All Mythos & Zones):
-- Constructs the glowing cyan Sanctuary Waystone checkpoint and cleans up its animation when the zone unloads.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)
local Glossary = require(ReplicatedStorage.Shared.Data.Glossary)
local UiTheme = require(ReplicatedStorage.Shared.Data.Ui.UiTheme)
-- Shared anchored-Part helper keeps smoothing/collision defaults identical across builders.
local PartFactory = require(script.Parent.PartFactory)
local makePart = PartFactory.makePart

local WaystoneBuilder = {}

local WAYSTONE = ArenaConfig.Waystone

local function toVector3(size: { x: number, y: number, z: number }): Vector3
	return Vector3.new(size.x, size.y, size.z)
end

-- World palette is sourced from Layer 1 ArenaConfig so visual tuning remains data-driven.
local IVORY_MARBLE =
	Color3.fromRGB(ArenaConfig.IvoryMarbleRGB.r, ArenaConfig.IvoryMarbleRGB.g, ArenaConfig.IvoryMarbleRGB.b)
local DARK_SLATE_TRIM =
	Color3.fromRGB(ArenaConfig.DarkSlateTrimRGB.r, ArenaConfig.DarkSlateTrimRGB.g, ArenaConfig.DarkSlateTrimRGB.b)
local WAYSTONE_CYAN =
	Color3.fromRGB(ArenaConfig.WaystoneCyanRGB.r, ArenaConfig.WaystoneCyanRGB.g, ArenaConfig.WaystoneCyanRGB.b)
local WAYSTONE_LABEL =
	Color3.fromRGB(ArenaConfig.WaystoneLabelRGB.r, ArenaConfig.WaystoneLabelRGB.g, ArenaConfig.WaystoneLabelRGB.b)

local function buildStones(zoneFolder: Folder, wx: number, wz: number)
	makePart(
		zoneFolder,
		"WaystonePedestal",
		toVector3(WAYSTONE.PedestalSize),
		CFrame.new(wx, WAYSTONE.PedestalSize.y / 2, wz),
		DARK_SLATE_TRIM,
		Enum.Material.Slate,
		nil,
		true
	)
	makePart(
		zoneFolder,
		"WaystonePillar",
		toVector3(WAYSTONE.PillarSize),
		CFrame.new(wx, WAYSTONE.PedestalSize.y + WAYSTONE.PillarSize.y / 2, wz),
		IVORY_MARBLE,
		Enum.Material.Marble,
		nil,
		true
	)
end

local function buildCrystal(zoneFolder: Folder, origin: Vector3): BasePart
	return makePart(
		zoneFolder,
		"WaystoneCrystalCore",
		toVector3(WAYSTONE.CrystalSize),
		CFrame.new(origin)
			* CFrame.Angles(math.rad(WAYSTONE.CrystalTiltDegrees), math.rad(WAYSTONE.CrystalTiltDegrees), 0),
		WAYSTONE_CYAN,
		Enum.Material.Neon,
		nil,
		false
	)
end

local function addGlow(core: BasePart)
	local light = Instance.new("PointLight")
	light.Color = WAYSTONE_CYAN
	light.Brightness = WAYSTONE.LightBrightness
	light.Range = WAYSTONE.LightRange
	light.Parent = core
end

local function addBanner(core: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "WaystoneLabel"
	gui.Size = UDim2.new(0, WAYSTONE.BannerWidth, 0, WAYSTONE.BannerHeight)
	gui.StudsOffset = Vector3.new(0, WAYSTONE.BannerLift, 0)
	gui.AlwaysOnTop = true
	gui.Parent = core

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = WAYSTONE_LABEL
	label.TextStrokeTransparency = WAYSTONE.BannerTextStrokeTransparency
	label.Font = (Enum.Font :: any)[UiTheme.Fonts.Bold]
	label.TextSize = WAYSTONE.BannerTextSize
	-- Banner words come from Glossary (SocialHub + Checkpoint); the decorative stars stay here.
	label.Text = string.format("✦ %s %s ✦", Glossary.SocialHub, Glossary.Checkpoint)
	label.Parent = gui
end

-- Bobs and spins the crystal until the zone is destroyed.
local function animate(zoneFolder: Folder, core: BasePart, origin: Vector3)
	local elapsed = 0
	local heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local bobY = math.sin(elapsed * WAYSTONE.BobSpeed) * WAYSTONE.BobHeight
		core.CFrame = CFrame.new(origin + Vector3.new(0, bobY, 0))
			* CFrame.Angles(math.rad(WAYSTONE.CrystalTiltDegrees), elapsed * WAYSTONE.SpinSpeed, 0)
	end)

	zoneFolder.Destroying:Connect(function()
		heartbeatConn:Disconnect()
	end)
end

-- Builds the Waystone inside `zoneFolder` and automatically disconnects its animation when `zoneFolder` is destroyed.
function WaystoneBuilder.build(zoneFolder: Folder, posOverride: { x: number, z: number }?)
	local pos = posOverride or ArenaConfig.WaystonePos
	buildStones(zoneFolder, pos.x, pos.z)
	local origin = Vector3.new(pos.x, WAYSTONE.CrystalHeight, pos.z)
	local core = buildCrystal(zoneFolder, origin)
	addGlow(core)
	addBanner(core)
	animate(zoneFolder, core, origin)
end

return WaystoneBuilder
