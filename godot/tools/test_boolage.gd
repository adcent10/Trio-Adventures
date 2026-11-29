# Boolage Mode test (Ebain 11/28): start from a finished-F80 run, the spot, drive to the village and back, no fights,
# no saves, closed areas bounce you back to the spot, the car stereo keeps playing between areas.
# Run: godot --headless --path godot --audio-driver Dummy --script res://tools/test_boolage.gd  → "BOOLAGE TEST: ALL OK"
extends SceneTree

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	var t: Node = load("res://tools/test_boolage_player.gd").new()
	t.name = "BoolageTest"
	root.add_child(t)
