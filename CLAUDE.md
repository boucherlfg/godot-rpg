# Retespege (Godot 4.5.1, GDScript)

A survival / village sandbox. Pushing to `main` runs the "Build and deploy" workflow (tests, Web export, GitHub Pages).

## Overview
A one-page summary of the whole game is in [docs/design-overview.md](docs/design-overview.md); keep it up to date when a
feature is added or changed.

## Planned direction
The theme and the next big feature are described in [docs/design-shards.md](docs/design-shards.md): the player is a fallen
god, shards of their powers are scattered in the world and guarded by living rocks, and collecting shards gives powers back
(a god-sim progression). The first slice (shards of Time and Sight, guarded by golems) is built; the rest is not: read that note before working on anything related (powers, shards, boulders
as guardians, unlocking the time/explore buttons), and keep its open questions and to-do list up to date.

## Workflow (follow it for every change)
1. **Add tests for every new feature** (and for bug fixes where practical): a `tests/test_*.gd` extending
   `tests/test_base.gd`. Run `GODOT=/path/to/godot tests/run.sh` and make sure everything passes before pushing.
2. **Update the existing tests when a feature changes.** If you change how something already in the game behaves
   (a rule, a number, a cost, an input), find the tests that cover it and change them to match the new behaviour in the
   same commit, so the suite always describes the game as it is. Never skip, delete or loosen a test just to make it
   pass: a failing test after a change means either the code or the test is out of date, so work out which.
3. **Push to `main` when you are done**, without asking (also push the session's development branch if one is assigned).
   Pushing to `main` deploys the game.
4. **Check the workflow in parallel**: after pushing, watch the "Build and deploy" run (`gh run list --limit 1`, or
   `gh run view <id>`) in the background, for example with a Bash call using `run_in_background` or a Monitor until-loop,
   while you carry on with the next task or reply. Do not block on it. If it fails (tests included), read the failing
   step's log, fix it and push again; report the final result to the user.

## Tests
`tests/run.sh` runs the headless tests in `tests/` (they also run in the deploy workflow, before the export, and a
failing test blocks the deploy).

## Code notes
- Strict inference: `:=` from a Variant fails, use explicit types. Items, props and recipes are data (`data/**/*.tres`, ids listed in `data/data.gd` for recipes).
- NPC AI is one script, `villager.gd`, for villagers and goblins (`species`, `village` = village id). Reservations
  limit how many NPCs work on a task (`LIMITS`).
- Anything that differs by species lives in `data/props/<species>.tres` (`PropData.species` enum plus its fields: homes, costs,
  look, bone item, what it provokes...) and bones carry `ItemData.species`. Add a field there rather than an `if species == ...`.
- Procedural placement rule: dens, shards and villages (starting ones and those founded by scouts) stay at least
  `SPAWN_SAFE_DIST` (main.gd) from the player's spawn point. Keep it when adding new generated things of that kind.
- Terrain (`terrain.gd`, drawn by `terrain_view.gd`): grass, dirt, gravel, sand, water, from multi-octave Perlin noise shaped as an
  island group. Placement rules live in `Terrain.RULES` (things that grow: grass/dirt; burrows: grass/dirt; dens: dirt/gravel;
  boulders: gravel/dirt; everything else: anything but water). New generated things must check `Terrain.allows(rule, p)`, and
  anything that moves must go through `Terrain.step(from, to)` (nothing walks on water). Targets on another island are out
  of reach (`Terrain.region_at`).
- UI is built in code under a CanvasLayer in `main.gd`; the HUD pieces live in `hud_group`.
