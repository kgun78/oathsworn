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

-- Canonical machine-readable failure codes shared by ALL Core result envelopes.
-- Layer 3 adapters (IntentRouter, SafeStore, quest services) branch on these
-- constants instead of ad-hoc string literals, so renaming a code happens here
-- only. Every key mirrors the code string exactly (kebab-free UPPER_SNAKE).
export type ErrorCode = string
local ErrorCodes = {
	-- Domain validation rejected the request payload (bad type, missing target, etc.).
	INVALID_INPUT = "INVALID_INPUT",
	-- Action requested before its cooldown elapsed (gated by deterministic dt sim).
	ON_COOLDOWN = "ON_COOLDOWN",
	-- Action blocked because a class resource (e.g. Fervor/Rally charges) is too low.
	INSUFFICIENT_RESOURCE = "INSUFFICIENT_RESOURCE",
	-- Caller is dead / out of the valid combat guard state for this action.
	DEAD = "DEAD",
	-- Remote/DataStore backend failure after all retry attempts were exhausted.
	STORE_FAILURE = "STORE_FAILURE",
	-- Intent stream exceeded the per-user rate limit; diagnostics were throttled.
	RATE_LIMITED = "RATE_LIMITED",
	-- Unrecognized intent string arriving from an untrusted client.
	UNRECOGNIZED_INTENT = "UNRECOGNIZED_INTENT",
	-- Catch-all for unexpected internal errors guarded by Logger.runGuarded.
	INTERNAL_ERROR = "INTERNAL_ERROR",
}

-- Helper constructors keep result payloads consistent across Core modules
-- without any engine dependency (pure Luau, Lune-testable).
local ResultContract = {}

-- Expose the shared failure-code constants so callers never hardcode strings.
ResultContract.ErrorCodes = ErrorCodes

-- Builds a successful envelope with the given payload.
function ResultContract.ok(data: any?): ActionResult<any>
	return { ok = true, data = data }
end

-- Builds a failed envelope with a machine-readable reason code.
function ResultContract.fail(code: string, data: any?): ActionResult<any>
	return { ok = false, code = code, data = data }
end

return ResultContract
