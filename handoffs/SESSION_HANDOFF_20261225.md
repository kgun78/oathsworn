# Oathsworn — Master Session Handoff & Context Primer

## 1. Project Identity & Vision
* **Title:** **Oathsworn** (Renamed from *Oathforged*; launching with a Greek mythology realm, architected with myth-agnostic systems to expand into Norse, Egyptian, and other pantheons later).
* **Local Repo Path:** `c:\users\kevin\dev\oathsworn`
* **Player Identity:** Players are **Oathsworn**—mortal heroes bound by sacred **Oaths** who channel patron powers (supporting light, neutral, and dark deities alike).
* **Genre:** Cross-platform (PC & Mobile) **Tactical Live-Action Isometric MMO/ARPG** (5–30 minute session loop).
* **Platform & Hardware Stack:**
  * **Engine & Code:** **Roblox Studio** + **Rojo** (`7.4.4`) + **VS Code** (`luau-lsp` synced via `sourcemap.json`, Format-on-Save enabled with StyLua).
  * **Local AI:** **Ollama `qwen2.5-coder:14b`** (chat/edit) + **`qwen2.5-coder:1.5b`** (autocomplete) via **Continue** (`config.yaml` + `.continuerules`).
  * **Art Tools:** **ComfyUI** (SDXL 1.0 / FLUX) + **Blender** on an **RTX 4070 (12 GB VRAM)**.
  * **VRAM Budget Rule:** Keep Ollama (`14b` + `1.5b`) + Roblox Studio open together (~10.5 GB VRAM); keep ComfyUI closed during active coding/Studio sessions.

## 2. Paramount Core Principles & Coding Standards (Non-Negotiable)
1. **Detailed Code Comments Always:** Every code file generated or edited must include thorough, clear comments explaining module responsibilities, exported types, parameters, and non-obvious logic.
2. **Respect Player Time & Effort:** Built for **5–30 minute sessions**. No gear replacement treadmills (**Eternal Armaments**), no harsh XP/item death penalties, and instant out-of-combat **Vitality** and ability resource regeneration.
3. **Freedom Without Alts:** One **Oathsworn** can experience everything via **Swappable Oaths** and **free Trinity/Hybrid respecs**.
4. **Skill & Tactics Over Button-Mashing:** Deliberate ~0.8s attack cadence, **Hold-to-Combo**, **0.25s Input Buffering**, **0.4–0.6s cast commitment windows**, **1.2s–1.8s readable ground telegraphs**, and charge-based dodges (2 charges, 6s recharge). No potion spamming.
5. **Earn It or Accelerate (Zero Pay-to-Win, Zero Pure RNG):** Everything affecting gameplay is deterministically craftable via **Seals** alongside lucky drops. Optional monetization only accelerates drop odds/seal yields (**Charms**, shareable with parties) or offers cosmetics—zero paid loot boxes.
6. **Accessibility & Cross-Platform Parity:** Shape + icon + customizable color telegraphs (never color alone), camera shake (`0–100%`) & screen flash sliders, ally VFX density slider, UI scale (`80%–130%`), soft target lock/cone aim assist, and Diablo-style **Smart Left-Click/Tap** (Move on ground / Chase & Attack on enemy) + **Right-Click / Q** signature skill + **`WASD`/Virtual Thumbstick** override.
7. **Engine-Agnostic, Quality-Gated Code:** Pure `--!strict` Luau simulation in `Layer 2: Core` with zero Roblox API dependencies, enforced by CLI linters and unit tests.

## 3. Art Direction & How to Achieve It in Roblox
* **Visual Target:** Stylized R15 avatar compatibility (players can show their avatar head/hair or wear closed helmets) paired with stylized painterly bronze-and-marble PBR environments (*Hades* / *Darksiders Genesis* vibe) under a locked **45°–50° isometric camera** with subtle movement lead and wide, snag-free arena geometry.
* **Roblox Engine Implementation:**
  * **Baked Painterly PBR (`SurfaceAppearance`):** Generate tileable painterly Albedo (with baked ambient occlusion/edge highlights), Normal, Roughness, and Metalness maps in **ComfyUI** to overcome Roblox's lack of custom HLSL shaders.
  * **Meshes & Outlines:** Model modular low-to-mid poly temple pieces, Armaments, and bosses in **Blender** (using inverted-hull meshes or Roblox `Highlight` instances for crisp silhouettes).
  * **Lighting & Atmosphere:** Use Roblox **`Future` lighting** with warm golden-hour sunlight, `BloomEffect`, `ColorCorrection`, and `Atmosphere` haze.
  * **Telegraphs & VFX:** Layered floor `Decals`, `Beams`, and `ParticleEmitters` with distinct rising audio pitch cues on boss attacks.
* **Minimalist 6-Button Thumb-Arc HUD (PC & Mobile Parity):**
  * **Row 1 (6 Action Buttons):** `[LMB] Move/Atk`, `[Space] Dodge`, `[RMB/Q] Surge (35)`, `[E] Oath II` *(placeholder)*, `[R] Ultimate` *(placeholder)*, `[F] Rally (2/2)`.
  * **Row 2 (Resource Bars):** Red **Vitality** bar (left) and Gold/Amber **Fervor** bar (right).

## 4. Core Gameplay Systems & Glossary Status

