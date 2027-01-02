--!strict
-- Layer 1 (Shared Data - Single Source of Truth for Player-Facing Terminology):
-- Maps canonical domain keys (used in Core/ and Server/) to player-facing UI labels.
-- Renaming a term here updates all HUD labels without breaking domain logic or save schemas.

local Glossary = {
	-- Identity, patron kits, and world nouns
	GameTitle = "OATHSWORN",
	HeroRole = "Oathsworn",
	PatronKit = "Oath",
	SocialHub = "Sanctuary",
	Checkpoint = "Waystone",

	-- Core pools, abilities, and combat actions
	Health = "Vitality",
	ClassResource = "Fervor",
	HealAbility = "Rally",
	SurgeAbility = "Surge",
	Hold = "Hold",
	Dodge = "Dodge",
	Dodged = "Dodged",
	MoveUp = "Move up",
	MoveLeft = "Move left",
	MoveDown = "Move down",
	MoveRight = "Move right",
	KeyBindings = "Keys",
	Close = "Close",
	PressAKey = "Press a key...",
	KeyTaken = "That key is reserved",
	ResetKeys = "Reset to default",
	PrimaryAttack = "ATK",

	-- Combat feedback fragments (composed with numbers/icons in thin presentation helpers)
	Charge = "Charge",
	Hit = "Hit",
	SlamWarning = "SLAM",
	LineWarning = "STRIKE",
	ReservedButtonTag = "LOCKED",
	LevelAbbreviation = "Lv.",

	-- PC input hints displayed inside the mobile ThumbArc buttons for cross-platform parity
	PrimaryAttackMouse = "LMB", -- Keyboard keys come from the player's bindings
	OathOneKey = "Q",
	OathTwoKey = "E",
	OathThreeKey = "V",

	-- Party, progression, and economy nouns
	RevivePool = "Falls",
	ReviveDebuff = "Burden",
	Currency = "Coin",
	PityToken = "Seal",
}

return Glossary
