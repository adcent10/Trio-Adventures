extends SceneTree
# Summit rebuild check (12/01): the sculpted terrain is exactly 0 everywhere you walk, and the shape is what the plan
# says (walls grow with the climb, the peak falls away, the vista ledge). Headless:
#   godot --headless --path godot --audio-driver Dummy --script res://tools/check_summit_floor.gd  → "SUMMIT FLOOR: ALL OK"
var lv = null
var frame := 0

func _initialize() -> void:
	change_scene_to_file("res://summit.tscn")

func _process(_d: float) -> bool:
	frame += 1
	if lv == null:
		if current_scene and current_scene.has_method("area_key") and current_scene.get("terrain3d") != null:
			lv = current_scene
		elif frame > 600:
			print("SUMMIT FLOOR: FAIL no terrain"); quit(1)
		return false
	var t = lv.terrain3d
	var bad := 0
	var worst := 0.0
	var b: Rect2 = lv.bounds
	for iz in range(int(b.position.y) - 1, int(b.end.y) + 2):
		for ix in range(int(b.position.x) - 1, int(b.end.x) + 2):
			var y: float = t.data.get_height(Vector3(ix, 0, iz))
			if absf(y) > 0.01:
				bad += 1
				worst = maxf(worst, absf(y))
	var fails := []
	if bad > 0:
		fails.append("floor not 0 at %d points (worst %.2f)" % [bad, worst])
	var wall_lo: float = t.data.get_height(Vector3(-24, 0, 50))
	var wall_hi: float = t.data.get_height(Vector3(-24, 0, -36))
	var behind: float = t.data.get_height(Vector3(0, 0, -112))
	var side: float = t.data.get_height(Vector3(40, 0, -66))
	var ledge: float = t.data.get_height(Vector3(21, 0, 6))
	var east: float = t.data.get_height(Vector3(50, 0, 6))
	var east_wall: float = t.data.get_height(Vector3(20, 0, 26))
	print("SUMMIT SHAPE wall@z50=%.1f wall@z-36=%.1f behind_tower=%.1f beside_peak=%.1f vista_ledge=%.1f vista_out=%.1f east_wall@z26=%.1f" % [wall_lo, wall_hi, behind, side, ledge, east, east_wall])
	if not (wall_lo > 3.0 and wall_lo < 12.0): fails.append("low walls")
	if wall_hi < 25.0: fails.append("tall walls")
	if behind > -30.0 or side > -30.0: fails.append("peak doesn't fall away")
	if ledge > 3.0 or east > -10.0: fails.append("vista")
	if east_wall < 4.0: fails.append("east wall")
	print("SUMMIT FLOOR: ", "ALL OK" if fails.is_empty() else "FAIL " + ", ".join(fails))
	quit(0 if fails.is_empty() else 1)
	return false
