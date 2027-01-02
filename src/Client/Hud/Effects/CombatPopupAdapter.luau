--!strict
-- Layer 3 (Client Adapter): turns an authoritative combat snapshot into floating text.
-- Player-facing nouns come from Glossary; colors and offsets from `FloatingTextConfig`.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Glossary = require(Shared.Data.Glossary)
local CombatIntents = require(Shared.Core.CombatIntents)
local FloatingTextConfig = require(Shared.Data.Ui.FloatingTextConfig)
local UiTheme = require(Shared.Data.Ui.UiTheme)
local FloatingTextView = require(script.Parent.FloatingTextView)
local UiStyle = require(script.Parent.Parent.UiStyle)

local COLORS = FloatingTextConfig.Colors

local CombatPopupAdapter = {}

-- Spawns a popup over the local hero, if the character is present.
local function popOverHero(player: Player, text: string, color: any, extraHeight: number?)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then
		return
	end
	local position = root.Position
	if extraHeight then
		position += Vector3.new(0, extraHeight, 0)
	end
	FloatingTextView.spawn(position, text, UiStyle.rgb(color))
end

local function popOverTarget(position: Vector3, result: any)
	local isSurge = result.action == CombatIntents.SURGE
	local text = if isSurge
		then string.format("%s %d!", UiTheme.Icons.SurgeHit, result.damageDealt)
		else string.format("%d (%s %d)", result.damageDealt, Glossary.Hit, result.comboStepExecuted or 1)
	FloatingTextView.spawn(
		position,
		text,
		UiStyle.rgb(if isSurge then COLORS.StaticSurgeRGB else COLORS.PrimaryDamageRGB)
	)
end

-- Popups for a successful action: damage dealt, healing, a dodged hit and a restored
-- Rally charge.
local function popResult(player: Player, result: any, hitPosition: Vector3?)
	-- The server reports a dodge only when it saved the hero from a hit.
	if result.action == CombatIntents.DODGE then
		popOverHero(player, Glossary.Dodged .. "!", COLORS.DodgedRGB)
	elseif result.damageDealt > 0 and hitPosition then
		popOverTarget(hitPosition, result)
	elseif result.healingDone > 0 then
		local text = string.format("+%d %s", result.healingDone, Glossary.Health)
		popOverHero(player, text, COLORS.HealingRGB)
	end
	if result.rallyChargeRestored then
		local text = string.format("+1 %s %s!", Glossary.HealAbility, Glossary.Charge)
		popOverHero(player, text, COLORS.RallyChargeRGB, FloatingTextConfig.StackedHeightOffset)
	end
end

function CombatPopupAdapter.present(player: Player, payload: any)
	if payload.incomingDamage and payload.incomingDamage > 0 then
		local text = string.format("-%d %s!", payload.incomingDamage, Glossary.Health)
		popOverHero(player, text, COLORS.IncomingDamageRGB)
	end
	local result = payload.result
	if not result then
		return
	end
	if result.success then
		popResult(player, result, payload.dummyWorldPos)
	else
		warn(string.format("[Oathsworn][CombatHud] %s blocked: %s", result.action, tostring(result.reason)))
	end
end

return CombatPopupAdapter
