# Adaptations for the turn-based format

Decisions made where a real-time rule needed a turn-based equivalent, and
intentional deviations from the reference ruleset.

## Time
- 100 integer ticks = 1 simulated second. Every action has a tick cost; the actor with the lowest next-action tick moves next (ties: lowest id).
- A world "pulse" runs once per simulated second: effect durations and damage-over-time, fatigue regeneration, item recharge, perception. Spell durations therefore count seconds of simulated time, not player actions.
- 1 tile = 128 world units (`aTileUnits`). Move cost = 128 / speed seconds, using the reference walk/run/sneak speed formulas, times a terrain multiplier (bog 1.5, shallows 2). Diagonal steps cost the same as orthogonal ones (roguelike convention).
- Game clock runs at the reference timescale (30 game seconds per simulated second). Resting advances whole hours.
- Only the current map is simulated; other maps are frozen until you return.

## Combat
- Attack wind-up: the reference damage is `min + (max-min) * charge`. The player chooses between **power** swings (charge 1.0, full swing time) and **quick** jabs (charge 0, half the time). NPCs use a random charge with proportional time. Swing time = 1.0 s / weapon speed (`aAttackBaseSeconds`).
- Attack type (chop/slash/thrust) is always the weapon's best (the reference "always use best attack" option).
- Reach >= 1.5 (spears, staves, halberds) strikes two tiles away.
- Block uses the reference formula with the stationary bonus always applied; facing angle is ignored.
- Knockdown lasts 1.5 s of lost time. Zero fatigue = helpless until it recovers.
- Paired armour: pauldrons and gauntlets are single items covering both sides (slot weights 0.2 and 0.1, weight-class reference weights doubled).
- Creatures use combat/magic/stealth ratings in place of individual skills, as in the reference.
- No difficulty slider.

## Magic
- Casting takes 1.5 s (`aCastSeconds`). Touch = adjacent tile; Target = a projectile along a line; area in feet converts at 6 ft per tile.
- Spell school is that of the costliest effect (the reference uses the lowest `2*skill - cost`; equivalent for single-effect spells).
- Calm / Demoralize / Frenzy / Turn Undead succeed if magnitude >= 2 x target level (the reference adjusts hidden Fight/Flee ratings).
- Summons are allies that follow and fight; one bound weapon at a time.
- Levitation, water walking/breathing, telekinesis, slowfall and jump are omitted (no vertical or underwater play).
- "Anchor"/"Return" give mark/recall-style teleportation.
- Spellmaking and enchanting use preset magnitude and duration steps instead of sliders.

## Stealth and crime
- Perception is rolled once per second per observer with the reference sneak formula; "in front" is taken from the observer's last move direction.
- Unaware targets cannot evade and take x4 sneak-attack damage from a sneaking player.
- Pickpocketing takes one random item or some gold rather than opening the victim's inventory.
- Crime is simplified to bounties (assault 40, murder 1000, pickpocket 25) reported by witnesses; guards attack after violent crimes and accept payment of the bounty.

## Character
- No sex-based attribute differences. Race and birthsign analogues ("peoples" and "omens") are original, built on the same ability/power mechanics. Peoples' attributes total 310 like the reference.
- NPC statistics are auto-calculated from people, class and level.
- Faction rank requirements are generated (attributes 30+5r, one favoured skill 10+15r, two more 5+5r, standing 10r) rather than per-faction tables.
- **Acrobatics** is present in the data model but disabled: no function and no natural advancement.
- Athletics has no swimming use (deep water is impassable).

## Economy
- Haggling is a fixed 5/10/20% ask resolved with the reference acceptance formula; Mercantile experience scales with the margin won.
- NPC repair and enchanting prices use value-proportional formulas run through the barter formula.
- Merchants restock every three days.
