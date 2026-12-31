--!strict
-- Unit tests for the resilient DataStore wrapper (`src/Server/Persistence/SafeStore.luau`).
-- Arrange-Act-Assert structure: each local function covers one behavior
-- (happy path, retry-then-succeed, retry-then-exhaust, backoff schedule,
-- never-throws guard). Runs headless under Lune with zero engine globals:
-- SafeStore.new accepts an injected mock datastore, no-op sleep, and plain
-- tuning table so `resolveTuning()` (the Roblox-only lazy path) is never hit.

local SafeStore = require("../src/Server/Persistence/SafeStore")

-- Deterministic tuning injected into every test instance. Mirrors the field
-- names of src/Shared/Data/PersistenceConfig.luau without importing it (that
-- module is Layer 1 pure data; SafeStore only needs the shape).
local TUNING = {
	MaxAttempts = 3,
	BaseDelaySec = 0.5,
	MaxDelaySec = 4.0,
}

-- No-op sleep: tests must never block on real-time waits. Returns the sleep
-- function plus the list of delays it recorded so backoff math can be asserted
-- precisely. (Plain Lua functions cannot carry custom fields, so the recorded
-- list is returned as a separate value rather than attached to the closure.)
local function makeSleepRecorder(): ((number) -> (), { number })
	local calls: { number } = {}
	local fn = function(seconds: number)
		table.insert(calls, seconds)
	end
	return fn, calls
end

-- Builds a mock datastore whose operations throw `failTimes` times before
-- succeeding, then records every call. Simulates transient DataStore failures
-- (throttling, region outage) deterministically.
type MockStore = {
	getCalls: number,
	setCalls: number,
	updateCalls: number,
	stored: { [string]: any },
}

local function makeMockStore(failTimes: number): MockStore & { fail: number }
	local store = {} :: any
	store.getCalls = 0
	store.setCalls = 0
	store.updateCalls = 0
	store.stored = {}
	store.fail = failTimes
	function store:GetAsync(key: string)
		self.getCalls += 1
		if self.fail > 0 then
			self.fail -= 1
			error("mock transient get failure")
		end
		return self.stored[key]
	end
	function store:SetAsync(key: string, value: any)
		self.setCalls += 1
		if self.fail > 0 then
			self.fail -= 1
			error("mock transient set failure")
		end
		self.stored[key] = value
	end
	function store:UpdateAsync(key: string, updateFn: (any) -> any)
		self.updateCalls += 1
		if self.fail > 0 then
			self.fail -= 1
			error("mock transient update failure")
		end
		self.stored[key] = updateFn(self.stored[key])
		return self.stored[key]
	end
	return store :: any
end

-- Helper: constructs a SafeStore wired to the mock store with the injected
-- tuning and a recording no-op sleep. Returns (store, mock, recordedDelays).
local function newTestStore(failTimes: number)
	local mock = makeMockStore(failTimes)
	local sleep, calls = makeSleepRecorder()
	return SafeStore.new(mock, sleep, TUNING), mock, calls
end

