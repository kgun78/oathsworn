--!strict
-- Layer 3 (Server Persistence Adapter - Single Responsibility):
-- Resilient wrapper around Roblox DataStoreService operations (ROADMAP Slice 5.6).
--
-- WHY THIS EXISTS:
--   Raw DataStoreService calls throw on transient failures (throttling, region
--   outages, HTTP blips). Every read/write in the game must be wrapped so a
--   single failure never crashes a player's session and never writes on every
--   combat hit. SafeStore centralizes that policy in ONE module instead of
--   scattering pcall blocks across feature code.
--
-- POLICY (all tuning lives in Shared/Data/PersistenceConfig.luau):
--   * Up to `MaxAttempts` tries per operation (initial try + retries).
--   * Exponential backoff between attempts: BaseDelaySec * 2^(attempt-1),
--     clamped to MaxDelaySec so a long outage cannot stall a thread for minutes.
--   * Never throws to the caller: every method returns a structured
--     `OperationResult` envelope so callers can branch on `ok` without pcall.
--
-- DEPENDENCY INJECTION (testability):
--   * `.new(dataStore, sleepFn)` accepts any object exposing
--     GetAsync/SetAsync/UpdateAsync so headless Lune tests can inject a mock
--     datastore and a no-op sleep (real-time waits must never run in tests).
--   * `.fromName(storeName)` is the production factory: it resolves the real
--     DataStore via Game's DataStoreService.

-- Retry/backoff tuning shape consumed by the retry loop. Mirrors the fields of
-- Shared/Data/PersistenceConfig.luau; declared here so tests can inject a plain
-- table without touching engine globals.
type PersistenceTuning = {
	MaxAttempts: number,
	BaseDelaySec: number,
	MaxDelaySec: number,
}

-- Resolves the canonical tuning table ONLY when a SafeStore instance is built
-- inside Roblox. Never called at load time, so requiring this module under Lune
-- (which has no `game` global) never errors.
local function resolveTuning(): PersistenceTuning
	return require(game:GetService("ReplicatedStorage").Shared.Data.PersistenceConfig)
end

local SafeStore = {}
SafeStore.__index = SafeStore

export type OperationResult = {
	ok: boolean, -- True when the operation eventually succeeded.
	value: any, -- Decoded stored value on success (nil for set/update failures).
	attempts: number, -- How many tries were consumed (1 = succeeded first try).
	reason: string?, -- Error code describing the final failure (nil on success).
}

-- Sleeps between retry attempts. Injected at construction so tests can pass a
-- no-op and production passes task.wait. Kept as a field (not a local) so a
-- future migration to a scheduler-backed sleep is a one-line change.
type SleepFn = (number) -> ()

-- Constructs a SafeStore around an already-resolved datastore-like object.
-- `dataStore` must expose GetAsync/SetAsync/UpdateAsync (the Roblox DataStore
-- surface, or a compatible mock). `sleepFn` defaults to task.wait. `tuning`
-- defaults to the canonical PersistenceConfig (resolved lazily via Roblox);
-- tests may inject a plain table so the module stays Lune-loadable with zero
-- engine globals.
function SafeStore.new(dataStore: any, sleepFn: SleepFn?, tuning: PersistenceTuning?)
	return setmetatable({
		_dataStore = dataStore,
		_sleep = sleepFn or function(seconds: number)
			task.wait(seconds)
		end,
		_tuning = tuning or resolveTuning(),
	}, SafeStore)
end

-- Production factory: resolves the real DataStore by name via DataStoreService.
-- Only called from composition roots (Server scripts), never from tests.
function SafeStore.fromName(storeName: string)
	local DataStoreService = game:GetService("DataStoreService")
	return SafeStore.new(DataStoreService:GetDataStore(storeName))
end

-- Computes the backoff delay BEFORE the given attempt number (1-based).
-- Exponential: BaseDelaySec * 2^(attempt-1), clamped to MaxDelaySec so tail
-- latency stays bounded during long outages.
function SafeStore:_delayForAttempt(attempt: number): number
	local tuning = self._tuning :: PersistenceTuning
	local delay = tuning.BaseDelaySec * (2 ^ (attempt - 1))
	return math.min(delay, tuning.MaxDelaySec)
end

-- Shared retry loop: runs `op` up to `MaxAttempts` times, sleeping with
-- exponential backoff between tries. Never raises — every failure mode is
-- converted into a structured result envelope. Tuning comes from the injected
-- `self._tuning` so tests control retry behavior without engine globals.
function SafeStore:_run(op: () -> any): OperationResult
	local tuning = self._tuning
	local lastErr: string? = nil
	for attempt = 1, tuning.MaxAttempts do
		-- Guard the engine call so throws (throttling, region outage) become
		-- values instead of crashing the calling thread.
		local ok, value = pcall(op)
		if ok then
			return { ok = true, value = value, attempts = attempt, reason = nil }
		end
		lastErr = tostring(value)
		-- Sleep before retrying unless this was the final attempt.
		-- NOTE: call `_sleep` with DOT syntax, not colon — `self:_sleep(x)`
		-- would expand to `_sleep(self, x)`, leaking the SafeStore instance
		-- into the sleep function's first argument instead of the delay.
		if attempt < tuning.MaxAttempts then
			self._sleep(self:_delayForAttempt(attempt))
		end
	end
	-- All attempts exhausted: surface the failure WITHOUT throwing so callers
	-- can fall back (e.g. session-only progress) instead of crashing.
	return { ok = false, value = nil, attempts = tuning.MaxAttempts, reason = lastErr }
end

-- Reads a value from the datastore with retry/backoff.
-- Returns `{ ok = false, ... }` on total failure; callers MUST branch on `ok`.
function SafeStore.GetAsync(self, key: string): OperationResult
	return self:_run(function()
		return self._dataStore:GetAsync(key)
	end)
end

-- Writes a value to the datastore with retry/backoff.
-- NOTE: per AGENTS.md persistence policy, do NOT call this on every combat hit;
-- batch saves on milestone/leave boundaries instead.
function SafeStore.SetAsync(self, key: string, value: any): OperationResult
	return self:_run(function()
		self._dataStore:SetAsync(key, value)
		return true
	end)
end

-- Atomically updates a value with retry/backoff. `updateFn` receives the
-- current stored value and returns the new value (Roblox UpdateAsync semantics:
-- return nil to delete the key).
function SafeStore.UpdateAsync(self, key: string, updateFn: (any) -> any): OperationResult
	return self:_run(function()
		return self._dataStore:UpdateAsync(key, updateFn)
	end)
end

return SafeStore
