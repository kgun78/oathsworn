# Stops the script immediately if any command fails
$ErrorActionPreference = "Stop"

Write-Host "`n[1/4] Formatting Luau files with StyLua..." -ForegroundColor Cyan
stylua src/ tests/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[2/4] Linting pure-Luau Data & Core layers (selene_core.toml)..." -ForegroundColor Cyan
selene src/Shared/Data/ src/Shared/Core/ --config selene_core.toml
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[3/4] Linting full src/ directory (selene.toml)..." -ForegroundColor Cyan
selene src/
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "[4/4] Running Lune unit test suite..." -ForegroundColor Cyan
lune run tests/run_all.luau
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host "`nALL OATHSWORN QUALITY CHECKS PASSED!" -ForegroundColor Green
