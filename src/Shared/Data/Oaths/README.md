# Oath Content Packs (`Shared/Data/Oaths/`)

**Intent:** Reserves the namespace for per-deity oath/bond definition rows (future slices).
**Planned Schema:** One definition table per oath/deity with pure primitive fields only (oath id, display name sourced from `Glossary.luau`, passive node stat boosts keyed by `StatConfig.StatKey`, unlock requirements).
**Design Rule:** Like `Eras/`, every deity folder follows the same data schema so shared engines in `Shared/Core/` run any oath without special-case code. No Roblox types ever live here.