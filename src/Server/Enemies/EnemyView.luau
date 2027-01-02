--!strict
-- Layer 3 (Server View): builds and animates any enemy from its definition, plus one
-- telegraph view per telegraph its attacks use.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CombatConfig = require(ReplicatedStorage.Shared.Data.CombatConfig)
local EnemyController = require(ReplicatedStorage.Shared.Core.EnemyController)
local CircleTelegraphView = require(script.Parent.TelegraphViews.CircleTelegraphView)
local LineTelegraphView = require(script.Parent.TelegraphViews.LineTelegraphView)

-- Keys match the shape names in `Core/TelegraphShapes`.
local TELEGRAPH_VIEWS: { [string]: any } = {
	Circle = CircleTelegraphView,
	Line = LineTelegraphView,
}

local EnemyView = {}
EnemyView.__index = EnemyView

export type EnemyView = typeof(setmetatable(
	{} :: {
		model: Model,
		primaryPart: Part,
		crest: Part,
		visual: any,
		attacks: { EnemyController.AttackRules },
		telegraphs: { [string]: any },
	},
	EnemyView
))

local function color(rgb: any): Color3
	return Color3.fromRGB(rgb.r, rgb.g, rgb.b)
end

local function createBody(model: Model, visual: any, spawnPos: EnemyController.Vec2): (Part, Part)
	local size = visual.TorsoSize
	local torso = Instance.new("Part")
	torso.Name = "Torso"
	torso.Size = Vector3.new(size.x, size.y, size.z)
	torso.Position = Vector3.new(spawnPos.x, visual.TorsoHeight, spawnPos.z)
	torso.Anchored = true
	torso.Material = Enum.Material.SmoothPlastic
	torso.Color = color(visual.TorsoRGB)
	torso.Parent = model

	local crest = Instance.new("Part")
	crest.Name = "Crest"
	crest.Shape = Enum.PartType.Ball
	crest.Size = Vector3.new(visual.CrestDiameter, visual.CrestDiameter, visual.CrestDiameter)
	crest.Position = torso.Position + Vector3.new(0, visual.CrestOffset, 0)
	crest.Anchored = true
	crest.CanCollide = false
	crest.Material = Enum.Material.Neon
	crest.Color = color(visual.CrestRGB)
	crest.Parent = model
	return torso, crest
end

local function createTelegraphs(
	attacks: { EnemyController.AttackRules },
	definitions: { [string]: any }
): { [string]: any }
	local views = {}
	for _, attack in ipairs(attacks) do
		local id = attack.telegraph.id
		if not views[id] then
			views[id] = TELEGRAPH_VIEWS[attack.telegraph.shape].new(definitions[id])
		end
	end
	return views
end

function EnemyView.new(
	instanceId: string,
	visual: any,
	rules: EnemyController.EnemyRules,
	telegraphDefinitions: { [string]: any }
): EnemyView
	local model = Instance.new("Model")
	model.Name = instanceId
	model:SetAttribute(CombatConfig.EnemyIdAttribute, instanceId)
	local torso, crest = createBody(model, visual, rules.spawnPos)
	model.PrimaryPart = torso
	model.Parent = Workspace

	return setmetatable({
		model = model,
		primaryPart = torso,
		crest = crest,
		visual = visual,
		attacks = rules.attacks,
		telegraphs = createTelegraphs(rules.attacks, telegraphDefinitions),
	}, EnemyView)
end

local function syncTelegraphs(self: EnemyView, state: EnemyController.EnemyState, progress: number)
	local active = if state.phase == "TELEGRAPH" then self.attacks[state.attackIndex].telegraph.id else nil
	for id, view in pairs(self.telegraphs) do
		if id == active then
			view:show(state.activeAttack.area, progress)
		else
			view:hide()
		end
	end
end

-- Mirrors the simulation state into the model each heartbeat.
function EnemyView.sync(self: EnemyView, state: EnemyController.EnemyState, telegraphProgress: number)
	local visible = state.phase ~= "DEFEATED"
	self.primaryPart.Transparency = if visible then 0 else 1
	self.crest.Transparency = if visible then 0 else 1
	self.primaryPart.CFrame = CFrame.new(state.pos.x, self.visual.TorsoHeight, state.pos.z)
		* CFrame.lookAt(Vector3.zero, Vector3.new(state.facing.x, 0, state.facing.z))
	self.crest.Position = self.primaryPart.Position + Vector3.new(0, self.visual.CrestOffset, 0)
	syncTelegraphs(self, state, telegraphProgress)
end

function EnemyView.flashHit(self: EnemyView)
	self.primaryPart.Color = color(self.visual.HitFlashRGB)
	task.delay(self.visual.HitFlashSeconds, function()
		self.primaryPart.Color = color(self.visual.TorsoRGB)
	end)
end

function EnemyView.destroy(self: EnemyView)
	for _, view in pairs(self.telegraphs) do
		view:destroy()
	end
	self.model:Destroy()
end

return EnemyView
