--!strict
-- Layer 1 (Data): Pure primitive configuration table for Slice 4 Enemy AI and Telegraph tuning.
-- Contains zero Roblox types or globals so it stays engine-agnostic and testable in Lune.

local EnemyConfig = {
	-- Enemy Identity & Vitality
	Name = "Temple Minotaur",
	MaxVitality = 600,
	SpawnPos = { x = 0, z = -22 }, -- Spawns 22 studs north of center

	-- Aggro & Chase Behavior
	AggroRange = 28.0, -- Distance (in studs) at which the enemy spots an Oathsworn and engages
	LeashRange = 45.0, -- Distance from SpawnPos before resetting back to spawn
	MoveSpeed = 11.0, -- Slower than player WalkSpeed (18) so kiting and positioning feel fair
	AttackTriggerRange = 7.5, -- Distance at which the enemy stops moving and starts its telegraphed slam

	-- Readable Ground Telegraph Slam (Core Principle #3 & #5: 1.5s windup, shape + icon + color)
	TelegraphWindupSeconds = 1.5, -- 1.5s readable warning before impact
	TelegraphRadius = 8.5, -- Circular ground slam radius (in studs)
	SlamDamage = 55, -- Damage dealt to any Oathsworn still inside the circle when the 1.5s timer finishes
	AttackCooldownSeconds = 2.2, -- Recovery pause after slamming before starting the next windup
	RespawnSeconds = 4.0, -- Seconds before defeated enemy respawns for continuous testing
}

return EnemyConfig
