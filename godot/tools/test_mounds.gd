# Rocks + mounds test (Ebain 12/01): every Terrain3D area gets 3D rocks on the hills and a few gentle walkable
# mounds where nothing stands; a unit dropped at y 0 on a mound ends up standing on top of it.
# Run: godot --headless --path godot --audio-driver Dummy --script res://tools/test_mounds.gd  → "MOUNDS TEST: ALL OK"
extends SceneTree

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	var t: Node = load("res://tools/test_mounds_player.gd").new()
	t.name = "MoundsTest"
	root.add_child(t)
