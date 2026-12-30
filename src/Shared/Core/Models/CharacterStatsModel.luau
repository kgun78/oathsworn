--!strict
-- CharacterStatsModel — typed contract for derived character stat computation.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only stub, no runtime logic.
--
-- Per docs/GAME_OVERVIEW.md: every character's effective stat block is computed by
-- this pure aggregator from three sources, in this order:
--   1. Class base stats (Shared/Data/StatConfig.luau)
--   2. Oath passive nodes (additive/multiplicative deltas keyed by StatConfig.StatKey)
--   3. Achievement permanent micro-bonuses (data-only deltas)
-- Zero Roblox globals/types; fully deterministic (explicit inputs only, no unseeded RNG).
-- Canonical result envelope lives in Models/ResultContract.luau; the alias
-- below mirrors it so this stub stays parseable by all toolchains (Stylua,
-- selene, luau-analyze). If ResultContract changes shape, update both places.

-- Local mirror of ResultContract's ActionResult envelope (single source of truth
-- stays in Models/ResultContract.luau; this stub re-declares it for the
-- contract-only slice). Kept structurally identical so types unify at use sites.
type ActionResult<T> = { ok: boolean, code: string?, data: T? }

-- Inputs to the aggregator. All deltas are keyed by canonical StatConfig.StatKey
-- names so tuning never hardcodes strings in Core (single source of truth).
export type StatComputeInputs = {
	baseStats: { [string]: number },
	passiveBonuses: { [string]: number },
	achievementBonuses: { [string]: number },
}

-- Derived effective stat block. Values are resolved numbers; consumers must never
-- mutate the model output (derive a new table instead).
export type EffectiveStats = { [string]: number }

-- Contract-only namespace for the future aggregator.
local CharacterStatsModel = {}

-- Placeholder compute signature; real aggregation lands with the class/deity slice.
function CharacterStatsModel.compute(_inputs: StatComputeInputs): ActionResult<EffectiveStats>
	return { ok = false, code = "NOT_IMPLEMENTED" }
end

return CharacterStatsModel
