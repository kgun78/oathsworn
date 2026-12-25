# Oathsworn — Master Session Handoff & Context Primer

## 1. Project Identity & Vision
* **Title:** **Oathsworn** (Renamed from *Oathforged*; launching with a Greek mythology realm, architected with myth-agnostic systems to expand into Norse, Egyptian, and other pantheons later).
* **Local Repo Path:** `c:\users\kevin\dev\oathsworn`
* **Player Identity:** Players are **Oathsworn**—mortal heroes bound by sacred **Oaths** who channel patron powers (supporting light, neutral, and dark deities alike).
* **Genre:** Cross-platform (PC & Mobile) **Tactical Live-Action Isometric MMO/ARPG** (5–30 minute session loop).
* **Platform & Hardware Stack:**
  * **Engine & Code:** **Roblox Studio** + **Rojo** + **VS Code** (Local AI: **Ollama `qwen2.5-coder:14b`** for chat/edit + **`qwen2.5-coder:1.5b`** for autocomplete via **Continue**).
  * **Art Tools:** **ComfyUI** (SDXL 1.0 / FLUX) + **Blender** on an **RTX 4070 (12 GB VRAM)**.
  * **VRAM Budget Rule:** Keep Ollama (`14b` + `1.5b`) + Roblox Studio open together (~10.5 GB VRAM); keep ComfyUI closed during active coding/Studio sessions.

## 2. Paramount Core Principles & Coding Standards (Non-Negotiable)
1. **Detailed Code Comments Always:** Every code file generated or edited must include thorough, clear comments explaining module responsibilities, exported types, parameters, and non-obvious logic.
2. **Respect Player Time & Effort:** Built for **5–30 minute sessions**. No gear replacement treadmills (**Eternal Armaments**), no harsh XP/item death penalties, and instant out-of-combat **Vitality** and ability resource regeneration.
3. **Freedom Without Alts:** One **Oathsworn** can experience everything via **Swappable Oaths** and **free Trinity/Hybrid respecs**.
4. **Skill & Tactics Over Button-Mashing:** Deliberate ~0.8s attack cadence, **Hold-to-Combo**, **0.25s Input Buffering**, **0.4–0.6s cast commitment windows**, **1.2s–1.8s readable ground telegraphs**, and charge-based dodges (2 charges, 6s recharge). No potion spamming.
5. **Earn It or Accelerate (Zero Pay-to-Win, Zero Pure RNG):** Everything affecting gameplay is deterministically craftable via **Seals** alongside lucky drops. Optional monetization only accelerates drop odds/seal yields (**Charms**, shareable with parties) or offers cosmetics—zero paid loot boxes.
6. **Accessibility & Cross-Platform Parity:** Shape + icon + customizable color telegraphs (never color alone), camera shake (`0–100%`) & screen flash sliders, ally VFX density slider, UI scale (`80%–130%`), soft target lock/cone aim assist, and dual controls (`WASD`/Virtual Thumbstick + `Click`/Tap-to-Move).
7. **Engine-Agnostic, Quality-Gated Code:** Pure `--!strict` Luau simulation in `Layer 2: Core` with zero Roblox API dependencies, enforced by CLI linters and unit tests.

## 3. Art Direction & How to Achieve It in Roblox
* **Visual Target:** Stylized R15 avatar compatibility (players can show their avatar head/hair or wear closed helmets) paired with stylized painterly bronze-and-marble PBR environments (*Hades* / *Darksiders Genesis* vibe) under a locked **45°–50° isometric camera** with subtle movement lead and wide, snag-free arena geometry.
* **Roblox Engine Implementation:**
  * **Baked Painterly PBR (`SurfaceAppearance`):** Generate tileable painterly Albedo (with baked ambient occlusion/edge highlights), Normal, Roughness, and Metalness maps in **ComfyUI** to overcome Roblox's lack of custom HLSL shaders.
  * **Meshes & Outlines:** Model modular low-to-mid poly temple pieces, Armaments, and bosses in **Blender** (using inverted-hull meshes or Roblox `Highlight` instances for crisp silhouettes).
  * **Lighting & Atmosphere:** Use Roblox **`Future` lighting** with warm golden-hour sunlight, `BloomEffect`, `ColorCorrection`, and `Atmosphere` haze.
  * **Telegraphs & VFX:** Layered floor `Decals`, `Beams`, and `ParticleEmitters` with distinct rising audio pitch cues on boss attacks.
