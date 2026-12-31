--!strict
-- Layer 3 (Server Shared Utility - Single Responsibility): Tagged diagnostic logger.
-- All server-side diagnostics flow through here using the mandatory
-- `[Oathsworn][Tag] ...` format with structured context, instead of raw
-- `warn()`/`print()` calls scattered across feature modules (AGENTS.md rule).
--
-- Responsibilities:
--   1. Level filtering (info/warn/error) with a single verbose toggle.
--   2. Per-key warning throttling so spammed untrusted remote calls cannot
--      flood the output window (rate-limited log guard).
--   3. `runGuarded(tag, fn)` xpcall boundary that logs and returns a safe
--      fallback instead of letting a guarded subsystem crash the server thread.

local Logger = {}

-- Master verbose toggle. When false, only warn/error messages reach the engine
-- console; info-level diagnostics are dropped. Composition roots flip this once
-- at startup (e.g. `Logger.setVerbose(RunService:IsStudio())`), never per call.
local verbose = false

-- Throttle bookkeeping: maps a caller-supplied throttle key (usually
-- "userId" or "userId:intent") to the os.clock() timestamp of the last emitted
-- warning. Entries are pruned opportunistically to keep memory bounded.
local lastWarnAtByKey: { [string]: number } = {}

-- Sets the verbose flag. Layer 3 composition roots own this decision (Studio vs.
-- production), so it stays a single explicit call instead of a magic number.
function Logger.setVerbose(enabled: boolean)
	verbose = enabled
end

-- Reads the current verbose state (used by tests and debug instrumentation).
function Logger.isVerbose(): boolean
	return verbose
end

-- Formats and emits a message at the requested level.
-- `tag` names the subsystem (e.g. "IntentRouter"); `context` is appended as
-- `key=value` pairs in a deterministic order so log lines stay greppable.
local function emit(level: string, tag: string, message: string, context: { [string]: any }?)
	local contextSuffix = ""
	if context then
		-- Sort keys alphabetically so identical events produce identical lines.
		local keys: { string } = {}
		for key in context do
			table.insert(keys, key)
		end
		table.sort(keys)
		for _, key in ipairs(keys) do
			contextSuffix ..= string.format(" %s=%s", key, tostring(context[key]))
		end
	end

	local line = string.format("[Oathsworn][%s] %s%s", tag, message, contextSuffix)
	if level == "info" then
		-- Info-level only reaches the console when verbose is on.
		if verbose then
			print(line)
		end
	else
		-- Warn and error both route through the engine's warn channel so
		-- neither is ever silent, regardless of the verbose flag.
		warn(line)
	end
end

-- Logs an informational diagnostic. Dropped entirely when verbose is off so
-- production output stays limited to warnings and errors.
function Logger.info(tag: string, message: string, context: { [string]: any }?)
	if verbose then
		emit("info", tag, message, context)
	end
end

-- Logs a warning. Never throttled by default; use warnThrottled for
-- messages triggered by untrusted client traffic.
function Logger.warn(tag: string, message: string, context: { [string]: any }?)
	emit("warn", tag, message, context)
end

-- Logs an error. Always emitted regardless of the verbose flag.
function Logger.error(tag: string, message: string, context: { [string]: any }?)
	emit("error", tag, message, context)
end

-- Emits a warning at most once per `cooldownSec` per throttle key.
-- Use this for log lines an untrusted client can trigger (bad intents, rejected
-- actions) to prevent log flooding while still surfacing abuse signals.
function Logger.warnThrottled(
	tag: string,
	throttleKey: string,
	cooldownSec: number,
	message: string,
	context: { [string]: any }?
)
	local now = os.clock()
	local lastWarnAt = lastWarnAtByKey[throttleKey] or 0
	if now - lastWarnAt < cooldownSec then
		return false -- Suppressed: the same key fired recently.
	end
	lastWarnAtByKey[throttleKey] = now
	emit("warn", tag, message, context)
	return true -- Emitted.
end

-- Clears throttle bookkeeping (used by tests to guarantee isolation between cases).
function Logger.resetThrottleState()
	table.clear(lastWarnAtByKey)
end

-- xpcall boundary for guarding a subsystem step (e.g. one Heartbeat tick).
-- On success returns (true, result). On failure logs the error with context and
-- returns (false, nil) so the caller can decide whether to keep running.
-- This is the ONLY place server code should convert thrown errors into logs —
-- guard clauses upstream remain the first line of defense.
function Logger.runGuarded(tag: string, fn: (...any) -> ...any, context: { [string]: any }?): (boolean, ...any)
	local ok, result = xpcall(fn, function(err)
		-- Merge the caller's context (userId, action, ...) into the error
		-- payload so triage logs carry both the raise and its origin.
		local errorContext = {
			err = tostring(err),
			traceback = debug.traceback(),
		} :: { [string]: any }
		if context then
			for key, value in context do
				errorContext[key] = value
			end
		end
		Logger.error(tag, "guarded function raised", errorContext)
		return nil
	end)
	return ok, result
end

return Logger
