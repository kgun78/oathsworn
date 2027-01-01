Oathsworn — Drawing a Room

A room is one text file. Draw it, press Play in Studio, and pick it from the test menu.

1. Start a room

Copy a file in src/Shared/Data/Rooms/ and rename it, ending in Room (for example OliveCourtRoom.luau).
It looks like this:

	return {
		Shape = "SquareSmall",
		Kind = "Combat",
		Levels = {
			{
				"#########DD#########",
				"#..................#",
				...
			},
		},
	}

Each quoted line is one row of the map, top row north. Each character is one square, about as wide as a hero.

2. Letters

| Letter | Meaning |
|---|---|
| # | Wall or obstacle |
| . | Floor |
| space | Outside the room (L shapes only) |
| D | Doorway |
| M | Melee enemy spot (red square in the test room) |
| R | Ranged enemy spot (blue disc) |
| H | Hero start (start rooms only) |
| * | Rest point (rest rooms only) |
| ~ | Pit or deep water |
| , | Slow ground, such as mud (raised ripples in the test room) |

3. Shapes

| Shape | Size | Enemy spots |
|---|---|---|
| SquareSmall / SquareMedium / SquareLarge | 20×20 / 25×25 / 30×30 | 3 / 5 / 7 |
| SquareHuge (parties only) | 35×35 | 9 |
| RectangleShort / RectangleLong | 20×25 / 20×35, either way round | 4 / 6 |
| LMedium / LLarge | fits 25×25 / 30×30 with one corner blank, arms at least 8 | 5 / 7 |

Kind is Combat, Rest, Start or Boss. Only Combat rooms need an exact number of M and R spots.

4. Rules the game checks

• Every row is the same length.
• The outer edge is all wall or doorway.
• Doorways are at least 2 squares wide, in a straight wall, never in a corner.
• Combat and rest rooms have at least 2 doorways; start and boss rooms at least 1.
• Every floor square can be reached, and no gap is only 1 square wide.

If a room breaks a rule, the test menu says which room and what is wrong, usually with the row and column.

5. Testing

• The menu is in Studio only. The button in the top left opens and closes it.
• After editing a map, press Stop and then Play to load the new version.
• Pick Dungeon in the drop-down to chain rooms into a full run. Type a seed to get the same one again, and switch "Dungeon for a party" on for the larger rooms. Start, rest and boss rooms join in like any other.
• Click or tap to walk: your hero goes round walls and pits, and keeps out of mud where it can.
• A single room's doorways are blocked; a dungeon connects them. Enemy spots are markers; enemies come later.
• To check every room without Studio, run ./check.ps1.
