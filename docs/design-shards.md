# Design note: the fallen god and the shards (first slice built)

## Premise
The player used to be a god. They created this world, found it so interesting that they chose to become one of its
inhabitants, and in doing so lost all their godly powers. Shards of those powers lie scattered across the world. Their
magic made rocks move, and the rocks now guard the shards.

## Direction
Shards give some power back to the player. The more shards collected, the more powers, and the more the game should feel
like a god sim (survival sandbox at the start, god sim at the end).

## What already fits
- The shrine and respawning: a leftover of the player's divine nature (a mortal who can't really die).
- The spawn light effect: a god taking form.
- Villagers and goblins: the world the player created (feeding, helping, relations).
- Boulders (an existing obstacle and resource) and gems (rare drop) as the guardians and the shard material.

## Draft power ladder (to be confirmed)
| Shards | Power | Notes |
|---|---|---|
| 0 | Mortal: axe, pickaxe, crafting | Today's game |
| 1 | Time: freeze and fast-forward buttons | Already exist, become a reward |
| 2 | Sight: explore mode (magnifier) | Already exists, becomes a reward |
| 3 | Creation (with Growth): grow things, or place props (built, see below) | Builds on the growth stages |
| 4 | Bless: heal or calm a villager/goblin, raise their relation | Builds on feeding and relations |
| 5 | Summon: place a house, tent, farm or chest for free, or call weather/animals | Building the world (Life, see below, covers calling creatures) |
| 6+ | Smite or reshape: strike enemies, move or remove boulders | Most god-like |

Idea: later powers cost "divine energy" that refills slowly and faster as villages grow, so population matters.
Idea: NPCs react to powers (praying when blessed) and could treat shards as sacred or dangerous.

## Open questions
1. Is the ladder right (powers and order)?
2. Cost or cooldown per power, or free to use?
3. Shard placement: fixed or random per game? Does collecting require fighting the rocks, or only digging through them?
4. How do the rocks guard a shard: ordinary-looking boulders that wake up near the player, a new dormant enemy, or a ring of boulders broken with the pickaxe?
5. Is there an ending (gather all shards, or choose to stay mortal), or open-ended progression?

## Creation (built, it merged with Growth)
Third shard, the **Shard of Creation**, placed like the others (far from the shrine, golems around it). Taking it shows a
Creation button (key **G**) left of the Life button. Click it to arm the power (Esc or click again to put it away); a list opens
at the top right. Nothing chosen (the first row, "Grow"): right-click anything immature (a sprout, young tree, stump, young
bush, young wild plant or crop) and it is fully grown one second later, with a vfx. A prop chosen (wild plant, bush, berry
bush, grave, tree, boulder, smallest first): right-click a legal spot (right terrain for the prop, room around it) and the
prop appears after its time (1 s for plants and bushes, 1.5 s for a grave, 2 s for a tree or boulder), finished: a mature tree,
a ripe plant, a berry bush. Range: anywhere visible. One cast at a time; the time is the only cost. Targets implement
`can_grow()` and `grow_now()`. Tests: `tests/test_creation_power.gd`.

## Life (built)
Fourth shard, the **Shard of Life**. Its button (key **L**) shows a list of creatures at the top right: rabbit, skeleton,
goblin, wolf, villager, treant, golem (smallest first). Choose one (click, or the wheel over the list), then right-click
land anywhere in view. The cast takes a time by size (rabbit 1 s, skeleton and goblin 1.5, wolf and villager 2, treant and
golem 3) with a pink vfx, one cast at a time. Where they join: rabbits and wolves the nearest burrow or den (seen or not,
without using up its own limit); villagers and goblins the nearest village of their kind in view, else a new village;
treants, skeletons and golems have no grave, shard or tree, so they guard the spot where they appeared. The world's own
limits do not apply; the player's do: alive spawns of one kind are capped (rabbit 30, skeleton 15, goblin 15, wolf 15,
villager 15, treant 10, golem 8) and 100 in all; over a limit the oldest one fades away (no drops). Spawns that die free their
slot. Tests: `tests/test_life_power.gd`.

## Druids and treants
10% of the new villages (founded by a scout party) have a druid among their founders (and 10% a necromancer). A druid is a
loner, like a necromancer. It roams, and casts the grow side of Creation with a 10 +- 2 s cooldown (one second per cast, with the
vfx): it always grows what is ungrown first (sprouts, young trees, stumps, young bushes and plants, crops) and only when
nothing is left in sight does it use the power on a mature tree, which wakes up as a **treant** (`treant.gd`, the skeleton
brain): it walks around where the tree stood and goes for whoever is chopping trees near it (the player, villagers and
goblins). A treant drops what a tree drops; at most 30 treants. Tests: `tests/test_druid.gd`.

## Shortcuts and the cheat
The powers that are activated have a key once unlocked: **E** explore mode (Sight), **G** arms Creation and **L** arms Life (again, or Esc: put
it away; one power is armed at a time). The keys are drawn in the corner of the buttons. Time is always active (its buttons are just there, no key).
Cheat: **F8** unlocks every power at once. Handled in `main.gd` (`_power_key`); tests: `tests/test_power_keys.gd`.
New activated powers should get a key and an entry there.

## First slice (built)
Two shards, **Time** (unlocks the freeze / play / fast-forward buttons) and **Sight** (unlocks explore mode). They lie
1800-3000 px from the shrine, at least 1500 px from each other and from the starting villages, in a cleared patch, each
guarded by 3 **golems** (`golem.gd`: the skeleton brain, with the shard as their "grave"; 8 HP; they drop exactly what a
boulder drops; they crumble when their shard is taken). Right-click a shard to take it (`shard.gd`, `player.powers`).
Powers are kept when the player dies. Tests: `tests/test_shards.gd`.

Still open for the first slice: the ladder above has Time first and Sight second, but the player can take them in any
order; no energy cost yet; NPCs just flee from golems. A missing golem is replaced after 60-120 s while its shard is still there.

# To-do
- [ ] Decide the open questions above
- [x] Shard prop and placement far from the spawn (Time, Sight)
- [x] Guardian rocks behaviour (golems)
- [x] Gate the freeze/fast-forward and explore buttons behind shards
- [x] Creation (third shard; Growth merged into it: grow immature things, or place props from a list)
- [ ] More shards for the later powers (Bless, Summon, Smite)
- [ ] Targeted powers (growth, bless, summon, smite) and the energy resource, if kept
