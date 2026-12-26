# Retespege (Godot 4.5.1, GDScript)

A survival / village sandbox. Pushing to `main` runs the "Build and deploy" workflow (tests, Web export, GitHub Pages).

## Planned direction
The theme and the next big feature are described in [docs/design-shards.md](docs/design-shards.md): the player is a fallen
god, shards of their powers are scattered in the world and guarded by living rocks, and collecting shards gives powers back
(a god-sim progression). It is **not started**: read that note before working on anything related (powers, shards, boulders
as guardians, unlocking the time/explore buttons), and keep its open questions and to-do list up to date.

## Tests
`GODOT=/path/to/godot tests/run.sh` runs the headless tests in `tests/` (they also run in the deploy workflow). Add a
`tests/test_*.gd` extending `tests/test_base.gd` for new behaviour.

## Code notes
- Strict inference: `:=` from a Variant fails, use explicit types. Items, props and recipes are data (`data/**/*.tres`, ids listed in `data/data.gd` for recipes).
- NPC AI is one script, `villager.gd`, for villagers and goblins (`faction` = species, `village` = village id). Reservations
  limit how many NPCs work on a task (`LIMITS`).
- UI is built in code under a CanvasLayer in `main.gd`; the HUD pieces live in `hud_group`.
