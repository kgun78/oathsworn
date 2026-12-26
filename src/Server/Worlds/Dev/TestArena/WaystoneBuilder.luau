--!strict
-- Layer 3 (Server Presentation - Reusable Across All Mythos & Zones):
-- Constructs the glowing cyan Sanctuary Waystone checkpoint and cleans up its animation when the zone unloads.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ArenaConfig = require(ReplicatedStorage.Shared.Data.ArenaConfig)

local WaystoneBuilder = {}

local IVORY_MARBLE = Color3.fromRGB(224, 216, 202)
local DARK_SLATE_TRIM = Color3.fromRGB(64, 68, 78)
local WAYSTONE_CYAN = Color3.fromRGB(70, 225, 255)

-- Helper: creates an anchored Part inside `parent`.
local function makePart(
	parent: Instance,
	name: string,
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	canCollide: boolean
): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide = canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

-- Builds the Waystone inside `zoneFolder` and automatically disconnects its animation when `zoneFolder` is destroyed.
function WaystoneBuilder.build(zoneFolder: Folder, posOverride: { x: number, z: number }?)
	local pos = posOverride or ArenaConfig.WaystonePos
	local wx, wz = pos.x, pos.z

	makePart(
		zoneFolder,
		"WaystonePedestal",
		Vector3.new(7.5, 1.0, 7.5),
		CFrame.new(wx, 0.5, wz),
		DARK_SLATE_TRIM,
		Enum.Material.Slate,
		true
	)
	makePart(
		zoneFolder,
		"WaystonePillar",
		Vector3.new(2.2, 6.2, 2.2),
		CFrame.new(wx, 4.1, wz),
		IVORY_MARBLE,
		Enum.Material.Marble,
		true
	)

	local origin = Vector3.new(wx, 8.6, wz)
	local core = makePart(
		zoneFolder,
		"WaystoneCrystalCore",
		Vector3.new(1.8, 1.8, 1.8),
		CFrame.new(origin) * CFrame.Angles(math.rad(45), math.rad(45), 0),
		WAYSTONE_CYAN,
		Enum.Material.Neon,
		false
	)

	local light = Instance.new("PointLight")
	light.Color = WAYSTONE_CYAN
	light.Brightness = 2.0
	light.Range = 22
	light.Parent = core

	local gui = Instance.new("BillboardGui")
	gui.Name = "WaystoneLabel"
	gui.Size = UDim2.new(0, 180, 0, 36)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.AlwaysOnTop = true
	gui.Parent = core

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(145, 240, 255)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBold
	label.TextSize = 14
	label.Text = "✦ Sanctuary Waystone ✦"
	label.Parent = gui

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

return WaystoneBuilder
