--!strict
-- Layer 1 (Data): the developer test courtyard.
-- A spawn is either fixed:  { Enemy = id, Position = {x, z}, Boss = true? }
-- or random from a pool:    { Pool = { id, ... }, Count = n, Positions = { {x, z}, ... } }

return {
	Id = "TestArena",
	Rooms = {
		{
			Id = "Courtyard",
			Spawns = {
				{ Enemy = "Minotaur", Position = { x = 0, z = -22 }, Boss = true },
			},
		},
	},
}
