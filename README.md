# Emberwake

A traditional ASCII roguelike built with Godot 4 and typed GDScript, set in an
original region called the Saltreach.

- Eight attributes and 27 skills that improve through use; no experience for kills.
- Integer-tick time: weapon speed, movement and spell durations all run on one clock.
- Melee, archery, spellcasting, alchemy, enchanting, spellmaking, stealth, barter and persuasion.
- A seeded overworld with settlements, factions, quests and procedural dungeons.
- Permadeath, with save and resume.

## Running

Requires Godot 4.6 or later.

```bash
godot --path .
```

## Tests

```bash
godot --headless --path . --script tests/run_tests.gd
```

## Layout

- `rules/` — tunable constants and skill definitions.
- `engine/` — the simulation, with no UI dependencies.
- `content/saltreach/` — the content pack (JSON). See `PACK_FORMAT.md`.
- `ui/` — the character-cell interface.
- `tests/` — headless tests.

`ADAPTATIONS.md` lists the simplifications made for a turn-based grid.
