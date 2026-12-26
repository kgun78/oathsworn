--!strict
-- Layer 1 (Shared Data - Single Source of Truth for Player-Facing Terminology):
-- Maps canonical domain keys (used in Core/ and Server/) to player-facing UI labels.
-- Renaming a term here updates all HUD labels without breaking domain logic or save schemas.

local Glossary = {
	GameTitle = "OATHSWORN",
	HeroRole = "Oathsworn",
	PatronKit = "Oath",
	Health = "Vitality",
	ClassResource = "Fervor",
	HealAbility = "Rally",
	RevivePool = "Falls",
	ReviveDebuff = "Burden",
	SocialHub = "Sanctuary",
	Checkpoint = "Waystone",
	Currency = "Coin",
	PityToken = "Seal",
}

return Glossary
