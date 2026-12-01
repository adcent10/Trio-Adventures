# Map + minimap test (Ebain 12/01): loads each area in free roam, opens the M map (Area + World tabs), checks the
# map picture got rendered, and (with xvfb) saves pictures to $SHOT_DIR.
# Headless: godot --headless --path godot --audio-driver Dummy --script res://tools/test_map.gd   → "MAP TEST: ALL OK"
# Pictures: xvfb-run -a -s "-screen 0 1280x720x24" godot --path godot --rendering-method gl_compatibility
#   --rendering-driver opengl3 --resolution 1280x720 --audio-driver Dummy --script res://tools/test_map.gd   (AREAS=village,mart)
extends SceneTree

func _initialize() -> void:
	_start.call_deferred()

func _start() -> void:
	var t: Node = load("res://tools/test_map_player.gd").new()
	t.name = "MapTest"
	root.add_child(t)
