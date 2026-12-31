--!strict
-- Layer 1 (Data): Pure primitive configuration for safe DataStore persistence
-- (ROADMAP Slice 5.6). Zero Roblox types/globals so it stays portable and
-- Lune-testable.
--
-- Single source of truth for retry/backoff tuning consumed by
-- `Server/Persistence/SafeStore.luau`. Changing a value here updates every
-- persistence retry path without touching engine code.

local PersistenceConfig = {
	-- Maximum attempts per DataStore operation (1 initial try + retries).
	-- 3 gives two retry opportunities before the failure is surfaced.
	MaxAttempts = 3,

	-- First retry backoff in seconds. Subsequent attempts wait
	-- BaseDelaySec * 2^(attempt - 1) seconds (exponential backoff).
	BaseDelaySec = 0.5,

	-- Ceiling for any single backoff wait so a long outage cannot stall a
	-- request thread for minutes; keeps tail latency bounded.
	MaxDelaySec = 4.0,

	-- Minimum seconds between throttled warning logs for the same
	-- userId:intent key. Mirrors the prior hand-rolled IntentRouter throttle.
	WarnCooldownSec = 2.0,
}

return PersistenceConfig
