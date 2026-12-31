# Stops the script immediately if any command fails
$ErrorActionPreference = "Stop"

Write-Host "`n[1/5] Formatting Luau files with StyLua..." -ForegroundColor Cyan
stylua src/ tests/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[2/5] Linting pure-Luau Data & Core layers (selene_core.toml)..." -ForegroundColor Cyan
selene src/Shared/Data/ src/Shared/Core/ --config selene_core.toml
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[3/5] Linting full src/ directory (selene.toml)..." -ForegroundColor Cyan
selene src/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[4/5] Running Lune unit test suite..." -ForegroundColor Cyan
lune run tests/run_all.luau
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[5/5] Type checking src/ (luau-lsp)..." -ForegroundColor Cyan
rojo sourcemap default.project.json -o sourcemap.json
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
luau-lsp analyze --platform=roblox --sourcemap=sourcemap.json --definitions=@roblox=types/globalTypes.None.d.luau src/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`nALL OATHSWORN QUALITY CHECKS PASSED!" -ForegroundColor Green
