extends SceneTree
## Base for the headless tests: override run(), call check(cond, label). Exit code is 1 when a check failed.
## Run one with:  godot --headless --path . --script tests/test_xxx.gd   (or all with tests/run.sh)

const Data := preload("res://data/data.gd")

var main: Node
var failed := 0
var _frame := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 3: # let the world finish setting up
		paused = false
		_go()
	return false


func _go() -> void: # separate coroutine: awaiting inside _process would make it return truthy and quit the tree
	await run()
	print("%s: %s" % [get_script().resource_path.get_file(), "OK" if failed == 0 else "%d FAILED" % failed])
	quit(1 if failed > 0 else 0)


func run() -> void:
	pass


func check(cond: bool, label: String) -> void:
	if not cond:
		failed += 1
		print("  FAIL: ", label)
