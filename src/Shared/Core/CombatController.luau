--!strict
-- Layer 2 (Core - Single Responsibility): the public face of player combat. Owns setup and
-- timers; attacks live in CombatAttacks, healing in CombatRally and dodging in CombatDodge.
-- Strictly avoids Roblox globals so `selene_core.toml` and Lune unit tests validate cleanly.

-- selene: allow(incorrect_standard_library_use)
local CombatTypes = require("./CombatTypes")
-- selene: allow(incorrect_standard_library_use)
local CombatAttacks = require("./CombatAttacks")
-- selene: allow(incorrect_standard_library_use)
local CombatRally = require("./CombatRally")
-- selene: allow(incorrect_standard_library_use)
local CombatDodge = require("./CombatDodge")
-- selene: allow(incorrect_standard_library_use)
local PlanarMath = require("./PlanarMath")

-- Re-exported so callers only ever need this module for combat types.
export type Vec2 = CombatTypes.Vec2
export type CombatState = CombatTypes.CombatState
export type ActionResult = CombatTypes.ActionResult
export type CombatRules = CombatTypes.CombatRules

local CombatController = {}

-- Public aliases: callers keep one entry point while the logic lives in its own module.
CombatController.distance2D = PlanarMath.distance2D
CombatController.tryPrimaryAttack = CombatAttacks.tryPrimaryAttack
CombatController.tryCastStaticSurge = CombatAttacks.tryCastStaticSurge
CombatController.tryRally = CombatRally.tryRally
CombatController.tryDodge = CombatDodge.tryDodge
CombatController.isDodging = CombatDodge.isProtected

-- Constructor: initializes a fresh CombatState from `rules`.
function CombatController.new(rules: CombatRules, attunementMultiplier: number?): CombatState
	return {
		vitality = rules.startingVitality,
		maxVitality = rules.maxVitality,
		fervor = rules.startingFervor,
		maxFervor = rules.maxFervor,
		attunementMultiplier = attunementMultiplier or 1.0,
		rallyCharges = rules.maxRallyCharges,
		maxRallyCharges = rules.maxRallyCharges,
		rallyCooldownRemaining = 0,
		rallyDamageProgress = 0,
		comboStep = 0,
		comboResetTimer = 0,
		primaryCooldownRemaining = 0,
		qCooldownRemaining = 0,
		-- Rules without dodge values give a hero who cannot dodge.
		dodgeCharges = rules.maxDodgeCharges or 0,
		maxDodgeCharges = rules.maxDodgeCharges or 0,
		dodgeRechargeTimer = 0,
		dodgeRechargeDuration = rules.dodgeRechargeSeconds or 0,
		dodgeProtectionRemaining = 0,
	}
end

-- Advances active combat cooldowns and combo reset timers by `dt` seconds.
function CombatController.step(state: CombatState, dt: number)
	CombatDodge.step(state, dt)
	state.primaryCooldownRemaining = math.max(0, state.primaryCooldownRemaining - dt)
	state.qCooldownRemaining = math.max(0, state.qCooldownRemaining - dt)
	state.rallyCooldownRemaining = math.max(0, state.rallyCooldownRemaining - dt)

	if state.comboStep > 0 then
		state.comboResetTimer -= dt
		if state.comboResetTimer <= 0 then
			state.comboStep = 0
			state.comboResetTimer = 0
		end
	end
end

return CombatController
