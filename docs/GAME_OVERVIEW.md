Oathsworn — Game Overview & Design Pillars


1. High-Concept Pitch

• Title: Oathsworn
• Genre: Cross-platform (PC & Mobile) online multiplayer isometric live-action ARPG / Soulslike-lite on Roblox.
• Core Fantasy: Prove yourself in an ancient arena, swear sacred Oaths to mighty deities in their central hub, build custom Diablo 2-style skill trees across multiple gods, conquer escalating Trials, reforge Armaments & Crests, and expand across multiple mythological Eras.

2. Core Gameplay Loop

1. Title & Synopsis Entry: Launch into an overview/title screen presenting the world synopsis and enter with your avatar (with optional avatar customization/loadout selection).
2. Proving Grounds (Starting Arena): Begin in an introductory combat arena, master core isometric movement and combat mechanics, and defeat the arena guardian to unlock travel to the hub.
3. The Era Hub (Greek Era — Olympus / Greek Forum): Travel to the central social hub where players gather, reforge gear, and interact with deity avatars and shrines.
4. Swearing an Oath: Speak with a patron deity—starting with the Greek pantheon (Zeus, Triton, Hades)—and swear an Oath, unlocking that deity's skill tree and active/passive powers.
5. Conquering Trials: Solo or in multiplayer parties, enter instanced or arena Trials tied to your deity to overcome telegraphed enemies and bosses, earning Renown, Coin, Materials, Seals (boss pity tokens), and Charms.
6. Progression, Reforging & Multi-Oath Mastery: Return to the hub to invest skill points, convert Renown into Attunement (adaptive stats across Tank, DPS, and Support roles), reforge Armaments and socket Crests, swear additional Oaths to mix and match abilities across deities, and repeat the loop into harder Mythic Tiers and future Mythos Eras.

3. Oath Ability System (Diablo 2-Style Trees, Respecs & Multi-Deity Mixing)

• Diablo 2-Inspired Skill Trees: Each Deity Oath features a multi-tier branching skill tree with Active Abilities (slotted onto Q, E, R, and Surge), Passive Nodes, and Cross-Skill Synergies (investing points in early skills empowers higher-tier skills in the tree).
• Starter Greek Roster:
	• Zeus (Sky & Storm): High-burst lightning strikes, chain-arc crowd control, and Fervor-overcharge passives.
	• Triton (Tide & Current): Tidal wave knockbacks, water-dash mobility, and defensive barrier/tempo control.
	• Hades (Underworld & Shadow): Soul-drain sustain, necrotic DoTs, and summon/life-leech durability.
• Frictionless Respecs: Players can freely reset and reallocate their skill points at hub shrines (or via a nominal Coin/item cost) so build experimentation is always encouraged rather than punished.
• Cross-Deity Mix & Match: Once a player swears Oaths to multiple deities, they are not locked into a single god's kit—they can mix and match unlocked active abilities and passive nodes across sworn Oaths (e.g., pairing Triton's mobility with Zeus's lightning burst and Hades's sustain) to build true hybrid classes.

4. Character Power & Unified Stat System

• Core Character Stats: Every character has a deterministic base stat block (MaxVitality, MaxFervor, AttackPower, AbilityPower, Armor, MoveSpeed, CooldownHaste, CritChance) computed by a pure Layer 2 stat aggregator (CharacterStatsModel).
• Additive & Multiplicative Power Sources:
	• Oath Passive Nodes: Passive nodes inside each Deity skill tree directly boost core character stats (e.g., Zeus passives adding AbilityPower and CritChance, Hades passives adding MaxVitality and life-leech, Triton passives adding MoveSpeed and CooldownHaste).
	• Attunement Ranks: Converting Renown into Attunement scales role-aligned base stats (Tank, DPS, Support).
	• Armaments & Crests: Equipped and reforged gear adds flat and percentage stat modifiers.
	• Achievement Milestones: Completed long-term achievements grant permanent account/character passive stat bonuses.

5. Quests, Bounties & Long-Term Achievements

