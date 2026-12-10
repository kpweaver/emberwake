# Content pack format

Everything setting-specific lives in one folder of JSON files, the *content pack*.
The shipped pack is `content/saltreach/`. The engine (`engine/`) holds rules and
systems only; `engine/db.gd` loads the pack at startup.

This guide describes every file and field, what is safe to change, and what the
engine depends on.

## The one rule for renaming

Every entry has an `id` (used by code, saves and other files to refer to it) and
a `name` (what the player sees).

- **Change `name`, `desc`, `greet`, `topics`, `title`, `offer`, `done`, `intro` and
  `ranks` freely.** Nothing refers to them. This is all a rename needs.
- **Leave `id` values alone** unless you are prepared to update every reference.
  Ids are cross-referenced between files, some are referenced by engine code
  (listed under [Ids the engine depends on](#ids-the-engine-depends-on)), and the
  tests and existing save files use them too.

Example: to rename a people, edit only `name` and `desc` in `races.json`:

```json
{"id": "saltborn", "name": "Saltborn", "desc": "Coast-dwellers and deckhands...", ...}
```

## Before you edit

- `tools/gen_world.py` **regenerates** `npcs.json`, `factions.json`, `towns.json`,
  `dungeons.json`, `quests.json` and `tables.json` from data inside the script.
  Running it overwrites hand edits to those six files. Either make your changes
  in the script, or never run it again.
- Files are strict JSON: double quotes, no trailing commas, no comments.
- After editing, run the tests. A missing id or broken JSON shows up there:

  ```bash
  godot --headless --path . --script tests/run_tests.gd
  ```

- Old saves (`user://save.json`) store ids. Start a new game after changing ids
  or map layout.
- The standalone app has its own copy of the pack baked in. Re-export to see
  changes there; `godot --path .` always uses the files on disk.

## Shared conventions

**Attributes** (fixed by the rules): `str` `int` `wil` `agi` `spd` `end` `per` `luc`.

**Skills** (fixed, defined in `rules/skills.json`): `block` `armorer`
`medium_armor` `heavy_armor` `blunt` `long_blade` `axe` `spear` `athletics`
`enchant` `destruction` `alteration` `illusion` `conjuration` `mysticism`
`restoration` `alchemy` `unarmored` `security` `sneak` `acrobatics` `light_armor`
`short_blade` `marksman` `mercantile` `speechcraft` `hand_to_hand`.
Skill display names live in `rules/skills.json` (`name`).

**Colours** are six-digit hex strings without `#`, e.g. `"ff8040"`.

**Item specs** are an item id with an optional count: `"arrow_iron:30"`.

**Spawn specs** are a creature id, or `"npc:<npc id>"` for an NPC.

**Effect entries** appear in spells, potions, ingredients, scrolls, enchantments,
abilities, on-hit effects and diseases:

```json
{"eff": "fire_damage", "min": 4, "max": 14, "dur": 1, "range": "touch", "area": 0, "arg": ""}
```

| Field | Meaning |
|---|---|
| `eff` | Effect id from `effects.json`. Required. |
| `min`, `max` | Magnitude range. `mag` sets both at once. |
| `dur` | Duration in seconds. Default 1. |
| `range` | `self` (default), `touch` or `target`. |
| `area` | Blast radius in feet. Default 0. |
| `arg` | Extra target: an attribute or skill id (fortify/drain), a creature id (`summon`), or an item id (`bound_weapon`). |

## meta.json

A single object.

| Field | Meaning |
|---|---|
| `title` | Game title on the title screen. |
| `region` | Region name. |
| `intro` | First message of a new game. |
| `start_town` | Town id where the player begins. |
| `start_gold` | Starting gold. |
| `start_items` | Item specs every character starts with. |
| `starter_spells` | One spell id per magic school; given when that school is a major or minor skill. |

The window title and app name are separate: `config/name` in `project.godot`.

## races.json

Playable peoples; also used for NPCs.

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. |
| `attrs` | Base value for all eight attributes. Shipped peoples total 310. |
| `skills` | Skill id → starting bonus. |
| `abilities` | Effect entries applied permanently (resistances, weaknesses). |
| `powers` | Spell ids usable once per day (the spell must have `"power": true`). |

## omens.json

Birth omens chosen at character creation.

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. `desc` is hand-written; keep it in step with the numbers. |
| `abilities` | Permanent effect entries. |
| `powers` | Once-a-day spell ids. |

## classes.json

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity and chargen text. |
| `spec` | `combat`, `magic` or `stealth`. |
| `fav` | Two favoured attribute ids (+10 each). |
| `major`, `minor` | Five skill ids each. |
| `gear` | Starting item specs. |
| `spells` | Optional extra starting spell ids. |

NPCs take a class too, so a class id may be referenced from `npcs.json`.

## items.json

Common to every item: `id`, `name`, `type`, `weight`, `value`. Optional on any
item: `glyph` (one character), `color`, `ench_cap` (enchanting capacity),
`ench` (a built-in enchantment, below), `quest` (`true` = cannot be sold).

| `type` | Extra fields |
|---|---|
| `weapon` | `skill`; `chop`, `slash`, `thrust` as `[min, max]`; `speed`; `reach`; `health` (durability). Optional `two_handed`, `ranged` (bows), `bound` (conjured, vanishes). |
| `ammo` | `dmg` as `[min, max]`. |
| `armor` | `slot`: `cuirass` `helm` `pauldrons` `greaves` `boots` `gauntlets` `shield`; `ar` (armour rating); `health`. Weight decides light/medium/heavy. |
| `clothing` | `slot`: `robe` `ring` `amulet`. |
| `potion` | `effects` (effect entries). |
| `ingredient` | `effects`: up to four entries; alchemy matches ingredients that share an effect. |
| `scroll` | `effects`; consumed on use. |
| `book` | `skill`: reading it once raises that skill by one. |
| `tool` | `tool`: `lockpick`, `probe` or `hammer`; `quality`; `uses`. |
| `apparatus` | `quality` (mortar for alchemy). |
| `soulgem` | `capacity`. |
| `light` | `radius` (bonus sight in the dark). |
| `misc` | Nothing extra. Quest relics are `misc` with `"quest": true`. |
| `gold` | The currency item. Exactly one, id `gold`. |

Built-in enchantment:

```json
"ench": {"mode": "strike", "effects": [ ...effect entries... ], "cost": 5, "max_charge": 100, "points": 10}
```

`mode` is `strike` (on hit), `use` (cast from the item) or `constant` (while worn).

## creatures.json

Creatures use three ratings instead of the 27 skills.

| Field | Meaning |
|---|---|
| `id`, `name`, `glyph`, `color` | Identity and map appearance. |
| `level`, `hp`, `mp`, `fp` | Level and health / magicka / fatigue pools. |
| `combat`, `magic`, `stealth` | Ratings used in place of skills. |
| `dmg` | Natural attack `[min, max]`. |
| `atk_speed` | Attack speed multiplier. |
| `spd` | Speed attribute. |
| `ar` | Natural armour rating. |
| `soul` | Soul value for soul capture. |
| `loot` | Key into `tables.json` → `loot`. |
| `attrs` | Optional attribute overrides. |
| `abilities` | Optional permanent effect entries. |
| `spells` | Optional spell ids it can cast. |
| `onhit`, `onhit_chance` | Optional effect entry applied on a hit, and its percent chance (default 25). |
| `disease` | Optional key into `tables.json` → `diseases`. |
| `undead`, `construct`, `boss` | Optional flags. `undead` matters to turn-undead; `boss` keeps the body from being cleaned up. |
| `sight` | Optional sight range in tiles (default 9). |

## npcs.json

NPC stats are calculated from people, class and level.

| Field | Meaning |
|---|---|
| `id`, `name`, `glyph`, `color` | Identity and appearance. |
| `race`, `cls`, `level` | People id, class id, level. |
| `disp` | Base disposition (0–100). |
| `gold` | Barter gold, refreshed on restock. |
| `gear` | Item specs; equipped automatically. |
| `hostile` | `true` = attacks on sight. |
| `generic` | `true` = an unnamed type that can appear many times ("wrecker"). |
| `boss` | `true` for dungeon bosses. |
| `guard` | `true` = enforces the law and accepts bounty payment. |
| `loot` | Key into `tables.json` → `loot`. |
| `faction` | Faction id the NPC belongs to. |
| `services` | Any of `barter` `training` `spells` `spellmaking` `enchanting` `repair` `rest` `heal` `quests` `join`. |
| `sells` | Key into `tables.json` → `shops` (needs `barter`). |
| `trains` | Skill ids taught (needs `training`). |
| `teaches` | Spell ids sold (needs `spells`). |
| `spells` | Spell ids the NPC casts in combat. |
| `skills` | Optional skill id → exact value overrides. |
| `greet` | Opening line of dialogue. |
| `topics` | Topic → reply text. The topic string is shown as "Ask about …". |

An NPC only appears in the world if a town, dungeon, spawn table or quest places it.

## factions.json

| Field | Meaning |
|---|---|
| `id`, `name`, `desc` | Identity. |
| `skills` | Six favoured skill ids. |
| `attrs` | Two favoured attribute ids. |
| `ranks` | Rank titles, lowest first. Any number. |

Rank requirements are a formula in `engine/social.gd` (`rank_requirements`), not data.

## towns.json

Towns are stamped onto the generated overworld (144 × 90 tiles).

| Field | Meaning |
|---|---|
| `id`, `name` | Identity; `name` labels the map. |
| `x`, `y` | Top-left corner on the overworld. |
| `w`, `h` | Size in tiles. |
| `walled` | Optional: ring the town with a wall. |
| `start` | Optional `[x, y]` inside the town where a new character appears. |
| `buildings` | List of buildings (below). |
| `outdoor` | NPC ids placed at random in the streets. Repeat an id for several copies. |

Each building: `name`, `x`, `y` (relative to the town corner), `w`, `h`, `door`
(`n`, `s`, `e` or `w`), `npcs` (NPC ids placed inside), optional `altar: true`.
Buildings must fit inside the town and should not overlap. Roads between towns
and to dungeons are drawn automatically.

The overworld terrain itself is generated from the seed in `engine/worldgen.gd`;
a pack cannot yet supply a hand-drawn map.

## dungeons.json

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `type` | `cave`, `tomb`, `ruin` or `shrine`. Sets the layout style and the chest table. |
| `x`, `y` | Entrance position on the overworld. |
| `levels` | Number of floors. |
| `table` | Key into `tables.json` → `spawn`. |
| `boss` | Spawn spec placed on the last floor. |
| `relic` | Item id placed in a chest on the last floor. |
| `min_level` | Difficulty hint; scales lock strength. |

## quests.json

| Field | Meaning |
|---|---|
| `id` | Identity. |
| `giver` | NPC id (needs the `quests` service). An NPC offers its quests in file order. |
| `faction`, `rank` | Faction id and minimum rank index required; reward standing goes to this faction. |
| `title`, `offer`, `done` | Journal title, the giver's offer, the giver's thanks. |
| `type` | `kill` (target is an NPC or creature id) or `fetch` (target is an item id, taken on completion). |
| `target` | See `type`. |
| `dungeon` | Dungeon id, shown in the journal as a pointer. |
| `gold`, `rep` | Reward gold and faction standing. |
| `items` | Optional reward item ids. |

## spells.json

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `effects` | Effect entries. |
| `cost` | Optional. If absent, magicka cost is computed from the effects. |
| `power` | `true` = free, always succeeds, once per day. |

The school is taken from the costliest effect.

## effects.json

Magic effect definitions. **Effects are bound to engine behaviour by id**, so
rename them through `name` only and do not add new ids expecting them to work.

| Field | Meaning |
|---|---|
| `id`, `name` | Identity. |
| `school` | Skill id of the governing school. |
| `cost` | Base cost used in spell cost and pricing. |
| `kind` | `tick` (changes a stat each second), `mod` (passive modifier), `special` (custom code). |
| `stat`, `sign` | For `tick`: `hp`, `mp` or `fp`, and `1` or `-1`. |
| `arg` | `attr` or `skill` when the effect needs one named. |
| `no_mag`, `no_dur` | The effect has no magnitude / no duration. |
| `resist` | Resistance that reduces it (`fire`, `frost`, `shock`, `poison`, `magicka`). |
| `harmful` | Hostile effect (shown in red, provokes the target). |
| `mind` | Mind-affecting. |
| `absorb` | Transfers the amount to the caster. |
| `fx` | Colour of the bolt or burst. |

## tables.json

One object with seven tables.

| Table | Shape | Used for |
|---|---|---|
| `loot` | key → list of `[item id, percent chance, min, max]` | Drops; keys are named by `loot` on creatures and NPCs. |
| `chest` | dungeon type → list of the same rows | Chest contents. Needs `cave`, `tomb`, `ruin`, `shrine`. |
| `spawn` | key → list of `[spawn spec, minimum floor]` | Dungeon inhabitants; keys are named by `table` on dungeons. Floor 0 = anywhere. |
| `wild` | biome → list of creature ids | Overworld wildlife. Biomes: `sand`, `swamp`, `grass`, `ash`. |
| `flora` | biome → list of ingredient ids | Plants to pick. Biomes as above, plus `cave`. |
| `shops` | key → list of item specs | Merchant stock; keys are named by `sells` on NPCs. |
| `diseases` | id → `{name, effects}` | Diseases; ids are named by `disease` on creatures. |

## Ids the engine depends on

These are referenced from code. Rename their `name`, keep their `id`.

- **Items:** `gold`, `gold_trinket` (fallback for an unknown item id),
  `writ_of_release` (given to every new character), and the custom-class starting
  gear `iron_dagger`, `iron_shortsword`, `iron_longsword`, `hand_axe`,
  `iron_mace`, `iron_spear`, `shortbow`, `arrow_iron`, `leather_cuirass`.
- **Spells:** `trap_fire`, `trap_frost`, `trap_poison`, `trap_drain`.
- **Effects:** every id in `effects.json`.
- **Dungeon types:** `cave`, `tomb`, `ruin`, `shrine`.
- **Biomes:** `sand`, `swamp`, `grass`, `ash`.
- **Tests:** `tests/run_tests.gd` uses several people, class, omen, item and
  spell ids. If you change those ids the tests need the same change.

## Where the rest lives

- Skill names, governing attributes and use gains: `rules/skills.json`.
- Every numeric rule constant: `rules/constants.json`.
- Formulas: `engine/rules.gd`.
- The pack folder path: `DB.load_pack` in `engine/db.gd`.
- Fixed interface wording (menus, prompts, a few stock NPC lines such as the
  innkeeper's reply): `ui/main.gd` and `engine/social.gd`.
