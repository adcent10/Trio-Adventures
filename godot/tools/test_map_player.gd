extends Node

var ok := true
var dir := OS.get_environment("SHOT_DIR") if OS.has_environment("SHOT_DIR") else "user://map_shots"
var headless := DisplayServer.get_name() == "headless"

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
	for i in 200:
		await wait(0.25)
		var sc := lv()
		if sc and sc.scene_file_path.ends_with(name) and sc.get("leader") != null and not Game.changing and (sc.can_resume() or i > 40):   # intro cutscenes (camp, summit): just loaded is fine
			await wait(1.5)
			return true
	return false

func shot(n: String) -> void:
	if headless:
		print("SHOT ", n)
		return
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(dir)
	get_viewport().get_texture().get_image().save_png(dir.path_join(n + ".png"))
	print("SHOT ", n)

func _run() -> void:
	Game.title_mode = false
	Game.dev_autowin = false
	for f in ["campDone", "trailDone", "villageOpen", "villageDone", "martDone", "ruinsStarted", "giantDone"]:
		Game.set_flag(f)
	for k in ["camp", "trail", "village", "mart", "ruins", "pass"]:
		if not Game.visited.has(k): Game.visited.append(k)
	var areas: Array = OS.get_environment("AREAS").split(",") if OS.has_environment("AREAS") else ["main", "trail", "village", "mart", "ruins", "pass", "summit"]
	for area in areas:
		Game.travel("res://%s.tscn" % area, "", "skorn")
		if not await wait_scene("%s.tscn" % area):
			check(false, "%s loaded" % area)
			continue
		var L = lv()
		# walk the leader around a bit so some fog clears
		await wait(0.5)
		if OS.has_environment("VIEWS"):   # look around the area: 4 directions where you arrive, then wide shots from the middle
			for spot in ["start", "middle"]:
				if spot == "middle":
					var c: Vector2 = L.map_rect().get_center()
					L.leader.global_position = Vector3(c.x, L.leader.global_position.y + 0.5, c.y)
					await wait(1.0)
				for k in 4:
					L.yaw = k * PI / 2.0
					L.zoom = 8.0 if spot == "start" else 16.0
					await wait(0.8)
					await shot("%s_view_%s_%d" % [area, spot, k])
			L.zoom = 8.0
		await shot("%s_minimap" % area)
		if not headless:
			for i in 30:
				if MapArt.has(L.area_key()): break
				await wait(0.3)
			check(MapArt.has(L.area_key()), "%s map picture rendered" % area)
			if MapArt.has(L.area_key()):
				DirAccess.make_dir_recursive_absolute(dir)
				MapArt.get_art(L.area_key()).get_image().save_png(dir.path_join("%s_art_raw.png" % area))
			await wait(0.4)
			await shot("%s_minimap2" % area)
		var m := MapUI.open(L.hud, L)
		await wait(1.2)
		await shot("%s_map_area" % area)
		if OS.has_environment("EXPLORE_ALL"):   # pretend every cell is walked: the fully painted look
			var a: PackedByteArray = L.seen_cells()
			for i in a.size(): a[i] = 1
			Game.map_seen[L.area_key()] = a
			m.fog_tex = Minimap.fog_texture(L, m.fog_tex)
			MapArt.setup_material(m.area_mat, L, m.fog_tex)
			await wait(0.6)
			await shot("%s_map_explored" % area)
		if area == areas[0]:
			m._set_tab("world")
			await wait(0.6)
			await shot("world_map")
			m._set_tab("area")
			m._zoom_at(m.box.size * 0.5, 2.5)
			await wait(0.8)
			await shot("%s_map_zoom" % area)
		m.close()
		await wait(0.3)
		check(MenuUI.stack.is_empty(), "%s map closed cleanly" % area)
	if OS.has_environment("UI_SHOTS"):   # the other reworked screens (12/01 UI polish)
		var L = lv()
		var a := AchievementsUI.open(L.hud)
		await wait(0.8)
		await shot("ui_achievements")
		a._input(_key(KEY_DOWN)); a._input(_key(KEY_DOWN))
		await wait(0.4)
		await shot("ui_achievements_2")
		a.close()
		await wait(0.4)
		check(MenuUI.stack.is_empty(), "achievements closed cleanly")
		var v := VoiceLinesUI.open(L.hud)
		await wait(0.8)
		await shot("ui_voice_lines")
		v._close()
		await wait(0.4)
		check(MenuUI.stack.is_empty(), "voice lines closed cleanly")
		L.open_party_menu()
		await wait(0.9)
		await shot("ui_inventory")
		for c in L.hud.get_children():
			if c is InventoryUI: c.close()
		await wait(0.5)
		ShopUI.open_shop(L)
		await wait(0.9)
		await shot("ui_shop")
	print("MAP TEST: ALL OK" if ok else "MAP TEST: FAILED")
	get_tree().quit(0 if ok else 1)

func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e