• Two Quest Tiers:
	• Repeatable Bounties (Trial Missions): Quick, repeatable objectives tied to Trials and deities (e.g., "Defeat 3 Iron Sentinels," "Clear a Zeus Trial without using a Fall") that award Renown, Coin, and Materials.
	• Multi-Step Quest Arcs: Persistent, sequential storylines spanning multiple steps (talking to hub deities, clearing specific Trials, reforging an Armament, swearing additional Oaths) that unlock new Trial tiers, Eras, and major rewards.
	• Server-Authoritative Tracking: Server event hooks (enemy defeated, trial cleared, oath sworn, armament reforged) advance progress through Layer 2 QuestController—clients never self-report quest progress.
• Long-Term Achievements & Titles:
	• Independent Milestone Tracking: Career objectives tracked independently of active quests (e.g., lifetime enemies defeated, Mythic Trials cleared without a Fall, total Oaths sworn, Armaments reforged, Era completions).
	• Permanent Passive Power & Titles: Completed achievements feed permanent micro-bonuses into CharacterStatsModel (e.g., +2% MaxVitality, +3% Coin/Renown gain, +2% AbilityPower) and unlock equipable Titles displayed beneath the player's name in hubs and on the HeroFrame HUD widget.
• Seasonal Events & Time-Limited Trials:
	• Rotating Mythic Events: Limited-time seasonal events (e.g., Solstice of Olympus, Tides of Poseidon, Underworld Eclipse) layered onto Era Hubs with themed hub decorations, limited-time event Bounties, and modifier-driven Event Trials.
	• Data-Driven Event Packs: Defined in Layer 1 (src/Shared/Data/Events/) with UTC start/end timestamps, event currency/token tables, and rotation rules so events toggle automatically without hardcoding dates in combat or hub logic.
	• Fair Event Rewards: Event tokens unlock exclusive seasonal Cosmetics (armor skins, weapon trails, Titles) and accelerated Materials/Seals—never pay-to-win or permanently locked combat power.

6. Core Design Philosophies

• Permanent Gear & Reforging (No Disposable Loot):
	• Armaments (weapons and armor) are long-term investments rather than vendor trash.
	• At the hub forge, players spend Coin and Materials to Reforge armor and weapons—rerolling stat affixes, upgrading item tiers, and swapping socketed Crests to tailor gear to their current Oath build.
• Fair Monetization — Earn Everything Through Play, Pay Only for Acceleration or Cosmetics:
	• Zero Pay-to-Win Walls: Every Deity Oath, Armament, Crest, Trial tier, and gameplay mechanic is 100% earnable through normal gameplay.
	• Optional Acceleration: Paid options may accelerate progression (e.g., Renown/XP boosters, Material/loot-drop convenience boosts, or extra saved build/loadout slots) without granting exclusive combat power.
	• Cosmetic Packs: Optional cosmetic bundles (alternate armor skins, weapon slash trails, custom deity VFX, and hub titles) provide visual expression without affecting combat stats.
• Deterministic, Skill-First Isometric Combat:
	• Controls: Simultaneous PC (WASD + smart click-to-move/chase, LMB 3-hit combo, RMB/Q Surge, E/R Oath abilities, Space 2-charge Dodge, F Rally) and Mobile (virtual thumbstick, tap-to-target/move, and bottom-right circular Thumb Arc buttons).
	• Resources: Vitality (health, restored via Rally charges and Waystones), Fervor (built via primary hits, spent on Surge/abilities), and 2-Charge Dodge (granting server-authoritative i-frames).
	• Mythic Trial Rules: Parties share 3 Falls (revives), with each revive applying a Burden stack (-10% max Vitality for the trial).
	• Cross-Platform & Colorblind Accessibility: No mouse-hover-only mechanics; every enemy telegraph and HUD timer pairs color with distinct geometric ground shapes, icons, or numeric counters.
• ARPG Build Depth & Endgame Replayability:
	• Rarity Tiers, Deity Sets & Crest Words: Armaments scale from Common to Mythic Relics and multi-piece Deity Sets, while socketing specific Crest combinations awakens build-defining Oath Words (inspired by Diablo 2 Runewords).
	• Elite Affixes & Trial Sigils: Higher-tier Trials feature Champion enemies with randomized telegraphed affixes and craftable Trial Sigils (custom risk/reward run modifiers for scaling endgame loot).
	• Hub Training Dummies & Wardrobe Transmog: Era Hubs include DPS/combat Training Dummies for testing respecs and multi-deity builds, plus a Wardrobe to apply unlocked Armament visuals over equipped gear.
