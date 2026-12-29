# Retespege: one-page design overview

*A Godot 4.5.1 web game, deployed to GitHub Pages. Status: playable sandbox with a god-sim power progression.*

## Premise
You were a god. You made this world, found it so interesting that you became one of its inhabitants, and lost your powers.
Shards of them lie scattered across the island, guarded by living rocks. Taking a shard gives a power back: the game goes
from survival sandbox (axe, pickaxe, chests) towards a god sim (time, sight, creation, life). Details: `design-shards.md`.

## The world
- **Island group**, 400 x 400 tiles (25,600 px), made from multi-octave Perlin noise: sea around the edges, beaches, then
  grass, dirt and gravel peaks inland. Five terrains: grass, dirt, gravel, sand, water.
- **Placement rules:** things that grow (trees, bushes, plants, crops) go on grass or dirt; boulders on gravel or dirt;
  burrows on grass or dirt; dens on dirt or gravel; everything else anywhere but water. Nothing walks on water; paths go
  round it (A*); targets on another island are out of reach.
- **Props:** about 4,500 trees, 900 boulders, 600 wild plants, 1,200 bushes, 200 burrows, 80 dens. Trees, bushes and plants
  grow in stages; dens and burrows spawn wolves and rabbits.
- Villages, dens and shards stay at least 1,000 px from the player's spawn (the shrine).

## The player
- 10-slot inventory (drag and drop), crafting (axe, pickaxe, sword, chest, flint, branches), right-click to pick up, eat,
  plant, fight (sword: 4 hits a swing), feed animals and villagers (heals them), help build.
- Own **chests**: craft, place, open by standing next to them, drag items in, right-click to take apart.
- Dying wakes you at the shrine and calms every grudge.
- **Touch screens:** tap to walk; hold a finger still for half a second (a ring fills) to do what a right click does: interact,
  attack, pick up, eat, open, cast the armed power. Dragging cancels it.

## People: villagers and goblins
- One AI for both (data-driven per species): gather, hunt, forage, build homes (4 people each), chests and (villagers)
  farms, plant crops, eat, pick up everything. A reservation system caps how many work on one target.
- **Goblins** are squishier (4 HP vs 6) and grow faster (move-in 0.5 vs 1.0) but build tents and don't farm.
- **Scouting and war:** at 10 people a village sends 5 scouts to a random spot; they attack villages they meet; survivors
  found a new village after 120 s. An attacked village turns on all of the attacker's village for a while; relations decay.
- **Relations with you** (and with wolves and skeletons) are one system: attacks lower it, hostility fades; feeding and
  helping build raise it above neutral.
- **Roles from a founding party:** 10% a *necromancer* (loner, hooded purple cape, frail; turns human bones into graves),
  10% a *druid* (loner, skins and antler helm; casts the grow side of Creation every 10 +- 2 s, grows ungrown things first, otherwise wakes a
  mature tree as a *treant* that guards trees from choppers).

## Wildlife and the dead
- **Rabbits** (flee only when attacked) and **wolves** (hunt, many; fight back, heal when fed) come from burrows and dens.
- **Bones** exist per species and crumble after a minute. **Graves** (grid, max 6 per area) raise one skeleton each;
  villages that suffer skeleton attacks wreck their graves.

## The shards and powers
Four shards (Time, Sight, Creation, Life), each guarded by 3 golems (skeleton brain, drop boulder loot, respawn 60-120 s while the shard is there).

| Power | Shard | How it works |
|---|---|---|
| Time | Time | Freeze / play / fast-forward buttons (always active once unlocked) |
| Sight | Sight | Explore mode: drag to pan, wheel to zoom (key **E**) |
| Creation | Creation | Arm (**G**): with nothing chosen, right-click anything immature and it is fully grown 1 s later; or choose a prop (plant, bush, berry bush, grave, tree, boulder) and right-click a legal spot to place it (1-2 s). Growth merged into this |
| Life | Life | Arm (**L**), pick a creature from a list, right-click land; cast time by size (1-3 s); creatures join the nearest burrow/den/village or guard their spot; per-kind limits and 100 total, the oldest fades |

Cheat: **F8** unlocks every power.

## Technical notes
- Data-driven: items, props and recipes are `.tres`; everything species-specific lives in `data/props/<species>.tres`.
- 21 headless test files in `tests/` run on every push, before the export; a failing test blocks the deploy.
- Browser performance: terrain drawn in baked 16x16-tile blocks, growth timers ticked a few times a second, scans test
  distance first. FPS readout (with draw calls and nodes) at the top left.

## Open questions and next steps
- More powers on the ladder: **Bless** (heal or calm villagers), **Smite / reshape** (strike enemies, move boulders).
- Balance: goblins vs villagers (villagers can still be wiped out), 160 wolves around late game, treants vs woodcutters.
- Late-game browser frame rate with many creatures.
