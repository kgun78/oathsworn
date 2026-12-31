--!strict
-- Layer 3 (Server Presentation - Reusable Across All Mythos & Zones):
-- Constructs the glowing cyan Sanctuary Waystone checkpoint and cleans up its animation when the zone unloads.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)
local Glossary = require(ReplicatedStorage.Shared.Data.Glossary)
-- Shared anchored-Part helper keeps smoothing/collision defaults identical across builders.
local PartFactory = require(script.Parent.PartFactory)
local makePart = PartFactory.makePart

local WaystoneBuilder = {}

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
		Vector3.new(7.5, 1.0, 7.5),
		CFrame.new(wx, 0.5, wz),
		DARK_SLATE_TRIM,
		Enum.Material.Slate,
		nil,
		true
	)
	makePart(
		zoneFolder,
		"WaystonePillar",
		Vector3.new(2.2, 6.2, 2.2),
		CFrame.new(wx, 4.1, wz),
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
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(origin) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		WAYSTONE_CYAN,
		Enum.Material.Neon,
		nil,
		false
	)
end

local function addGlow(core: BasePart)
	local light = Instance.new("PointLight")
	light.Color = WAYSTONE_CYAN
	light.Brightness = 2.0
	light.Range = 22
	light.Parent = core
end

local function addBanner(core: BasePart)
	local gui = Instance.new("BillboardGui")
	gui.Name = "WaystoneLabel"
	gui.Size = UDim2.new(0, 180, 0, 36)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = core

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = WAYSTONE_LABEL
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	-- Banner words come from Glossary (SocialHub + Checkpoint); the decorative stars stay here.
	label.Text = string.format("✦ %s %s ✦", Glossary.SocialHub, Glossary.Checkpoint)
	label.Parent = gui
end

-- Bobs and spins the crystal until the zone is destroyed.
local function animate(zoneFolder: Folder, core: BasePart, origin: Vector3)
	local elapsed = 0
	local heartbeatConn = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local bobY = math.sin(elapsed * 2.2) * 0.35
		core.CFrame = CFrame.new(origin + Vector3.new(0, bobY, 0)) * CFrame.Angles(math.rad(45), elapsed * 1.2, 0)
	end)

	zoneFolder.Destroying:Connect(function()
		heartbeatConn:Disconnect()
	end)
end

-- Builds the Waystone inside `zoneFolder` and automatically disconnects its animation when `zoneFolder` is destroyed.
function WaystoneBuilder.build(zoneFolder: Folder, posOverride: { x: number, z: number }?)
	local pos = posOverride or ArenaConfig.WaystonePos
	buildStones(zoneFolder, pos.x, pos.z)
	local origin = Vector3.new(pos.x, 8.6, pos.z)
	local core = buildCrystal(zoneFolder, origin)
	addGlow(core)
	addBanner(core)
	animate(zoneFolder, core, origin)
end

return WaystoneBuilder