• Handcrafted Trial Arenas & Seeded Encounter Variety:
	• Curated Isometric Geometry: Trials take place in handcrafted, multi-stage arenas designed for clean isometric sightlines, reliable click-to-move raycasting, and crisp telegraph readability on both PC and Mobile.
	• Dynamic Run Variety: While arena layouts and the final Trial Boss remain curated, each run uses a deterministic server seed to randomize trash-mob packs, Elite Affixes, environmental hazards, and mid-trial Mini-Bosses—keeping repeat runs fresh without procedural pathfinding bugs.

7. Persistent Progression, Multiplayer & Economy Rules

• Cross-Session Persistence (DataStore):
	• Persists Permanently: Onboarding/Proving Grounds completion flag, unlocked Mythological Eras, sworn Deity Oaths, earned skill points & per-deity tree allocations, saved Build Loadouts (active Q/E/R bar + passive mix + gear preset), Renown & Attunement ranks, forged Armaments & Crests, active/completed Quests & Bounties, lifetime Achievements & Titles, currencies (Coin, Seals, Materials, Charms), and unlocked Cosmetics.
	• Resets Per Trial / Session: Current Vitality, Fervor, Rally & Dodge charges, and active Mythic Trial Falls / Burden stacks.
	• Save Reliability: All DataStore reads/writes run strictly on the server inside pcall wrappers with session-locking/versioning and batched saves (on player leave and major milestones like completing a Trial, quest step, or reforging).
• Multiplayer & PvE Scope:
	• Co-Op PvE First: Shared social Era Hubs (e.g., Olympus) paired with Solo or Co-Op Party (1–4 players) instanced Trials and boss arenas—no open-world friendly fire.
	• Instanced Personal Loot: Trial rewards (Coin, Materials, Seals, Armament drops) roll server-side per player so party members never fight over drops.
• Single-Hero Profile with Saved Loadouts: 
    • Every player progresses a single persistent hero rather than managing alternate character slots—using frictionless skill respecs and saved Build Loadouts to swap between roles and multi-deity kits seamlessly.
• Place Architecture & Party Teleportation (TeleportService): 
    • Shared social Era Hubs and instanced 1–4 player Trials run as dedicated Roblox Places (or reserved servers via TeleportService), passing party membership and selected Trial/Sigil parameters securely with server-side validation on arrival.
• Graceful Disconnect Handling: 
    • If a party member disconnects mid-Trial, the server scales remaining encounter health cleanly without consuming a shared party Fall and allows a brief rejoin window.

8. Character Rigs, Equipment Visuals & Animation Pipeline

• Decoupled Simulation vs. Presentation: Combat hit windows, movement speeds, and enemy telegraphs are driven 100% by deterministic Layer 2 timers and server state—never by KeyframeReached or animation length—so hit registration stays fair and deterministic across PC and Mobile.
• Player Avatar Equipment & Attachments:
	• Player R15 avatars dynamically attach equipped Armaments (weapons and armor pieces) and active Cosmetic Skins via standard Roblox Accessory / Motor6D attachment points (RightGripAttachment, torso/shoulder/helm mounts) driven by server-replicated loadout state.
• Enemy Rigs & Boss Visuals:
	• Placeholder geometric rigs (such as MinotaurRig) will transition to custom-rigged R15/skinned enemy models with attached weapons, telegraphed ground/weapon indicators, and state-driven hit reactions.
• Animation & VFX Controller (Client Layer 3):
	• Dedicated client presentation controllers map deterministic movement and combat states (IDLE, RUN, DODGE, COMBO_1/2/3, CAST_Q/E/R, RALLY, TELEGRAPH, SLAM, DEFEATED) to Roblox AnimationTrack playback, weapon slash trails, hitstop/camera impulses, and deity-themed VFX—with asset IDs stored in Layer 1 config tables (src/Shared/Data/).

9. Music, Sound Effects (SFX) & Voice-Overs (VO)

