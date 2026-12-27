--!strict
-- Layer 3 (Server Presentation - Single Responsibility):
-- Manages the 3D Temple Minotaur model, hit-flash feedback, and readable circular ground telegraph.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local EnemyConfig = require(ReplicatedStorage.Shared.Data.EnemyConfig)
local Glossary = require(ReplicatedStorage.Shared.Data.Glossary)
local UiConfig = require(ReplicatedStorage.Shared.Data.UiConfig)
local EnemyController = require(ReplicatedStorage.Shared.Core.EnemyController)

local MinotaurRig = {}
MinotaurRig.__index = MinotaurRig

-- Rig palette is sourced from Layer 1 UiConfig so server visuals stay tunable without editing
-- this module; converted once at module load to avoid per-frame Color3 allocations.
local BASE_TORSO_COLOR =
	Color3.fromRGB(UiConfig.MinotaurTorsoRGB.r, UiConfig.MinotaurTorsoRGB.g, UiConfig.MinotaurTorsoRGB.b)
local HIT_FLASH_COLOR = Color3.fromRGB(UiConfig.HitFlashRGB.r, UiConfig.HitFlashRGB.g, UiConfig.HitFlashRGB.b)
-- Telegraph palette entries are config-sourced too; converted once to avoid per-frame allocations.
local CREST_COLOR =
	Color3.fromRGB(UiConfig.MinotaurCrestRGB.r, UiConfig.MinotaurCrestRGB.g, UiConfig.MinotaurCrestRGB.b)
local TELEGRAPH_OUTER_COLOR =
	Color3.fromRGB(UiConfig.TelegraphOuterRingRGB.r, UiConfig.TelegraphOuterRingRGB.g, UiConfig.TelegraphOuterRingRGB.b)
local TELEGRAPH_INNER_COLOR =
	Color3.fromRGB(UiConfig.TelegraphInnerFillRGB.r, UiConfig.TelegraphInnerFillRGB.g, UiConfig.TelegraphInnerFillRGB.b)
local TELEGRAPH_WARN_COLOR =
	Color3.fromRGB(UiConfig.TelegraphWarnRGB.r, UiConfig.TelegraphWarnRGB.g, UiConfig.TelegraphWarnRGB.b)

export type MinotaurRig = typeof(setmetatable(
	{} :: {
		model: Model,
		primaryPart: Part,
		crest: Part,
		telegraphOuter: Part,
		telegraphInner: Part,
		warnLabel: TextLabel,
		telegraphDiameter: number,
	},
	MinotaurRig
))

-- Helper: creates a non-colliding neon cylinder used for ground slam telegraphs.
local function createTelegraphRing(name: string, diameter: number, color: Color3): Part
	local ring = Instance.new("Part")
	ring.Name = name
	ring.Shape = Enum.PartType.Cylinder
	ring.Size = Vector3.new(0.14, diameter, diameter)
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.Material = Enum.Material.Neon
	ring.Color = color
	ring.Transparency = 1
	ring.Parent = Workspace
	return ring
end

-- Constructs the Temple Minotaur 3D rig and its accessible ground telegraph visuals.
function MinotaurRig.new(enemyId: string, spawnPos: EnemyController.Vec2): MinotaurRig
	local model = Instance.new("Model")
	model.Name = enemyId
	model:SetAttribute("EnemyId", enemyId)

	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(4.2, 6.8, 4.2)
	torso.Position = Vector3.new(spawnPos.x, 3.4, spawnPos.z)
	torso.Anchored = true
	torso.Material = Enum.Material.SmoothPlastic
	torso.Color = BASE_TORSO_COLOR
	torso.Parent = model

	local crest = Instance.new("Part")
	crest.Name = "Crest"
	crest.Shape = Enum.PartType.Ball
	crest.Size = Vector3.new(2.5, 2.5, 2.5)
	crest.Position = torso.Position + Vector3.new(0, 4.3, 0)
	crest.Anchored = true
	crest.CanCollide = false
	crest.Material = Enum.Material.Neon
	crest.Color = CREST_COLOR
	crest.Parent = model

	model.PrimaryPart = torso
	model.Parent = Workspace

	local diameter = EnemyConfig.TelegraphRadius * 2
	local outer = createTelegraphRing("TelegraphOuterRing", diameter, TELEGRAPH_OUTER_COLOR)
	local inner = createTelegraphRing("TelegraphInnerFill", 0.5, TELEGRAPH_INNER_COLOR)

	local warnGui = Instance.new("BillboardGui")
	warnGui.Size = UDim2.new(0, 90, 0, 40)
	warnGui.StudsOffset = Vector3.new(0, 2.0, 0)
	warnGui.AlwaysOnTop = true
	warnGui.Parent = outer

	local warnLabel = Instance.new("TextLabel")
	warnLabel.Size = UDim2.fromScale(1, 1)
	warnLabel.BackgroundTransparency = 1
	warnLabel.TextColor3 = TELEGRAPH_WARN_COLOR
	warnLabel.TextStrokeTransparency = 0.1
	warnLabel.Font = Enum.Font.GothamBlack
	warnLabel.TextSize = 22
	-- Warning glyph + Glossary.SlamWarning keeps the telegraph readable by shape/icon and text.
	warnLabel.Text = string.format("⚠ %s", Glossary.SlamWarning)
	warnLabel.Visible = false
	warnLabel.Parent = warnGui

	return setmetatable({
		model = model,
		primaryPart = torso,
		crest = crest,
		telegraphOuter = outer,
		telegraphInner = inner,
		warnLabel = warnLabel,
		telegraphDiameter = diameter,
	}, MinotaurRig)
end

-- Syncs 3D model transform, visibility, and ground telegraph fill progress each heartbeat.
function MinotaurRig.sync(self: MinotaurRig, state: EnemyController.EnemyState, telegraphProgress: number)
	local isVisible = state.phase ~= "DEFEATED"
	self.primaryPart.Transparency = if isVisible then 0 else 1
	self.crest.Transparency = if isVisible then 0 else 1

	self.primaryPart.CFrame = CFrame.new(state.pos.x, 3.4, state.pos.z)
		* CFrame.lookAt(Vector3.zero, Vector3.new(state.facing.x, 0, state.facing.z))
	self.crest.Position = self.primaryPart.Position + Vector3.new(0, 4.3, 0)

	if state.phase == "TELEGRAPH" then
		local center3D = Vector3.new(state.telegraphCenter.x, 0.08, state.telegraphCenter.z)
		local fillDiam = math.max(0.5, self.telegraphDiameter * telegraphProgress)

		self.telegraphOuter.CFrame = CFrame.new(center3D) * CFrame.Angles(0, 0, math.rad(90))
		self.telegraphOuter.Transparency = 0.45

		self.telegraphInner.Size = Vector3.new(0.16, fillDiam, fillDiam)
		self.telegraphInner.CFrame = CFrame.new(center3D + Vector3.new(0, 0.02, 0)) * CFrame.Angles(0, 0, math.rad(90))
		self.telegraphInner.Transparency = 0.35
		self.warnLabel.Visible = true
	else
		self.telegraphOuter.Transparency = 1
		self.telegraphInner.Transparency = 1
		self.warnLabel.Visible = false
	end
end

-- Plays a brief gold hit-flash when struck by a player attack.
function MinotaurRig.flashHit(self: MinotaurRig)
	self.primaryPart.Color = HIT_FLASH_COLOR
	task.delay(0.12, function()
		self.primaryPart.Color = BASE_TORSO_COLOR
	end)
end

return MinotaurRig