* **Minimalist 6-Button Thumb-Arc HUD (PC & Mobile Parity):** Primary Combo (`LMB`), Charge Dodge (`Space`), 3 Oath Abilities (`Q`/`E`/`R`), and **Rally** (`F`), plus compact top-left party bars and top-right contextual ping wheel.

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

## 5. Technical Architecture, Security & Verified Configs
* **Server Authority:** Client sends **intent only** (never damage or loot results); Server validates actions via `Layer 2: Core` and persists state via session-locked `DataStores` (`ProfileStore`).
* **3-Layer Folder Structure (`c:\users\kevin\dev\oathsworn`):**
  * `src/Shared/Data/` (**Layer 1:** Pure primitive tables mirroring JSON; zero Roblox types).
  * `src/Shared/Core/` (**Layer 2:** Pure `--!strict` Luau 2D `(x, z)` math & `dt` state machines; zero Roblox globals).
  * `src/Server/` & `src/Client/` (**Layer 3:** Thin Roblox adapters; Client disables default `PlayerModule` controls, uses `ScreenPointToRay` + `Humanoid:MoveTo` for Click/Tap-to-Move, and reads accessibility settings).
  * `tests/` (Executed via `lune` CLI outside Studio; every `.spec.luau` module must end with `return true` and be registered in `tests/run_all.luau`).

### Verified Working Files & Scripts
* **Toolchain (`rokit.toml`):** `rojo@7.4.4`, `selene@0.27.1`, `stylua@0.20.0`, `lune@0.8.9`.
* **Linters:** `selene_core.toml` (`std = "lua51"`, bans Roblox globals in `Data/` & `Core/`) and `selene.toml` (`std = "roblox"`).
* **Local Verification Script (`.\check.ps1`):** Runs `stylua src/ tests/`, `selene` (both configs), and `lune run tests/run_all.luau` on demand (`RemoteSigned` ExecutionPolicy enabled); `.git/hooks/pre-commit` enforces the same checks on commit.
* **Local AI (`.continuerules`):** Wired to Ollama (`qwen2.5-coder:14b` + `qwen2.5-coder:1.5b`) with mandatory code comments and 3-layer rules.

## 6. Current Progress & Next Concrete Action
* **Completed (Slice 1 — Foundation & Combat Unit Test):**
  * Toolchain initialized, Rojo live-sync verified, Continue + Ollama configured, `.\check.ps1` & Git `pre-commit` active.
  * `src/Shared/Core/ZeusStaticSurge.luau` + `tests/ZeusStaticSurge.spec.luau` verified.
* **Completed (Slice 2 — Isometric Camera & Dual Movement):**
  * `src/Shared/Data/MovementConfig.luau`, `src/Shared/Core/MovementController.luau`, `tests/MovementController.spec.luau`, and `src/Client/IsometricMovement.client.luau` built, commented, unit-tested, and verified in Roblox Studio (45° camera + lead, WASD, accurate `ScreenPointToRay` Right-Click/Tap-to-Move with glowing cyan ground disc, and 2-charge Spacebar horizontal dash).
* **Next Concrete Action (Slice 3 — First Playable Combat Loop & Minimalist HUD):**
  1. Commit Slice 2 to Git (`git add .` && `git commit -m "Slice 2: Isometric camera, dual movement, and 2-charge dodge"`).
  2. Build **Slice 3**: Wire `ZeusStaticSurge`, a 3-hit primary weapon combo (generating **Fervor**), and **Rally** (2–3 charge heal) across `Data` -> `Core` -> `Server` (authoritative validation) -> `Client` (minimalist 6-button thumb-arc HUD + floating damage numbers + training dummy in Studio).
