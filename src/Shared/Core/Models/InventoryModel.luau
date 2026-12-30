--!strict
-- InventoryModel — typed contract for inventory & equipment state.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only stub, no runtime logic.
-- Implementation lands in the loot/equipment slices per docs/ROADMAP.md.
--
-- Pure Luau state contract only: zero Roblox globals/types. Item definition rows
-- live in Shared/Data/Items/; this model owns ONLY runtime inventory state so the
-- persisted profile can serialize it as a plain table (DataStore-safe).
-- Canonical result envelope lives in Models/ResultContract.luau; the alias
-- below mirrors it so this stub stays parseable by all toolchains (Stylua,
-- selene, luau-analyze). If ResultContract changes shape, update both places.

-- Local mirror of ResultContract's ActionResult envelope (single source of truth
-- stays in Models/ResultContract.luau; this stub re-declares it for the
-- contract-only slice). Kept structurally identical so types unify at use sites.
type ActionResult<T> = { ok: boolean, code: string?, data: T? }

-- Equipment slot identifiers. Kept as a closed union so typos fail statically
-- rather than silently creating phantom slots at runtime.
export type EquipSlot = "weapon" | "offhand" | "helm" | "chest" | "boots" | "ring" | "amulet"

-- One owned item instance. `defId` references a row in Shared/Data/Items/;
-- stat modifiers are keyed by canonical StatConfig.StatKey names.
export type ItemStack = {
	defId: string,
	count: number,
}

-- Full inventory state: stack storage + equipped slots. Equipment references
-- are defId strings so the model stays serialization-safe with no engine types.
export type InventoryState = {
	stacks: { [string]: ItemStack },
	equipped: { [EquipSlot]: string? },
}

-- Contract-only namespace for the future inventory state machine.
local InventoryModel = {}

-- Placeholder factory; real constructor lands with the equipment slice.
function InventoryModel.createEmpty(): ActionResult<InventoryState>
	return { ok = false, code = "NOT_IMPLEMENTED" }
end

return InventoryModel
