--!strict
-- Layer 2 (Core - Single Responsibility): the command names a player can send, also used as
-- the `action` on combat results. Client, server and Core read them from here so a typo
-- cannot silently disconnect a button from its handler.

local CombatIntents = {
	PRIMARY_ATTACK = "PRIMARY_ATTACK",
	SURGE = "CAST_Q",
	RALLY = "RALLY",
	DODGE = "DODGE",
	TARGET_SELECT = "TARGET_SELECT",
	TARGET_CLEAR = "TARGET_CLEAR",
}

return CombatIntents
