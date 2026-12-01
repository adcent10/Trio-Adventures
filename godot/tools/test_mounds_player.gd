extends Node

var ok := true

func _ready() -> void:
	_run.call_deferred()

func check(cond: bool, what: String) -> void:
	print("  ", "ok  " if cond else "FAIL", "  ", what)
	if not cond:
		ok = false

func lv() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func wait_scene(name: String) -> bool:
	for i in 160:
		await wait(0.25)
		var sc := lv()
		if sc and sc.scene_file_path.ends_with(name) and sc.get("leader") != null and not Game.changing:
			await wait(1.0)
			return true
	return false

func _run() -> void:
	Game.title_mode = false
	Game.dev_autowin = false
	for f in ["martDone", "trailDone", "ruinsStarted", "villageDone", "campDone"]:
		Game.set_flag(f)
	var total := 0
	for area in (OS.get_environment("AREAS").split(",") if OS.has_environment("AREAS") else ["main", "trail", "village", "mart", "ruins", "pass", "summit", "boolage"]):
		Game.travel("res://%s.tscn" % area, "", "skorn")
		if not await wait_scene("%s.tscn" % area):
			check(false, "%s loaded" % area)
			continue
		var L = lv()
		var rocks: int = L.get_meta("rocks_planted", 0)
		print("%s: %d mounds, %d hill rocks" % [area, L.mounds.size(), rocks])
		check(L.terrain3d != null, "%s has the Terrain3D ground" % area)
		check(rocks > 10, "%s has 3D rocks on the hills" % area)
		total += L.mounds.size()
		if L.mounds.is_empty():
			continue
		var m: Array = L.mounds[0]
		var c: Vector2 = m[0]
		var u = L.leader
		u.global_position = Vector3(c.x, 0.0, c.y)   # dropped at y 0 inside the mound
		await wait(0.6)
		var top: float = L.mound_y(u.global_position)
		check(top > 0.3, "%s mound top is raised (%.2f m)" % [area, top])
		check(absf(u.global_position.y - top) < 0.25, "%s leader stands on the mound (y %.2f)" % [area, u.global_position.y])
		var th: float = L.terrain3d.data.get_height(Vector3(c.x, 0, c.y))
		check(absf(th - float(m[4])) < 0.05, "%s terrain height matches the mound" % area)
		u.global_position = Vector3(c.x + float(m[1]) + 2.0, 0.0, c.y)   # off it again: back on the flat floor
		await wait(0.6)
		check(absf(u.global_position.y) < 0.2, "%s flat again beside the mound" % area)
	check(total >= 8, "mounds across the areas (%d)" % total)
	print("MOUNDS TEST: ALL OK" if ok else "MOUNDS TEST: FAILED")
	get_tree().quit(0 if ok else 1)
