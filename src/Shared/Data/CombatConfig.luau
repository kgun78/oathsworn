--!strict
-- Layer 1 (Data): Pure primitive configuration table for Slice 3 combat, combo, Fervor, and Rally tuning.
-- Contains zero Roblox types or globals so it remains portable across engines and testable in Lune.

local CombatConfig = {
	-- Player Vitality (Health) & Fervor (Ability Resource) pools
	MaxVitality = 200,
	StartingVitality = 140, -- Start slightly below max in Slice 3 so you can immediately test Rally healing!
	MaxFervor = 100,
	StartingFervor = 35, -- Start with enough Fervor to cast Q right away during testing

	-- Charge-Based Heal: Rally (replaces potion spam)
	MaxRallyCharges = 1,
	RallyHealPercent = 0.35, -- Restores 35% of MaxVitality per charge (70 Vitality)
	RallyCooldownSeconds = 1.5, -- Brief internal cooldown between Rally uses
	RallyDamageRechargeGoal = 200, -- Dealing 200 total damage in combat restores 1 spent Rally charge

	-- 3-Hit Primary Weapon Combo (deliberate ~0.8s cadence, builds Fervor)
	PrimaryRange = 9.0, -- Melee spear/blade reach in studs
	PrimaryAttackCooldown = 0.65, -- Minimum time between combo swings
	ComboResetWindow = 1.6, -- Seconds before combo step resets back to Hit 1
	ComboStepDamage = { 28, 34, 52 }, -- Hit 1, Hit 2, and Finisher Hit 3 base damage
	ComboStepFervorGain = { 15, 18, 27 }, -- Fervor generated per hit (total 60 Fervor across a full 3-hit combo)

	-- Surge: Static Surge, a basic hero ability tied to no god (spends Fervor)
	StaticSurgeFervorCost = 35,
	StaticSurgeBaseDamage = 120,
	StaticSurgeRange = 18.0,
	StaticSurgeCooldown = 4.0,

	-- Sanctuary Waystone passive recovery
	WaystoneHealPerSecond = 40, -- Vitality restored per second while inside the Waystone's heal aura

	-- Shared remote instance names (single source of truth for Server RemoteRegistry + Client consumers)
	RemotesFolderName = "Remotes", -- Folder in ReplicatedStorage containing combat remotes
	CombatIntentName = "CombatIntent", -- Client -> Server RemoteEvent for combat/targeting intents
	CombatFeedbackName = "CombatFeedback", -- Server -> Client RemoteEvent for HUD/combat snapshots

	-- Attribute on an enemy's model that holds its encounter id
	EnemyIdAttribute = "EnemyId",

	AttackRepeatSeconds = 0.7, -- While the attack key is held; just over the swing cooldown

	-- Training Dummy default settings for Slice 3
	DummyMaxVitality = 1000,
	DummyPosition = { x = 0, z = -18 }, -- Placed 18 studs north of spawn
}

return CombatConfig