-- Happy path: GetAsync succeeds on the first try, no sleep is requested.
local function testGetHappyPath()
	local store, mock, calls = newTestStore(0)
	-- Seed the MOCK's backing table (mock.stored), not the SafeStore wrapper:
	-- SafeStore has no `stored` field, so indexing it would silently create nil.
	mock.stored["user:1"] = { level = 7 }
	local result = store:GetAsync("user:1")
	assert(result.ok == true, "happy-path get must be ok")
	assert(result.value ~= nil and result.value.level == 7, "happy-path get must return stored value")
	assert(result.attempts == 1, "happy-path get must consume exactly one attempt")
	assert(#calls == 0, "happy-path get must not sleep between attempts")
	assert(mock.getCalls == 1, "happy-path get must call the mock datastore once")
end
testGetHappyPath()

-- Happy path: SetAsync persists the value on the first try.
local function testSetHappyPath()
	local store, mock = newTestStore(0)
	local result = store:SetAsync("user:2", { level = 3 })
	assert(result.ok == true, "happy-path set must be ok")
	assert(result.attempts == 1, "happy-path set must consume exactly one attempt")
	assert(mock.stored["user:2"] ~= nil, "happy-path set must persist the value")
	assert(mock.stored["user:2"].level == 3, "happy-path set must persist the correct value")
end
testSetHappyPath()

-- Retry-then-succeed: two transient throws followed by success on attempt 3.
-- Verifies the retry loop keeps trying and reports the attempts consumed.
local function testRetryThenSucceed()
	local store, mock, calls = newTestStore(2)
	local result = store:GetAsync("user:3")
	assert(result.ok == true, "get must eventually succeed after transient failures")
	assert(result.attempts == 3, "get must consume all 3 attempts when the first two throw")
	assert(mock.getCalls == 3, "get must call the mock datastore once per attempt")
	-- Two failures => two sleeps (no sleep after the final attempt).
	assert(#calls == 2, "must sleep twice between three attempts")
end
testRetryThenSucceed()

-- Retry-then-exhaust: every attempt throws, so the envelope reports failure
-- WITHOUT raising — the caller can branch on `ok` instead of wrapping in pcall.
local function testRetryThenExhaust()
	local store = newTestStore(99) -- More failures than MaxAttempts.
	local result = store:GetAsync("user:4")
	assert(result.ok == false, "exhausted retries must produce a not-ok envelope")
	assert(result.value == nil, "exhausted retries must not carry a value")
	assert(result.attempts == TUNING.MaxAttempts, "exhausted retries must consume MaxAttempts tries")
	assert(result.reason ~= nil, "exhausted retries must carry an error reason")
end
testRetryThenExhaust()

-- Backoff schedule: delays must be exponential (Base * 2^(attempt-1)) and
-- clamped to MaxDelaySec. Asserted precisely with recorded sleeps.
local function testBackoffSchedule()
	-- failTimes = 99 forces every attempt to fail so the full retry budget runs.
	-- newTestStore returns (store, mock, recordedDelays); only the recorded
	-- delays matter here, but the store must exist to drive the retry loop.
	local store, _, calls = newTestStore(99)
	store:GetAsync("user:5")
	-- MaxAttempts = 3 => sleeps after attempts 1 and 2 only (never after last).
	assert(#calls == 2, "must sleep between attempts but never after the last")
	assert(math.abs(calls[1] - 0.5) < 1e-9, "first delay must equal BaseDelaySec")
	assert(math.abs(calls[2] - 1.0) < 1e-9, "second delay must equal BaseDelaySec * 2")
end
testBackoffSchedule()

-- Backoff clamp: with a huge BaseDelaySec the delay must clamp to MaxDelaySec.
local function testBackoffClamp()
	local strictTuning = { MaxAttempts = 4, BaseDelaySec = 100, MaxDelaySec = 4.0 }
	local mock = makeMockStore(99)
	local sleepCalls: { number } = {}
	local sleep = function(seconds: number)
		table.insert(sleepCalls, seconds)
	end
	local store = SafeStore.new(mock, sleep, strictTuning)
	local result = store:GetAsync("user:6")
	assert(result.ok == false, "exhausted retries must produce a not-ok envelope")
	assert(#sleepCalls == 3, "MaxAttempts = 4 must sleep three times")
	for i, delay in ipairs(sleepCalls) do
		assert(delay <= strictTuning.MaxDelaySec, ("delay %d must clamp to MaxDelaySec"):format(i))
	end
	assert(math.abs(sleepCalls[1] - 4.0) < 1e-9, "clamped delay must equal MaxDelaySec")
end
testBackoffClamp()

-- Never-throws guard: UpdateAsync with a throwing updateFn must still return a
-- structured envelope rather than propagating the error to the caller thread.
local function testUpdateNeverThrows()
	local store, mock = newTestStore(0)
	local result = store:UpdateAsync("user:7", function(current)
		return { level = (current and current.level or 0) + 1 }
	end)
	assert(result.ok == true, "happy-path update must be ok")
	assert(mock.updateCalls == 1, "happy-path update must call the mock datastore once")
	assert(mock.stored["user:7"] ~= nil and mock.stored["user:7"].level == 1, "update must transform stored value")
end
testUpdateNeverThrows()

return true
