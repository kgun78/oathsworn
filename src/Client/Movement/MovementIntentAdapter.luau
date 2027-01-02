--!strict
-- Layer 3 (Client Adapter): routes the player's dodge, Surge and click or tap intents into
-- movement, targeting and the server remote.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local CombatIntents = require(Shared.Core.CombatIntents)
local MovementController = require(Shared.Core.MovementController)
local ClickMoveInput = require(script.Parent.ClickMoveInput)
local HeroMovementAdapter = require(script.Parent.HeroMovementAdapter)
local MovementIndicatorAdapter = require(script.Parent.MovementIndicatorAdapter)
local MovementInput = require(script.Parent.MovementInput)
local MovementRulesMapper = require(script.Parent.MovementRulesMapper)
local TargetingAdapter = require(script.Parent.TargetingAdapter)

local DODGE_DURATION = MovementRulesMapper.getStepConfig().dodgeDuration

local MovementIntentAdapter = {}

local function dodge(hero: HeroMovementAdapter.HeroMovementAdapter, remote: RemoteEvent, axis: any)
	if not MovementController.tryDodge(hero.state, axis, DODGE_DURATION) then
		return
	end
	-- A successful dodge cancels click-to-move/chase targets by design.
	local targeter = hero.targeter :: MovementIndicatorAdapter.MovementIndicatorAdapter
	targeter:hideMoveMarker()
	targeter:hideSelectionRing()
	-- The server keeps its own count and decides whether this protects.
	remote:FireServer(CombatIntents.DODGE)
end

-- Builds the targeting helpers and starts listening. Call once the server's remote exists.
function MovementIntentAdapter.start(hero: HeroMovementAdapter.HeroMovementAdapter, remote: RemoteEvent)
	local targeter = MovementIndicatorAdapter.new()
	targeter:start()
	hero.targeter = targeter
	local resolver = TargetingAdapter.new(hero.state, remote)
	resolver:start()
	hero.resolver = resolver
	local clicks = ClickMoveInput.new()

	local input = MovementInput.new(function(intent: MovementInput.MovementIntent)
		if intent.kind == "DODGE" then
			dodge(hero, remote, intent.axis)
		elseif intent.kind == "CAST_Q" then
			-- Intent string only; the server validates cooldown and cost.
			remote:FireServer(CombatIntents.SURGE)
		else
			-- Click or tap: screen position -> world point -> move or target.
			local hit = clicks:raycastScreenPoint(intent.screenPos)
			if hit then
				targeter:applyResolution(resolver:handleWorldClick(hit))
			end
		end
	end)
	input:start()
end

return MovementIntentAdapter
