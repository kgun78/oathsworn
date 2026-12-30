--!strict
-- PlayerProfileModel — typed contract for the persisted player profile shape.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only stub, no runtime logic.
-- Implementation lands in Slice 5.6 (Safe persistence: DataStore wrapper with pcall + retry/backoff).
--
-- This module defines ONLY the shape of a persisted profile so every future model
-- (Inventory, Quest, Achievement) agrees on the same schema contract. Zero Roblox
-- globals/types; readable by selene_core.toml (std = "lua51") and Lune tests.
-- Canonical result envelope lives in Models/ResultContract.luau; the alias
-- below mirrors it so this stub stays parseable by all toolchains (Stylua,
-- selene, luau-analyze). If ResultContract changes shape, update both places.

-- Local mirror of ResultContract's ActionResult envelope (single source of truth
-- stays in Models/ResultContract.luau; this stub re-declares it for the
-- contract-only slice). Kept structurally identical so types unify at use sites.
type ActionResult<T> = { ok: boolean, code: string?, data: T? }

-- Canonical persisted profile. `schemaVersion` gates forward-compatible migrations:
-- readers must apply `or defaultValue` fallbacks so older saves load without errors
-- and newer saves degrade gracefully on older builds.
export type PlayerProfile = {
	schemaVersion: number,
	userId: number,
	deityId: string, -- selected oath/deity (content rows live in Shared/Data/Oaths/)
	stats: { [string]: number }, -- base stat block keyed by StatConfig.StatKey (string for Core purity)
	inventory: any, -- opaque InventoryModel state (avoids circular import)
	quests: any, -- opaque QuestController state
	achievements: any, -- opaque AchievementController state
}

-- Contract-only namespace. The model itself is a pure state factory in later slices.
local PlayerProfileModel = {}

-- Type-level placeholder: default profile factory returns an empty envelope today.
-- Slice 5.6 replaces the `any` payload with the fully defaulted PlayerProfile.
-- The parameter is underscore-prefixed because the contract-only stub never
-- consumes it; Slice 5.6 renames it back to `userId` and seeds the profile with it.
function PlayerProfileModel.createEmpty(_userId: number): ActionResult<PlayerProfile>
	return { ok = false, code = "NOT_IMPLEMENTED" }
end

return PlayerProfileModel
