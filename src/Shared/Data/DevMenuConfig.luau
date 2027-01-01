-- Layer 1 (Data): the Studio-only test menu. None of this appears in a published game.

return {
	-- Off: Studio behaves like before, with the courtyard built as soon as you press Play.
	Enabled = true,
	RemoteName = "DevMenu",
	-- Where heroes stand when the courtyard is chosen.
	CourtyardStart = { x = 0, z = 40 },
	-- The platform heroes wait on until something is chosen.
	WaitingFloorSize = 40,

	Text = {
		Open = "TEST MENU",
		Close = "Close",
		Title = "Pick what to test",
		Choose = "Choose a scene",
		Courtyard = "Courtyard (Minotaur)",
		RoomPrefix = "Room: ",
		Dungeon = "Dungeon",
		Party = "Dungeon for a party",
		Enemies = "Courtyard enemies",
		Invincible = "Invincible",
		On = "ON",
		Off = "OFF",
		Seed = "Seed (blank = new)",
		Loading = "Loading...",
		Loaded = "Loaded ",
	},

	-- Layout in pixels.
	Width = 260,
	MaxListRows = 6, -- Longer lists scroll
	RowHeight = 34,
	Gap = 6,
	Margin = 12,
	TopOffset = 64, -- Clears Roblox's own top bar
}
