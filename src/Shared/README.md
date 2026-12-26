# Shared Layer (ReplicatedStorage.Shared)
**Architecture Role:** Cross-platform, engine-agnostic game rules (`Core/`) and pure primitive configuration (`Data/`).
**Strict Rules:**
- **Zero Roblox Runtime Globals** (`Workspace`, `Vector3`, `CFrame`, `task`, `script`) in `Data/` or `Core/`.
- Must pass `selene --config selene_core.toml` (`std = "lua51"`) and run headlessly in Lune (`lune run tests/run_all.luau`).
- Never require anything from `Server/` or `Client/`.
