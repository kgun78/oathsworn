Oathsworn — Dungeon Rules

Decisions about how a trial plays, so the dungeon slices (7–12) are built once.
Numbers are starting points to tune in playtests.

1. Defeat & Revives (AGREED)

• Each player has 3 revives of their own, solo or in a party.
• A teammate can revive you where you fell; that uses one of your revives, not theirs.
• With no teammate reviving you, you return at the last checkpoint. Cleared rooms stay cleared.
• Burden: each revive takes 10% off that player's maximum Vitality for the run.
• Out of revives: you spectate. Others carry on, and enemy health scales down as it does for a disconnect.
• The run fails only when nobody is standing and nobody has a revive left.
• Mini-bosses and final bosses reset to full health if nobody is left standing, and keep their damage while anyone is still fighting.
• A failed run restarts the dungeon. You keep what you picked up but get no completion reward.
• A spectator gets the completion reward only if they took part in the final boss fight.

2. Dodge & Healing (AGREED)

• Heroes start with 1 dodge charge and 1 Rally charge. Try a 4-second dodge recharge first.
• A dodge protects for 0.4 seconds from its start, against all enemy damage.
• Dodging through enemies is earned, not basic. Until then, enemies must not be able to fully surround a hero.
• Rally is the only carried heal; there is no separate flask.
• Refilling happens by resting (section 5).
• A teammate's revive returns you at half Vitality with your current Rally charges; a rest point return is full.

Favor: gifts from the gods (AGREED)
• Completing a god's trials earns permanent upgrades (more charges, faster recharge) and passive abilities.
• Passives are slotted by choice, with a limited number of slots (number to be decided). Nothing earned is ever lost.
• Each further trial can add another passive.
• Passives are swapped in the hub. Swapping when resting is still to be decided; allowing it would make the hub choice matter less.
• A slotted passive is called a Boon (label can change).
• Slots: 1 after escaping the Labyrinth, 2 after the other two Tier 0 trials, 3 after Tier 2.
• Each Boon has three ranks, earned on harder versions of that god's trial.
• Equipment and crests can further enhance Boons, but only a Boon that has been earned and is slotted (details with items, Slice 16).
• Examples: Hermes: second dodge, faster dodge recharge, dodge through enemies. Hestia: second Rally, faster Rally recharge, Rally heals the group (and gives a solo hero something too).
• Charges, recharge times and passives come from each hero's saved data, not fixed settings.

3. Camera (AGREED)

• The isometric camera turns in 90° steps, not freely: Z / C on PC, two buttons on touch.
• Movement and dodge directions follow the view. Walls in the way fade; ground warnings stay visible.
• Built in Slice 8. Rooms must look right from all four sides.

4. Run Structure (AGREED except layout)

• The Labyrinth takes 8–12 minutes: one linear path of three enemy rooms, then the Minotaur.
• One difficulty for now; the dungeon format carries a difficulty field for later tiers.
• The party is fixed at the start. A disconnected player can rejoin briefly; a solo player who quits starts over.
• The boss room seals when the fight starts, bringing in any teammate still outside.

Layout (AGREED)
• Each run connects room templates chosen by a server seed; themes re-skin them and each era has its own enemy list.
• Order: start room, three rooms drawn without repeats from about eight, a checkpoint, then a fixed boss room.
• One path: it may bend, never branches or overlaps. Rooms can be rotated.
• A player's first Labyrinth run uses a fixed layout.
• Rooms are rotated or mirrored when a run starts, never during play.
• Doorways share one width and may sit on any straight outer wall; unused ones are walled up.
• Doors stay barred until the room's enemies are defeated.
• Rooms are written as text maps in Layer 1 data, and the game builds them:
	# wall, . floor, D doorway, M melee spot, R ranged spot, blank = outside the room
• Enemies path around walls, using the same map.
• Automated checks: doorways line up and every spawn is reachable.
• Later decoration can be added by hand in Studio without changing the maps.