### Locked-In Single-Word Vocabulary
* **Title & Hero:** **Oathsworn**
* **Swappable God Kits:** **Oaths** (Launch Pantheon: **Zeus**, **Poseidon**, **Hades**, sworn at Sanctuary Shrines after "The First Oath" onboarding trial).
* **Progression:** **Renown** (deity reputation earned from Mythic Trials & bounties) increases **Attunement** (adaptive power stat scaling Tank, DPS, or Support output based on active Aspect Points).
* **Gear & Sockets:** **Armaments** (permanent weapons/armor upgraded at the Grand Forge to unlock **Crest** sockets and awakened visual skins/Wardrobe transmogs) & **Crests** (forged build modifiers).
* **Combat Bars & Heal:** **Vitality** (life bar) & **Rally** (2–3 charges; restores **Vitality**; refills at **Waystones** or by dealing damage in combat—zero potion spam).
* **World & Group Rules:**
  * **Sanctuary Hub** (20–40 players: Respec Shrines, DPS/HPS/Threat dummies, Grand Forge, Agora trade plaza, Docks) -> **Open Adventure Zones** (6–12 players) & **Mythic Trials** (1–4 player instanced dungeons, 5–30 mins, scalable **Trial Modifiers**).
  * **Party Scaling & Synergy:** Sub-linear enemy HP scaling (`1.0x` solo -> `3.0x` for 4 players) + **Oath Harmony** buffs for mixed-Oath parties + **Zero-Typing Quick Comms** (contextual ground/target pings & Role-Tag Matchmaking Board).
  * **Death Rules:** Mythic Trials grant **3 shared Falls** (party revives; 15s Fallen revive window; each revive applies a temporary **Burden** of `-10% max Vitality`; 4th Fall resets at boss gate). Open zones respawn at **Waystones** and reset a *Heroic Streak* seal bonus.
* **Extensible 3-Part Economy & Retention:**
  * **Coin** (account-bound universal gold; sinks include Forge upgrades, dyes, and 30-min Server-Wide Sanctuary Altar Blessings), **Seals** (account-bound boss pity tokens in Wallet tab), & **Materials** (tradeable crafting ingredients in Satchel tab, traded via 3-second lock-in Trade Table).
  * **Consumables:** **Charms** (shareable luck/seal boosters), persistent 30-min **Sanctuary Feasts** (survive death), and **Weapon Oils**.
  * **Retention:** 3 flexible daily/weekly **Sanctuary Bounties** rewarding Coin, Renown, and free Minor Charms.

### Tabled / Open Naming Decision (Resume Later If Polishing Terms)
* **Trinity Aspect Trees (Tank / DPS / Support) & Ability Resource:** Currently evaluating **Resolve** (Tank) / **Fury** (DPS) / **Zeal** (Support) as abstract forces alongside **Fervor** (ability resource bar built via combos and spent on `Q`/`E`/`R`). Note: **Zeal** and **Fervor** are near-synonyms; options if adjusting later are keeping `Resolve / Fury / Zeal` and renaming **Fervor** -> **Focus** or **Devotion**, OR keeping **Fervor** and swapping **Zeal** -> **Vigor** or **Valor**.

## 5. Technical Architecture, Security & Verified Repo Structure
* **Server Authority:** Client sends **intent strings only** (`"PRIMARY_ATTACK"`, `"CAST_Q"`, `"RALLY"`); Server validates range, Fervor, and cooldowns via `Layer 2: Core` before mutating state or replicating feedback.
* **3-Layer Folder Structure (`c:\users\kevin\dev\oathsworn`):**
  * `src/Shared/Data/` (**Layer 1:** `MovementConfig.luau`, `CombatConfig.luau` — pure primitive tables; zero Roblox types).
  * `src/Shared/Core/` (**Layer 2:** `ZeusStaticSurge.luau`, `MovementController.luau`, `CombatController.luau` — pure `--!strict` Luau 2D `(x, z)` math & `dt` state machines; zero Roblox globals).
  * `src/Server/` (**Layer 3 Server:** `CombatServer.server.luau` — spawns `TrainingDummy`, manages `Remotes.CombatIntent` & `Remotes.CombatFeedback`, runs authoritative `CombatController.step()`).
  * `src/Client/` (**Layer 3 Client:** `IsometricMovement.client.luau` — disables default `PlayerModule`, runs 45° camera + lead, Diablo-style `LMB` ground move / enemy chase & attack, `RMB` Static Surge, `Space` 2-charge dash; `CombatHud.client.luau` — 6-button HUD, `Q`/`F` keys, 3D floating combat text).
  * `tests/` (**Lune CLI Suite:** `run_all.luau` auto-discovers all `*.spec.luau` files via `@lune/fs`; currently running `CombatController.spec.luau`, `MovementController.spec.luau`, and `ZeusStaticSurge.spec.luau`).
* **Static Require Convention for `luau-lsp`:** Always use static dot paths (`ReplicatedStorage.Shared.Data...` and `ReplicatedStorage.Shared.Core...`) for modules mapped in `default.project.json` (with `sourcemap.json` generated via `rojo sourcemap default.project.json -o sourcemap.json`), and only use `:WaitForChild()` for runtime-created instances like `ReplicatedStorage:WaitForChild("Remotes")`.

### Verified Working Toolchain & Scripts
* **Toolchain (`rokit.toml`):** `rojo@7.4.4`, `selene@0.27.1`, `stylua@0.20.0`, `lune@0.8.9`.
* **Linters:** `selene_core.toml` (`std = "lua51"`, bans Roblox globals in `Data/` & `Core/`) and `selene.toml` (`std = "roblox"`).
* **Local Verification Script (`.\check.ps1`):** Runs `stylua src/ tests/`, `selene` (both configs), and `lune run tests/run_all.luau` on demand; `.git/hooks/pre-commit` enforces the same checks on commit.

## 6. Current Progress & Next Concrete Action
* **Completed (Slices 1, 2 & 3):**
  * **Slice 1:** Toolchain, Rojo live-sync, Continue + Ollama, `ZeusStaticSurge.luau` + unit tests.
