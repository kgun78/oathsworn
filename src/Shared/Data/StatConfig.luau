--!strict
-- Layer 1 (Data): Pure primitive configuration for canonical character stat keys and per-class base stat blocks.
-- Zero Roblox types or globals (enforced by selene_core.toml, std = "lua51").
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only. Tuning numbers land in a future slice.

-- Canonical stat keys (source of truth: docs/GAME_OVERVIEW.md line 31).
-- Every derived stat in the game is computed from these keys by CharacterStatsModel (Layer 2).
export type StatKey =
	"MaxVitality"
	| "MaxFervor"
	| "AttackPower"
	| "AbilityPower"
	| "Armor"
	| "MoveSpeed"
	| "CooldownHaste"
	| "CritChance"

-- A base stat block maps every canonical stat key to a numeric base value.
-- Base values are intentionally left empty (0) in Phase 0.1; the real per-class
-- tuning tables arrive with the class/deity slices per docs/ROADMAP.md.
export type BaseStatBlock = { [StatKey]: number }

local StatConfig = {
	-- Canonical ordered list of stat keys (single source of truth for iteration order).
	Keys = {
		"MaxVitality",
		"MaxFervor",
		"AttackPower",
		"AbilityPower",
		"Armor",
		"MoveSpeed",
		"CooldownHaste",
		"CritChance",
	} :: { StatKey },

	-- Per-class base stat blocks. Empty (zeroed) contract placeholders for Phase 0.1;
	-- populated in the class implementation slices. Fallback-safe: readers must use
	-- `or defaultValue` patterns when merging persisted data.
	ClassBaseStats = {} :: { [string]: BaseStatBlock },
}

return StatConfig