• Adaptive Era & Encounter Music:
	• Context-Driven Tracks: Smooth crossfades between Title/Overview themes, Era Hub ambience (e.g., Olympus / Greek Forum), Trial exploration, and high-intensity Boss encounters—configured per Era and world state in Layer 1 (src/Shared/Data/AudioConfig.luau).
• 3D Positional Combat & UI SFX:
	• Event-Driven Feedback: Weapon swings, combo impacts, lightning/tidal/shadow deity abilities, Dodge whooshes, enemy telegraph warnings, Waystone heals, forging anvils, and UI button clicks play via a thin Layer 3 client AudioController triggered by CombatFeedback snapshots and local state transitions.
	• Audio Accessibility: Important combat audio cues (such as enemy slam telegraphs and low-Vitality alerts) always pair with visual ground/HUD indicators so the game remains fully playable with sound muted.
• Deity & Hub Voice-Overs (VO):
	• Narrative & Combat Barks: Spoken dialogue lines for hub deities (Zeus, Triton, Hades) when swearing Oaths, accepting multi-step Quest Arcs, or unleashing signature abilities—paired with on-screen subtitles/dialogue text and independent Music / SFX / VO volume sliders in the Settings drawer.

10. Multi-Mythos Expansion Architecture

Oathsworn is structured around modular Mythological Eras so new pantheons plug in as self-contained content packs without rewriting core engine logic:
• Era 1 — Greek Mythos (Launch): Hub: Olympus / Greek Forum; Deities: Zeus, Triton, Hades.
• Future Eras (Norse, Egyptian, Japanese, etc.): Each new mythos adds a data pack under src/Shared/Data/Eras/, new Deity Oath trees, enemy behaviors under src/Shared/Core/Behaviors/, and hub/trial worlds under src/Server/Worlds/ while reusing the exact same combat, skill-tree, quest, forging, and persistence systems.

11. Character Rigs, Equipment Visuals & Animation Pipeline

• Decoupled Simulation vs. Presentation: Combat hit windows, movement speeds, and enemy telegraphs are driven 100% by deterministic Layer 2 timers and server state—never by KeyframeReached or animation length—so hit registration stays fair and deterministic across PC and Mobile.
• Player Avatar Equipment & Attachments:
	• Player R15 avatars dynamically attach equipped Armaments (weapons and armor pieces) and active Cosmetic Skins via standard Roblox Accessory / Motor6D attachment points (RightGripAttachment, torso/shoulder/helm mounts) driven by server-replicated loadout state.
• Enemy Rigs & Boss Visuals:
	• Placeholder geometric rigs (such as MinotaurRig) will transition to custom-rigged R15/skinned enemy models with attached weapons, telegraphed ground/weapon indicators, and state-driven hit reactions.
• Animation & VFX Controller (Client Layer 3):
	• Dedicated client presentation controllers map deterministic movement and combat states (IDLE, RUN, DODGE, COMBO_1/2/3, CAST_Q/E/R, RALLY, TELEGRAPH, SLAM, DEFEATED) to Roblox AnimationTrack playback, weapon slash trails, hitstop/camera impulses, and deity-themed VFX—with asset IDs stored in Layer 1 config tables (src/Shared/Data/).

12. Technical & Architectural Principles (AGENTS.md)

• Strict 3-Layer Separation:
	• Layer 1 (src/Shared/Data/): Pure primitive configuration tables (ArenaConfig, CombatConfig, EnemyConfig, MovementConfig, UiConfig, Glossary, Eras/) with zero Roblox engine dependencies.
• Multi-Tier Headless Testing (./check.ps1):
	• Layer 2 Unit Specs (lune): Pure deterministic specs (tests/*.spec.luau) testing combat math, movement, enemy state machines, stat aggregation, quests, and inventory rules with zero engine dependencies.
	• Layer 3 Headless Integration Tests (lune + Roblox Mock Shim): Lightweight mock remotes and DataStore stubs in tests/integration/ that exercise full end-to-end server intent routing, encounter loops, trade transactions, and snapshot payloads outside Roblox Studio—reserving manual Studio (F5) playtests for camera feel, animations, audio, and visual polish.