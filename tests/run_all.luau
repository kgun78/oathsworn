--!strict
-- Automated test runner executed by Lune (`lune run tests/run_all.luau`).
-- Dynamically scans the `tests/` folder for any file ending in `.spec.luau`, sorts them
-- alphabetically for deterministic runs, and requires each one automatically.

-- Cast `require` to `any` inside this Lune-only CLI runner because `luau-lsp` uses Roblox's
-- static analyzer, which does not natively recognize `@lune/*` aliases or dynamic string paths.
local dynamicRequire: any = require

-- Import Lune's built-in filesystem library (only available in Lune CLI test runners, never in src/).
local fs = dynamicRequire("@lune/fs")

-- Read all filenames inside the `tests` directory relative to the project root.
local entries: { string } = fs.readDir("tests")
table.sort(entries) -- Sort alphabetically so test execution order is always predictable

local testCount = 0

for _, fileName in ipairs(entries) do
	-- Match any file ending in `.spec.luau` (and ignore `run_all.luau` itself).
	if string.match(fileName, "%.spec%.luau$") then
		testCount += 1
		print(string.format("[Runner] Running %s...", fileName))

		-- Require the test file relative to `tests/run_all.luau`.
		local modulePath = "./" .. string.gsub(fileName, "%.luau$", "")
		dynamicRequire(modulePath)
	end
end

-- Guard check: fail loudly if no `.spec.luau` files were found at all.
if testCount == 0 then
	error("[Runner] No *.spec.luau files found in tests/!")
end

print(string.format("\nALL %d OATHSWORN TEST SUITES PASSED!", testCount))
