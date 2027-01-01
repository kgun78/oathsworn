Oathsworn — Dungeon Rules

Decisions about how a trial plays, so the dungeon slices (7–12) are built once.
Numbers are starting points to tune in playtests. Timers and sizes are settings, not fixed code.

1. Falling & Revives (AGREED)

• Each player has 3 revives of their own. Burden: each revive used takes 10% off that player's maximum Vitality for the run.
• In a party, a fallen player is DOWN for 5 seconds and enemies ignore them. A teammate who holds for 1.5 seconds picks them up; the timer pauses meanwhile.
• A teammate's save uses no revive and adds no Burden, and works even on a player with no revives left.
• Not saved (or solo, at once): the player uses a revive and returns just inside the current room.
• A returning or saved player is protected and ignored until they move, attack, dodge or Rally, or for 2 seconds. A visible shield uses shape and motion, not color alone.
• Defeated enemies stay defeated and survivors keep their damage. Solo, survivors go back to their spawn spots.
• Out of revives: you spectate unless a teammate saves you while you are down. Enemy health scales down as it does for a disconnect.
• The run fails when nobody is standing and nobody has a revive left.
• If nobody inside a room is left standing or down, the fight resets: enemies return to their spawn spots. Ordinary enemies keep their damage and defeated ones stay defeated; mini-bosses and bosses return to full health.
• Exception to returning inside the room: if everyone falls to a mini-boss or boss, players return outside its door, where a banked rest can be used before walking back in. While a teammate is still fighting, a returning player comes back inside.
• A failed run restarts the dungeon. You keep what you picked up but get no completion reward.
• A spectator gets the completion reward only if they took part in the final boss fight.

What you have afterwards
| | Saved by a teammate | Returning with a revive |
|---|---|---|
| Vitality | Half | Full, less Burden |
| Rally | As when you fell | As when you fell |
| Dodge | As when you fell | Full |
| Fervor | Kept | Zero |
| Banked rest | Kept | Kept |

• When everyone falls to a boss, each player's Rally returns to what they had on entering.

2. Dodge & Healing (AGREED)

• Heroes start with 1 dodge charge and 1 Rally charge. Try a 4-second dodge recharge first.
• A dodge protects for 0.4 seconds from its start, against all enemy and trap damage.
• Dodging through enemies is earned, not basic. Until then, enemies must not be able to fully surround a hero.
• Rally is the only carried heal; there is no separate flask. A charge heals 35% of maximum Vitality, and dealing 200 damage restores a spent charge.
• A run starts with full Vitality, full charges and no Fervor.
• Refilling happens by resting (section 5).

Favor: gifts from the gods
• Completing a god's trials earns permanent upgrades (more charges, faster recharge) and passive abilities.
• A slotted passive is called a Boon (label can change). Nothing earned is ever lost.
• Slots: 1 after escaping the Labyrinth, 2 after the other two Tier 0 trials, 3 after Tier 2.
• Each further trial can add another Boon. Each Boon has three ranks, earned on harder versions of that god's trial.
• Boons are swapped in the hub. Swapping when resting is still to be decided; allowing it would make the hub choice matter less.
• Equipment and crests can further enhance a Boon, but only one that has been earned and is slotted (details with items, Slice 16).
• Examples: Hermes: second dodge, faster dodge recharge, dodge through enemies. Hestia: second Rally, faster Rally recharge, Rally heals the group (and gives a solo hero something too).
• Charges, recharge times and Boons come from each hero's saved data, not fixed settings.

3. Camera (AGREED)

• The isometric camera turns in 90° steps, not freely: Z / C on PC, two buttons on touch.
• Movement and dodge directions follow the view. Walls in the way fade; ground warnings stay visible.
• Built in Slice 8. Rooms must look right from all four sides.

4. Run Structure (AGREED)

• The Labyrinth takes 8–12 minutes: one linear path of three enemy rooms, then the Minotaur.
• One difficulty for now; the dungeon format carries a difficulty field for later tiers.
• The party is fixed at the start. A disconnected player can rejoin briefly; a solo player who quits starts over.

Layout
• Each run connects room templates chosen by a server seed; themes re-skin them and each era has its own enemy list.
• Order: start room, three rooms drawn without repeats from about eight, a rest room, then a fixed boss room.
• One path: it may bend, never branches or overlaps. A player's first Labyrinth run uses a fixed layout.
• Rooms are turned in quarter turns, and may be mirrored, when a run starts, never during play.
• Rooms sit wall to wall. Only the way in and the way on stay open; other doorways become plain wall. Where widths differ, the opening takes the narrower one.
• Room sizes follow the party. Solo runs draw small and medium rooms; parties of two or more draw medium, large and huge. For shapes with two sizes, solo gets the smaller and parties the larger. The Minotaur room is the same for both.

Doors
• Combat and boss rooms have one-way doors: anyone can walk in at any time, nobody walks back out until the room is cleared.
• The fight starts when the first player steps in. The exit stays barred until the enemies are defeated.
• Attacks do not cross a doorway barrier in either direction.
• A teammate waiting outside does not stop the fight resetting (section 1).
• An enemy notices heroes anywhere in its room and does not reset for being chased far from its spawn.
• The one-way side is shown by shape and a glow, not color alone.

