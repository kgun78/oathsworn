Oathsworn — Items, Loot & Appearance (DRAFT for discussion)

Status: a proposal, not yet agreed. Nothing here is built, and the roadmap has not been changed to match.
All numbers are starting points to tune in playtests.

1. Goals

• Gear drops from trials and visibly changes the hero.
• Gear is permanent and worth keeping (no disposable loot).
• The shop sells cosmetics and better loot chances, never exclusive power.

2. Avatar (DECIDED: option A)

Players keep their face and hair; the game supplies the gear and body size.
• Keep: head, face, hair and skin tone, so players still look like themselves.
• Standardize: R15 rig with fixed body proportions, so every hero is the same size, animations line up and nobody is harder to see.
• Replace: the player's clothing, hats, back and shoulder items are removed while playing, so equipped gear is what you see.

Rejected: the avatar unchanged (outfits hide or clash with gear) and one shared hero (players lose their identity).

3. Equipment Slots

First release (all visible): Weapon, Helm, Chest, Boots.
Later: Offhand (visible), Ring and Amulet (stats only, no model).
The placeholder InventoryModel already names all seven, so adding later needs no rework.

Visuals
• Weapon: a model held in the right hand.
• Helm: a rigid accessory on the head; it hides hair only if the helm covers it.
• Chest and Boots: rigid armor pieces on torso and feet. Cloth that bends with the body ("layered clothing") looks better but costs far more art work, so it comes later.
• The camera looks down from a distance, so silhouette and color matter more than fine detail.

4. Rarity and Stats

| Rarity | Color + icon | Bonus stats | Example source |
|---|---|---|---|
| Common | grey, circle | 0 | any trial |
| Uncommon | green, triangle | 1 | any trial |
| Rare | blue, square | 2 | bosses, Tier 1+ |
| Epic | purple, diamond | 3 | Tier 2+ bosses |
| Mythic | gold, star | 3 + a unique effect | Tier 3 bosses |

• Every item has one main stat by slot: Weapon = AttackPower, Helm = MaxFervor, Chest = MaxVitality and Armor, Boots = MoveSpeed.
• Bonus stats come from the eight core stats in the game overview.
• Gear Score (sum of item levels) is the "power threshold" that gates trials, together with character level.
• Rarity is always shown with an icon as well as a color.

5. Loot Drops

• Rolled on the server, separately for each player.
• A trial boss always drops one item. Trash enemies drop Coin and Materials only.
• Starting boss odds (Tier 0): Common 60%, Uncommon 30%, Rare 10%.
• Pity: each clear without a Rare or better gives a Seal; 10 Seals buy a Rare of a chosen slot.
• Duplicates and unwanted items are salvaged into Materials.
• The first Labyrinth clear gives a fixed starter Weapon and Chest, so every player sees gear change their look early.

6. Forge and Reforging

• Upgrade an item's level with Coin and Materials.
• Reforge rerolls one bonus stat.
• Upgrading never destroys an item.

7. Shop

Cosmetics (no stats): weapon glows and trails, armor dyes, ability color effects, titles, and "transmog" (wear one item's look with another's stats).

Loot boost: raises the chance of higher rarity for a limited time.
Because this changes random outcomes for money, Roblox's rules on paid random items apply:
• Show the real odds as numbers before purchase, and keep them updated while a boost is active.
• Check PolicyService ArePaidRandomItemsRestricted and hide or replace the purchase for players who are not eligible.
• The same applies to anything bought that leads to a random roll, including Charms if they can be bought.
• Proposed limit: boosts never stack, and never make anything obtainable that free players cannot get.
Source: https://create.roblox.com/docs/production/monetization/paid-random-items (re-check before building the shop).

8. Place in the Roadmap

• This design is Slice 16 (items, equipment and appearance), after the saved profile (15) and before escape rewards (17).
• The shop is Slice 20. Hero animations (13) use the standardized R15 avatar.

9. Open Questions

• Who makes or sources the armor and weapon models?
• Should a loot boost be personal, or shared with the party?
• Does trading (Slice 23) include Mythic items?
