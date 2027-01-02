Oathsworn — Session Handoff

Last updated: 2027-01-02

1. Start Here

• Repo: kgun78/oathsworn (public), branch main. Run `git log --oneline -5` and `git status` for the current state.
• Read AGENTS.md (rules), docs/ROADMAP.md (what comes next) and docs/GAME_OVERVIEW.md (vision).
• Root PLAN.md is the earlier refactoring plan. It names files that have since been replaced.

2. Where Things Stand

• Playable combat and movement prototype: isometric PC/mobile movement, click-to-move and chase, 3-hit combo, Surge, Rally, a Dodge with server-decided protection (1 charge), targeting, Waystone, and a Minotaur ground slam.
• Phase 0 (Roadmap slices 5.5–5.7) is complete.
• The roadmap now follows a 4-tier Greek ladder: the Cretan Labyrinth and Hermes first, Zeus last. Surge belongs to no god. Core dungeon mechanics come first (Slices 7–12), a basic saved profile (15) and items (16) come before any rewards (17), and co-op parties are Slice 21.
• Enemies, telegraph indicators and dungeons are now data libraries, so a new one is mostly a new file (see AGENTS.md section 7).
• UI settings live in src/Shared/Data/Ui/, built from reusable HUD components and widgets.
• The camera now lands on the hero on spawn instead of easing in.
• The combat, enemy and movement controllers and the courtyard builder are split into smaller modules.
• A code audit against AGENTS.md was worked through: command names live in Core/CombatIntents, the longest multi-job functions were split, and test arena sizes live in ArenaConfig. A few functions are still slightly over ~30 lines.
• Core modules load siblings with require("./Name"), which Roblox, Lune and RobloxMock all resolve. Selene 0.27.1 rejects it, so each such line needs "-- selene: allow(incorrect_standard_library_use)".
• Keys: WASD moves, Space dodges, F attacks (hold to repeat), R casts Surge, G rallies. The in-game Keys panel rebinds them until the player leaves; saving waits for player profiles. The panel has not been confirmed in a playtest.
• Studio receives changes through Rojo: run "rojo serve default.project.json", then click Connect in the Rojo plugin.
• HUD (Slice 6.1): the thumb arc bubbles fill with Fervor, Rally charges and dodge recharge; the ATK outline turns blue and thicker when a spender is affordable; the hero frame is bottom-center; Roblox's built-in health bar is hidden.
• Touch: tapping ATK attacks and holding it casts Surge. The selected enemy's health bar sits in Roblox's top bar.
• The test arena is Studio-only unless ArenaConfig.LoadForOwnerWhenPublished is on (off by default).
• Playtested in Roblox Studio after the audit fixes: working.

3. Next Task

Follow "Build Order to the First Dungeon" in docs/ROADMAP.md, now at step 3: dungeons can be built and walked in Studio, with mirroring and eight combat rooms per party size. Several players in Studio is untested; new enemies come next. Dungeon rules are in docs/DUNGEON_DESIGN.md. Do not forget the Waystone to RestPoint rename listed under Slice 9. Ask for a plan first and approve it before any files change.

4. Known Issues and Gaps

• The screen flickers once on the first Minotaur slam in Studio. Deferred: https://github.com/kgun78/oathsworn/issues/1
• Touch play is unverified on a real device; setup and checklist: https://github.com/kgun78/oathsworn/issues/2
• The default Roblox thumbstick probably does not move the hero (found by reading the code, not tested; listed in that issue).
• No in-game enemy uses the line telegraph yet.
• Replaying a dungeon seed requires editing the combat server.
• Some modules are over the ~130 line guideline (largest: DungeonLayoutComposer, TargetingResolver, EncounterState, all under 200). The user treats the limit as a guardrail: split for mixed responsibilities, not to hit the number.
• The pre-commit hook does not run the type check; run ./check.ps1 before merging.

5. Checks

• ./check.ps1 runs StyLua (which rewrites formatting), both selene passes, the Lune tests and luau-lsp type checking. It rebuilds sourcemap.json, which Git ignores.
• Versions are pinned in rokit.toml. The Roblox type list is in types/.

6. Keeping This Current

At the end of a working session, ask: "Update docs/handoffs/HANDOFF.md and commit it."
At the start of the next one: "Read docs/handoffs/HANDOFF.md and continue from there."