Shapes & Room Variations (AGREED)
• A shape sets the outline, size and allowed doorways. A room is one data file that names a shape and adds walls, obstacles and spawn spots; tests reject rooms that break their shape.
• Shapes: square (small 40×40, medium 60×60, large 80×80 studs), rectangle (short, long) and L (medium, large). One map character is 4 studs.
• Rotation and mirroring give every orientation from one drawing.
• Rooms mark melee or ranged spots and the era's enemy list picks who appears. A set piece may name a specific enemy.
• Enemies around a blind corner do not attack until they can see a hero.
• A room can define extra letters for enemies, obstacles and interactive objects, and link them (a lever opens a gate). Behaviour lives in code, once per object type.
• Objects needing exact positions go in a list beside the map.
• The map is the gameplay skeleton; themes and decoration supply the look.
• LATER: support maps drawn in Tiled (mapeditor.org, free), converted to the same room data, so rooms can be painted with a mouse.

Height (AGREED)
• Room data is a list of levels, each a flat text map. Every room starts with one.
• Ladders and stairs move heroes between levels, and may arrive after the first rooms.
• No fighting across heights, jumping or slopes. Drops beyond walkways can be scenery, and pits block movement.

Look (GOAL: dungeons must not look blocky)
• The grid decides collision and gameplay only; it is never what the player sees as-is.
• A theme kit supplies modelled wall, corner, floor and prop pieces, with variants so neighbours differ.
• The builder picks pieces by their surroundings and scatters decoration that never blocks movement or hides ground warnings.
• Lighting and atmosphere finish each theme.
• The kit's 3D pieces have to be made or sourced.

5. Resting (AGREED)

• Rest points are fixed places. The Labyrinth has one, before the Minotaur; longer dungeons get about one per three or four rooms.
• Each rest point gives each player one rest per run: use it then, or bank it.
• A banked rest can be used at a later rest point or at the boss door. A player can hold only one.
• A rest refills Vitality and Rally charges only, not revives, Burden or Fervor. Never during combat.
• Resting in the hub is free and unlimited.
• A HUD icon, glow and chime show a held rest, so it never relies on text alone.
• One rest system; each era's strings file supplies the names and lines.

Greek text
• Rest point: Sacred Flame. Banked rest: Ember of Hestia.
• Banking: "You cup an ember. The hearth goes with you."
• Using: "The ember flares. For a breath, you are home."
• Already holding one: "One ember is all a mortal can carry."

6. Names in Code and on Screen (AGREED)

• Code uses one neutral term per thing; what the player reads comes from configuration and can change at any time.
• Resting and travel are separate things: RestPoint, BankedRest and TravelPoint.
• Greek labels: Sacred Flame, Ember of Hestia, Herm Stone. Names that differ by era live in that era's strings file; terms shared by all eras stay in the Glossary.
• "Waystone" in today's code and Glossary is to be replaced (tracked in ROADMAP Slice 9).

7. Hub & Trials

Agreed
• One Roblox place with two modes: public servers are the hub, private reserved servers run trials.
• New players start in the Labyrinth and reach the hub after escaping.
• After a run the party returns to the hub together.

PROPOSED, not yet confirmed
• The party leader picks a trial, everyone gets a Ready prompt, and only the leader needs it unlocked.
• A "Run again" button on the reward screen.
• The trial server checks party and trial details itself and never trusts data sent by a player's device.

Testing in Studio (AGREED)
• Pressing Play shows an on-screen test menu, not a settings file: Room, Dungeon or Hub; a room picker; a seed; enemy and invincible toggles.
• The menu can be reopened while playing. It starts with Room only, and gains Dungeon and Hub as they exist.
• Studio only: the server ignores its requests in a published game.
• Editing a room's map needs Stop and Play to reload. Remembering the last choice can wait for saving (Slice 15).

8. Still to Decide

• Progression currencies: XP, Renown, Attunement, Coin, Materials, Seals and Charms.
