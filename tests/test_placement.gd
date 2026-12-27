extends "res://tests/test_base.gd"
## Procedural placement: dens, shards and villages stay away from the player's spawn point.

func run() -> void:
	var spawn: Vector2 = main.player.spawn_point
	var safe: float = main.SPAWN_SAFE_DIST
	var dens := get_nodes_in_group("dens")
	check(dens.size() > 0, "there are dens")
	for d in dens:
		check(d.position.distance_to(spawn) >= safe, "a den is %d px from the spawn point (needs %d)" % [d.position.distance_to(spawn), safe])
	for s in get_nodes_in_group("shards"):
		check(s.position.distance_to(spawn) >= safe, "the %s shard is far from the spawn point" % s.power)
	for f in get_nodes_in_group("folk"):
		check(f.position.distance_to(spawn) >= safe - 100.0, "a starting villager or goblin is far from the spawn point") # (they stand within ~70 px of their village's centre)
	for i in 300:
		var p: Vector2 = main._scout_point()
		if p.distance_to(spawn) < safe:
			check(false, "a scout waypoint landed %d px from the spawn point" % p.distance_to(spawn))
			break
