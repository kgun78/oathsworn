-- Layer 1 (Data): the keyboard actions a player can rebind, and their starting keys. Keys are
-- `Enum.KeyCode` names. The mouse and touch controls are not affected.

return {
	-- In the order the Keys panel lists them. `Label` is a Glossary key.
	Actions = {
		{ Id = "MoveUp", Label = "MoveUp", Key = "W" },
		{ Id = "MoveLeft", Label = "MoveLeft", Key = "A" },
		{ Id = "MoveDown", Label = "MoveDown", Key = "S" },
		{ Id = "MoveRight", Label = "MoveRight", Key = "D" },
		{ Id = "Dodge", Label = "Dodge", Key = "Space" },
		{ Id = "Attack", Label = "PrimaryAttack", Key = "F" },
		{ Id = "Surge", Label = "SurgeAbility", Key = "R" },
		{ Id = "Rally", Label = "HealAbility", Key = "G" },
	},

	-- Keys Roblox or the game already uses. The arrow keys always move.
	Reserved = { "Escape", "Tab", "Slash", "Backquote", "F9", "Up", "Down", "Left", "Right", "Unknown", "None" },

	-- Short names for the on-screen buttons; other keys show their own name.
	ShortNames = {
		Space = "SPC",
		LeftShift = "SHIFT",
		RightShift = "SHIFT",
		LeftControl = "CTRL",
		RightControl = "CTRL",
		LeftAlt = "ALT",
		RightAlt = "ALT",
		Zero = "0",
		One = "1",
		Two = "2",
		Three = "3",
		Four = "4",
		Five = "5",
		Six = "6",
		Seven = "7",
		Eight = "8",
		Nine = "9",
	},
}