Rooms
• A shape sets the outline, size and allowed doorways. A room is one data file that names a shape and adds walls, obstacles and spawn spots; tests reject rooms that break their shape.
• One map square is 4 studs (about one hero wide).
• Every outer edge is wall or doorway, and the walls count toward the room's size.
• Doorways and passages are at least 2 squares wide. Doorways may sit on any straight outer wall, never in a corner; unused ones are walled up.
• Combat rooms have at least two doorways; start and boss rooms at least one.
• A combat room marks as many M and R spots as its size's enemy count.

Sizes (PROVISIONAL until the first three rooms have been walked)
| Shape | Map size | Starting enemy count |
|---|---|---|
| Square small / medium / large | 20×20 / 25×25 / 30×30 | 3 / 5 / 7 |
| Square huge (parties only) | 35×35 | 9 |
| Rectangle short / long | 20×25 / 20×35 | 4 / 6 |
| L medium / large | fits 25×25 / 30×30, arms at least 8 wide | 5 / 7 |

• The Minotaur room is large (30×30). Start and rest rooms are small squares (20×20).
• A start room has one H; the builder places the rest of the party around it.

Legend (reserved letters)
| Letter | Meaning |
|---|---|
| # | Wall or obstacle |
| . | Floor |
| blank | Outside the room |
| D | Doorway |
| M | Melee enemy spot |
| R | Ranged enemy spot |
| H | Hero start (start room only) |
| * | Rest point (rest room only) |
| ~ | Pit or deep water: blocks walking; ranged attacks cross it |
| , | Slow ground |
| ^ | Spikes (not built yet) |

• A room can add its own letters for objects, and link them (a lever opens a gate), or name a specific enemy for a set piece. A new kind of object needs code once. Reserved letters never change meaning.
• Objects needing exact positions go in a list beside the map.
• Enemies path around walls, using the same map. Enemies around a blind corner, or off screen for ranged ones, do not attack until they can see a hero.
• Automated checks: doorways line up and every spawn is reachable.
• The map is the gameplay skeleton; themes and decoration supply the look.
• LATER: support maps drawn in Tiled (mapeditor.org, free), converted to the same room data. Each room is edited as text or in Tiled, never both.

Ground Hazards (slow ground is built; the rest are not yet)
| Ground | Map | What it does |
|---|---|---|
| Slow (mud, shallows) | , | Slows heroes and enemies to 60% speed as a starting value. Dodge works as normal |
| Spikes | ^ | Rise and fall on a steady rhythm, so they can be crossed with timing |
| Arrow plate | room's own letter | Stepping on it shows a line warning, then arrows fly |
| Boulder plate | room's own letter | Stepping on it shows a circle warning, then a boulder drops |

• Traps are always visible, and each kind has its own shape, not just a color.
• A trap shows where it will hit and leaves time to move. A well-timed dodge also protects.
• Traps hurt enemies too. Only heroes set off plates.
• Trap damage is a share of maximum Vitality, starting around 15%.
• No traps near doorways or the hero start.
• Plates reuse the line and circle warnings that enemy attacks already use.

Outdoor Zones
• Outdoor areas such as swamps are rooms with an outdoor theme, linked like dungeon rooms. There is no free-roaming open world.
• The same letters apply: walls become reeds or dead trees, pits become deep water, and doorways become gaps in a thicket closed by mist.
• Shapes stay as they are. Blocking squares inside a room gives it a ragged outline.
• The Labyrinth comes first. The Hydra's marsh at Lerna is a candidate for the first outdoor trial.

Height
• Room data is a list of levels, each a flat text map. Every room starts with one.
• Ladders and stairs move heroes between levels, and may arrive after the first rooms.
• No fighting across heights, jumping or slopes. Drops beyond walkways can be scenery.

Look (GOAL: dungeons must not look blocky)
• The grid decides collision and gameplay only; it is never what the player sees as-is.
• A theme kit supplies modelled wall, corner, floor and prop pieces, with variants so neighbours differ.
• The builder picks pieces by their surroundings and scatters decoration that never blocks movement or hides ground warnings.
• Lighting and atmosphere finish each theme. The kit's 3D pieces have to be made or sourced.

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

7. Hub, Trials & Testing

Agreed
• One Roblox place with two modes: public servers are the hub, private reserved servers run trials.
• New players start in the Labyrinth and reach the hub after escaping.
• After a run the party returns to the hub together.

Testing in Studio (agreed)
• Pressing Play shows an on-screen test menu, not a settings file: Room, Dungeon or Hub; a room picker; a seed; enemy and invincible toggles. Until dungeons exist it also offers today's Courtyard.
• The menu can be reopened while playing. It starts with Room and Courtyard, and gains Dungeon and Hub as they exist.
• Studio only: the server ignores its requests in a published game.
• Editing a room's map needs Stop and Play to reload. Remembering the last choice can wait for saving (Slice 15).

8. Still to Decide

Proposed, not yet confirmed
• The party leader picks a trial, everyone gets a Ready prompt, and only the leader needs it unlocked.
• A "Run again" button on the reward screen.
• The trial server checks party and trial details itself and never trusts data sent by a player's device.

Open
• The Minotaur needs more than its one slam.
• Teaching new players the controls.
• The enemy list: names and one clear behavior each.
• What players pick up in a run before saving and items exist.
• Swapping Boons at rest points.
• Progression currencies: XP, Renown, Attunement, Coin, Materials, Seals and Charms.
