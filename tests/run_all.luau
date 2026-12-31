--!strict
-- Test runner for Lune (`lune run tests/run_all.luau`). Runs every `*.spec.luau` in `tests/`
-- and `tests/integration/`, in alphabetical order.

-- Cast `require` to `any` because luau-lsp does not know `@lune/*` or dynamic paths.
local dynamicRequire: any = require
local fs = dynamicRequire("@lune/fs")

local SPEC_FOLDERS = { "", "integration/" }

local testCount = 0

for _, folder in ipairs(SPEC_FOLDERS) do
	local entries: { string } = fs.readDir("tests/" .. folder)
	table.sort(entries)
	for _, fileName in ipairs(entries) do
		if string.match(fileName, "%.spec%.luau$") then
			testCount += 1
			print(string.format("[Runner] Running %s%s...", folder, fileName))
			dynamicRequire("./" .. folder .. string.gsub(fileName, "%.luau$", ""))
		end
	end
end

if testCount == 0 then
	error("[Runner] No *.spec.luau files found in tests/!")
end

print(string.format("\nALL %d OATHSWORN TEST SUITES PASSED!", testCount))
