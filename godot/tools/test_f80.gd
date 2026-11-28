# F80 test (Ebain 11/28, Charis's questline): the ride to the ruins, driving between areas, the car waiting outside
# areas you can't drive in, Pull Up in a fight, Charis's slot swap at Rat Hawk.
# Run: godot --headless --path godot --audio-driver Dummy --script res://tools/test_f80.gd  → "F80 TEST: ALL OK"
# (A --script file can't name game classes, so the checks live in test_f80_player.gd, loaded once the game is up.)
extends SceneTree

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	var t: Node = load("res://tools/test_f80_player.gd").new()
	t.name = "F80Test"
	root.add_child(t)
