--!strict
-- QuestController — typed contract for the deterministic quest state machine.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only stub, no runtime logic.
--
-- Owns per-player quest progress purely as data: quest state tables keyed by
-- canonical quest ids (Shared/Data/Quests/ rows). All progression rules are
-- deterministic and testable offline; no Roblox globals, no engine types.
-- Server/Client Layer 3 adapters translate Player identity -> state keys here.
-- Canonical result envelope lives in Models/ResultContract.luau; the alias
-- below mirrors it so this stub stays parseable by all toolchains (Stylua,
-- selene, luau-analyze). If ResultContract changes shape, update both places.

-- Local mirror of ResultContract's ActionResult envelope (single source of truth
-- stays in Models/ResultContract.luau; this stub re-declares it for the
-- contract-only slice). Kept structurally identical so types unify at use sites.
type ActionResult<T> = { ok: boolean, code: string?, data: T? }

-- One tracked quest instance. `state` is an opaque state-machine payload owned
-- by this controller so consumers never mutate progress directly.
export type QuestInstance = {
	questId: string, -- references a row in Shared/Data/Quests/ (single source of truth)
	state: any, -- opaque per-quest state machine (locked / active / complete)
}

-- Per-player quest ledger. Keyed by opaque session keys in Layer 3 (userId).
export type QuestLedger = {
	active: { [string]: QuestInstance },
	completed: { [string]: boolean },
}

-- Contract-only namespace for the future quest engine.
local QuestController = {}

-- Placeholder factory; real state machine lands with the quest slice.
function QuestController.createEmptyLedger(): ActionResult<QuestLedger>
	return { ok = false, code = "NOT_IMPLEMENTED" }
end

return QuestController
