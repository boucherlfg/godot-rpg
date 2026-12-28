extends "res://tests/test_base.gd"
## The cheat (F8) unlocks every power; the shortcuts work for the powers that are unlocked.

func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.pressed = true
	e.keycode = code
	return e


func run() -> void:
	main.player.dead = false
	main.hud_group.visible = true
	# Locked: the shortcuts do nothing.
	main._unhandled_input(_key(KEY_E))
	main._unhandled_input(_key(KEY_G))
	main._unhandled_input(_key(KEY_SPACE))
	main._unhandled_input(_key(KEY_F))
	check(not main.player.exploring and main.player.armed_power == "" and is_equal_approx(Engine.time_scale, 1.0), "locked powers have no shortcuts")

	# The cheat.
	main._unhandled_input(_key(KEY_F8))
	for power in main.SHARD_POWERS:
		check(main.player.powers.has(power), "the cheat gives the power of %s" % power)
	check(main.speed_panel.visible and main.explore_btn.visible and main.growth_btn.visible, "and shows every button")

	# Time.
	main._unhandled_input(_key(KEY_SPACE))
	check(is_zero_approx(Engine.time_scale), "Space freezes time")
	main._unhandled_input(_key(KEY_SPACE))
	check(is_equal_approx(Engine.time_scale, 1.0), "Space again lets it run")
	main._unhandled_input(_key(KEY_F))
	check(is_equal_approx(Engine.time_scale, 3.0), "F fast forwards")
	main._unhandled_input(_key(KEY_F))
	check(is_equal_approx(Engine.time_scale, 1.0), "F again goes back to normal speed")
	main._unhandled_input(_key(KEY_SPACE))
	main._unhandled_input(_key(KEY_F))
	check(is_equal_approx(Engine.time_scale, 3.0), "F works from a freeze too")
	Engine.time_scale = 1.0

	# Sight and Growth.
	main._unhandled_input(_key(KEY_E))
	check(main.player.exploring, "E turns explore mode on")
	main._unhandled_input(_key(KEY_E))
	check(not main.player.exploring, "and off")
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "growth", "G arms Growth")
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "", "and puts it away")

	# Not while dead.
	main.player.dead = true
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "", "no shortcuts while dead")
	main.player.dead = false
