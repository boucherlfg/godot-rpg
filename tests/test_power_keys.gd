extends "res://tests/test_base.gd"
## The cheat (F8) unlocks every power; the shortcuts (E for Sight, G for Creation) work for the powers that are unlocked.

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
	check(not main.player.exploring and main.player.armed_power == "", "locked powers have no shortcuts")
	main._unhandled_input(_key(KEY_L))
	check(main.player.armed_power == "", "(L neither)")

	# The cheat.
	main._unhandled_input(_key(KEY_F8))
	for power in main.SHARD_POWERS:
		check(main.player.powers.has(power), "the cheat gives the power of %s" % power)
	check(main.speed_panel.visible and main.explore_btn.visible and main.creation_btn.visible, "and shows every button")

	# Time has no shortcut: it is always on, and its buttons are always there.
	main._unhandled_input(_key(KEY_SPACE))
	main._unhandled_input(_key(KEY_F))
	check(is_equal_approx(Engine.time_scale, 1.0), "time has no keys: Space and F do nothing")

	# Sight and Creation.
	main._unhandled_input(_key(KEY_E))
	check(main.player.exploring, "E turns explore mode on")
	main._unhandled_input(_key(KEY_E))
	check(not main.player.exploring, "and off")
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "creation", "G arms Creation")
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "", "and puts it away")

	main._unhandled_input(_key(KEY_L))
	check(main.player.armed_power == "life", "L arms Life")
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "creation", "G arms Creation instead (one at a time)")
	main._unhandled_input(_key(KEY_L))
	check(main.player.armed_power == "life", "and L swaps back")
	main._unhandled_input(_key(KEY_L))
	check(main.player.armed_power == "", "L again puts it away")

	# Not while dead.
	main.player.dead = true
	main._unhandled_input(_key(KEY_G))
	check(main.player.armed_power == "", "no shortcuts while dead")
	main.player.dead = false
