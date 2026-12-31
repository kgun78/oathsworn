--!strict
-- Layer 1 (Data): the Temple Minotaur. Add an enemy by adding a file like this one.
-- Its display name lives in `GreekStrings`; where it spawns is decided by the dungeon.

return {
	Id = "Minotaur",
	MaxVitality = 600,

	AggroRange = 28.0, -- Studs
	LeashRange = 45.0, -- Studs from spawn before resetting
	MoveSpeed = 11.0, -- Slower than the player so kiting stays fair
	AttackTriggerRange = 7.5,
	RespawnSeconds = 4.0,

	-- Used in order, then repeated.
	Attacks = {
		{ Behavior = "TelegraphedStrike", Telegraph = "CircleSlam", Damage = 55, CooldownSeconds = 2.2 },
	},

	Visual = {
		TorsoSize = { x = 4.2, y = 6.8, z = 4.2 },
		TorsoHeight = 3.4, -- Studs from the ground to the torso center
		TorsoRGB = { r = 165, g = 65, b = 55 },
		CrestDiameter = 2.5,
		CrestOffset = 4.3, -- Studs above the torso center
		CrestRGB = { r = 255, g = 165, b = 55 },
		HitFlashRGB = { r = 255, g = 225, b = 130 },
		HitFlashSeconds = 0.12,
	},
}
