--!strict
-- AchievementController — typed contract for achievement/progress tracking.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only stub, no runtime logic.
--
-- Tracks unlock flags and progress counters for achievements keyed by canonical
-- achievement ids (Shared/Data/Achievements/ rows). Pure data module: zero
-- Roblox globals/types so Lune tests can validate progression offline.
-- Canonical result envelope lives in Models/ResultContract.luau; the alias
-- below mirrors it so this stub stays parseable by all toolchains (Stylua,
-- selene, luau-analyze). If ResultContract changes shape, update both places.

-- Local mirror of ResultContract's ActionResult envelope (single source of truth
-- stays in Models/ResultContract.luau; this stub re-declares it for the
-- contract-only slice). Kept structurally identical so types unify at use sites.
type ActionResult<T> = { ok: boolean, code: string?, data: T? }

-- One achievement row of progress. `unlockedAt` is 0 while locked so the
-- persisted profile stays a plain serialization-safe table.
export type AchievementProgress = {
	achievementId: string, -- references a row in Shared/Data/Achievements/
	unlockedAt: number, -- 0 = locked; timestamp (seconds) once earned
	progress: number, -- normalized 0..1 progress toward unlock
}

-- Per-player achievement ledger keyed by achievement id.
export type AchievementLedger = {
	entries: { [string]: AchievementProgress },
}

-- Contract-only namespace for the future achievement tracker.
local AchievementController = {}

-- Placeholder factory; real tracker lands with the achievement slice.
function AchievementController.createEmptyLedger(): ActionResult<AchievementLedger>
	return { ok = false, code = "NOT_IMPLEMENTED" }
end

return AchievementController
