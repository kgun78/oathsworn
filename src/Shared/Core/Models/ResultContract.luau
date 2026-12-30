--!strict
-- ResultContract — canonical envelope returned by ALL Layer 2 Core modules.
-- Phase 0.1 scaffold (ROADMAP Slice 5.5): contract-only.
--
-- AGENTS.md mandates that Core modules never `print`/`warn` and never trigger
-- presentation directly; instead they return structured domain results. Every
-- future Core API (quests, achievements, stats, combat) adopts this envelope so
-- Layer 3 adapters can branch on `ok`/`code` uniformly instead of try/catch.

-- Generic result envelope:
--   ok    — true when the domain operation succeeded (validation, cooldown, guard state).
--   code  — machine-readable reason code when ok = false (e.g. "ON_COOLDOWN", "NOT_ENOUGH_FERVOR").
--   data  — payload on success (never trust untrusted client input into this field).
export type ActionResult<T = any> = {
	ok: boolean,
	code: string?,
	data: T?,
}

-- Helper constructors keep result payloads consistent across Core modules
-- without any engine dependency (pure Luau, Lune-testable).
local ResultContract = {}

-- Builds a successful envelope with the given payload.
function ResultContract.ok(data: any?): ActionResult<any>
	return { ok = true, data = data }
end

-- Builds a failed envelope with a machine-readable reason code.
function ResultContract.fail(code: string, data: any?): ActionResult<any>
	return { ok = false, code = code, data = data }
end

return ResultContract
