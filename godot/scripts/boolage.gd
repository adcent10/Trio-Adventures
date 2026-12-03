# Boolage Mode (Ebain 11/28): the chill sandbox. A title-screen button, unlocked once any run has finished Charis's
# F80 questline. You start at "the spot": a cozy campfire clearing at night (fire + crickets ASMR, string lights,
# fireflies, a couch, the trio hanging out) with a TV (12/02: the same CaveTV as the casino: every channel, remote, guide; story cutscenes are in Library → Videos), and the
# F80 parked by the road. Drive it anywhere in Chudmoor you've opened up (the car stereo has every song you've heard).
#
# Rules while Game.boolage is on: no fights (Level.fight returns "fled", patrols don't spawn), no saves, no playtime,
# talking to people is up to you. Areas you haven't opened in a real run send you back to the spot (Game.goto).
# The world state is your furthest F80-done run (user://boolage_base.sav, written by Game.save_game; old saves found
# by scanning the slots). Leave from the pause menu.
#
# Test: `BOOLAGE_TOUR=1` with `res://boolage.tscn -- --shots` (xvfb for pictures, --headless for logic) → "BOOLAGE TOUR: ALL OK".
extends Level
class_name Boolage

const SCENE := "res://boolage.tscn"
const BASE_PATH := "user://boolage_base.sav"
const FIRE_POS := Vector3.ZERO
const TV_POS := Vector3(5.6, 0, -1.2)       # facing west, at the couch
const COUCH_POS := Vector3(2.4, 0, -1.2)
const CAR_POS := Vector3(-6.5, 0, 6.0)
const CAR_YAW := 0.5
const SIGN_POS := Vector3(-2.6, 0, 9.5)
const BOOMBOX_POS := Vector3(-2.9, 0, -2.2)
var course: BoolageCourse

# The TV's videos: VideoCatalog (scenes + Cave TV episodes, 11/30)

# ================================================================ statics (title, Game, other areas)
static func _save_with_f80() -> Dictionary:   # the newest save slot whose run finished the F80 questline
	var best := {}
	for s in Game.SLOTS:
		var d := Game.read_save(s)
		if d.is_empty():
			continue
		var st: Dictionary = d.get("state", {})
		if st.get("flags", {}).get("f80Done", false) and (best.is_empty() or float(d["time"]) > float(best["time"])):
			best = d
	return best

static func base_state() -> Dictionary:
	if FileAccess.file_exists(BASE_PATH):
		var f := FileAccess.open(BASE_PATH, FileAccess.READ)
		if f:
			var d = f.get_var()
			if d is Dictionary and d.get("flags", {}).get("f80Done", false):
				return d
	var sv := _save_with_f80()
	return sv.get("state", {}) if not sv.is_empty() else {}

static func unlocked() -> bool:
	return not base_state().is_empty()

static func remember(state: Dictionary) -> void:   # Game.save_game: keep the furthest F80-done run around
	if not state.get("flags", {}).get("f80Done", false):
		return
	var f := FileAccess.open(BASE_PATH, FileAccess.WRITE)
	if f:
		f.store_var(state)

static func enter_mode() -> void:
	var st := base_state()
	if st.is_empty():
		return
	Game.title_mode = false
	Game.apply_state(st)
	Game.boolage = true
	Game.achieve("just_booling")   # Ebain 11/29
	Game.heal_all()
	Game.forehead = ""
	Game.flags["inCar"] = false
	Game.flags["car_area"] = "boolage"
	Game.flags["car_pos"] = CAR_POS
	Game.flags["car_yaw"] = CAR_YAW
	Game.flags.erase("f80RideArrive")
	Game.area_snapshot = {}
	Game.pending_resume = {}
	Game.goto(SCENE)

static func leave() -> void:
	Game.boolage = false
	Game.title_mode = true
	Game.goto("res://title.tscn")

# areas Boolage Mode can go to: the spot, the title, and every area whose free roam your run opened (MapUI.FAST)
static func can_go(path: String) -> bool:
	if path == SCENE or path == "res://title.tscn":
		return true
	for k in MapUI.FAST:
		if MapUI.FAST[k][0] == path:
			return Game.flag(MapUI.FAST[k][1])
	return false

static func open_areas() -> Array:   # [[key, name, scene, arrive-from]]
	var names := { "camp": "The Camp", "trail": "Goblin Woods Trail", "village": "Goblin Village", "mart": "The Metocy Mart", "ruins": "The Old Ruins", "pass": "Giant's Pass" }
	var out := []
	for k in ["camp", "trail", "village", "mart", "ruins", "pass"]:
		if MapUI.FAST.has(k) and Game.flag(MapUI.FAST[k][1]):
			out.append([k, names[k], MapUI.FAST[k][0], MapUI.FAST[k][2]])
	return out

# ---- videos you've seen (for the TV): marked live by VideoCutscene / the fight strike / the love clip,
# and for runs from before this existed, read off the save slots' flags
static func mark_seen(path: String) -> void:
	var id := path.get_file().get_basename()
	if id == "" or Game.progress.has("video_" + id):
		return
	Game.progress["video_" + id] = true
	var cf := ConfigFile.new()
	for k in Game.progress:
		cf.set_value("found", k, true)
	cf.save(Game.PROGRESS_PATH)

static func seen_videos() -> Array:   # [[path, title]]: every video you've seen, story scenes + TV episodes (VideoCatalog, 11/30)
	return VideoCatalog.seen_list().map(func(v): return [v["path"], v["title"]])

# ================================================================ the spot
var fire_light: OmniLight3D
var flames: CPUParticles3D
var embers: CPUParticles3D
var noise := FastNoiseLite.new()
var amb: Ambience
var tv_light: OmniLight3D
var tv_glow: MeshInstance3D
var bulbs: Array = []          # [material, phase]
var boombox: AudioStreamPlayer3D
var boombox_song := ""

func _configure() -> void:
	if OS.get_environment("BOOLAGE_TOUR") != "":   # test: a finished-run state without needing a save
		Game.reset()
		for f in ["f80Done", "campLit", "campDone", "trailDone", "villageOpen", "martDone", "ruinsStarted", "tvWatched"]:
			Game.set_flag(f)
		Game.boolage = true
		Game.flags["car_area"] = "boolage"
		Game.flags["car_pos"] = CAR_POS
		Game.flags["car_yaw"] = CAR_YAW
	night = true
	light_dir = Vector3(-0.45, 0.32, -0.83)
	clear_radius = 8.5
	for i in 20:   # a dirt road south, where the F80 parks, on to the speedway (12/02)
		var z := 4.0 + i * 2.4
		path_pts.append(Vector2(-4.0 + sin(z * 0.3) * 1.4 * clampf((46.0 - z) / 10.0, 0.0, 1.0), z))
	path_pts.append(Vector2(-4.5, 54.0))
	path_width = 3.2
	subtitle = "Boolage Mode — the spot"
	party_ids = ["skorn", "lykor", "xylo"]
	party_start = [Vector3(-1.2, 0, 3.4), Vector3(-3.4, 0, 1.0), Vector3(1.6, 0, 2.6)]
	leader_id = "skorn"
	noise.frequency = 1.0
	bounds = Rect2(-44, -22, 88, 126)   # (12/02) down to the speedway (boolage_course.gd)
	terrain_style = { "mound_rect": Rect2(-20, -18, 40, 30), "dirt_rects": [BoolageCourse.RECT] }   # no mounds on the course, all dirt
	terrain_hills = true   # (1.0) Terrain3D ground + 3D trees (terrain_hills.gd)

func _build_level() -> void:
	_build_fire()
	add_glow(FIRE_POS, Color(1.0, 0.72, 0.48), 11.0, func(): return fire_light.light_energy / 3.0, true)
	_build_forest()
	_build_hangout()
	course = BoolageCourse.build(self)   # (Ebain 12/02) the driving course, down the road south
	amb = Ambience.new()   # the ASMR: Ebain's campfire recording + crickets (no spooky night bed here)
	add_child(amb)
	amb.setup(FIRE_POS)
	amb.fire_player.volume_db = -1.0
	amb.cricket_player.volume_db = -20.0
	amb.night_player.stop()

func _build_fire() -> void:
	var pit := Models.place(self, "stone_fire_pit", FIRE_POS, 0.0, 1.0)
	pit.scale = Vector3.ONE * 1.1
	Fx.campfire_logs(self, FIRE_POS)   # (Ebain 11/30)
	var coal := SphereMesh.new()
	coal.radius = 0.3
	coal.height = 0.2
	var cm := Util.mat(Color(0.3, 0.1, 0.02))
	cm.emission_enabled = true
	cm.emission = Color(1.0, 0.35, 0.08)
	cm.emission_energy_multiplier = 2.5
	Util.add_mesh(self, coal, cm, FIRE_POS + Vector3(0, 0.12, 0))
	flames = Fx.flames()
	add_child(flames)
	embers = Fx.embers()
	add_child(embers)
	fire_light = OmniLight3D.new()
	fire_light.light_color = Color(1.0, 0.55, 0.22)
	fire_light.light_energy = 3.0
	fire_light.omni_range = 14.0
	fire_light.omni_attenuation = 1.1
	fire_light.shadow_enabled = true
	fire_light.light_volumetric_fog_energy = 2.0
	fire_light.position = FIRE_POS + Vector3(0, 0.9, 0)
	add_child(fire_light)
	Util.static_cyl(self, FIRE_POS, 1.2, 1.0)

func _build_forest() -> void:
	var placed := 0
	var tries := 0
	while placed < 150 and tries < 3000:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(12.0, 46.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.z > 2.0 and absf(p.x + 4.0) < 5.0:   # keep the road clear
			continue
		if BoolageCourse.RECT.grow(4.0).has_point(Vector2(p.x, p.z)):   # and the speedway
			continue
		card("tree_%d" % (rng.randi() % 4 + 1), rng.randf_range(6.0, 9.5), p, rng.randf() < 0.5, true, 0.5 if r < 32.0 else 0.0)
		placed += 1
	for k in 40:
		var a := rng.randf() * TAU
		var r := rng.randf_range(9.0, 36.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if (p.z > 2.0 and absf(p.x + 4.0) < 4.0) or BoolageCourse.RECT.grow(2.0).has_point(Vector2(p.x, p.z)):
			continue
		card("bush_%d" % (rng.randi() % 3 + 1), rng.randf_range(1.3, 2.2), p, rng.randf() < 0.5, true)
	for k in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(7.5, 13.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		if p.z > 2.0 and absf(p.x + 4.0) < 4.0:
			continue
		Models.place(self, "fern_02", p, rng.randf() * TAU, rng.randf_range(0.7, 1.2))
	Models.place(self, "rock_moss_set_01", Vector3(-14.0, 0, -9.0), 0.4, 0.85)
	Models.place(self, "rock_moss_set_02", Vector3(13.5, 0, 8.0), 2.2, 0.85)
	var mtn_m := Util.mat(Color(0.03, 0.035, 0.06))
	for k in 16:
		var a := k / 16.0 * TAU + rng.randf_range(-0.15, 0.15)
		var r := rng.randf_range(85, 110) + (75.0 if sin(a) > 0.1 else 0.0)   # (12/02) pushed back behind the speedway
		var cmh := CylinderMesh.new()
		cmh.top_radius = 0.0
		cmh.bottom_radius = rng.randf_range(22, 38)
		cmh.height = rng.randf_range(22, 42)
		cmh.radial_segments = 6
		Util.add_mesh(self, cmh, mtn_m, Vector3(cos(a) * r, cmh.height / 2.0 - 3.0, sin(a) * r), Vector3(0, rng.randf() * TAU, 0))
	var ff := CPUParticles3D.new()   # fireflies
	ff.amount = 70
	ff.lifetime = 7.0
	ff.mesh = Fx.quad(0.07, true)
	ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	ff.emission_box_extents = Vector3(22, 1.5, 22)
	ff.gravity = Vector3.ZERO
	ff.direction = Vector3.UP
	ff.spread = 180.0
	ff.initial_velocity_min = 0.1
	ff.initial_velocity_max = 0.4
	ff.color_ramp = Fx.ramp([[0.0, Color(0.8, 1.0, 0.4, 0)], [0.3, Color(0.8, 1.0, 0.4, 1)], [0.7, Color(0.8, 1.0, 0.4, 1)], [1.0, Color(0.8, 1.0, 0.4, 0)]])
	ff.position = Vector3(0, 1.4, 0)
	add_child(ff)

func _prop(id: String, pos: Vector3, yaw: float, height: float, collide := false) -> Node3D:
	var n := Models.place(self, id, pos, yaw, 1.0)
	var box := Models.aabb(n)
	var sc := height / maxf(0.01, box.size.y)
	n.scale = Vector3.ONE * sc
	n.position.y = pos.y - box.position.y * sc
	if collide:
		Util.static_box(self, n.global_transform * box.get_center(), box.size * sc, yaw)
	return n

func _emit(c: Color, e: float) -> StandardMaterial3D:
	var m := Util.mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	return m

func _build_hangout() -> void:
	# seats around the fire: two logs + a busted couch somebody dragged out here, facing the TV
	for lg in [[Vector3(-3.3, 0, 1.6), -1.1], [Vector3(-0.6, 0, 3.4), 0.1]]:
		var log := Models.place(self, "dead_tree_trunk", lg[0], lg[1], 1.0)
		log.scale = Vector3(0.7, 1.9, 1.9)
		Util.static_box(self, lg[0] + Vector3(0, 0.25, 0), Vector3(2.1, 0.5, 0.55), lg[1])
	_prop("Sofa_01", COUCH_POS, PI / 2, 0.85, true)
	_prop("ArmChair_01", COUCH_POS + Vector3(1.4, 0, 2.2), PI * 0.85, 0.9, true)
	# the TV on a crate, with a soft blue flicker
	_prop("wooden_crate_02", TV_POS, 0.0, 0.7, true)
	var tv := _prop("Television_01", TV_POS + Vector3(0, 0.7, 0), -PI / 2, 0.75)
	tv.name = "BoolageTV"
	tv_light = OmniLight3D.new()
	tv_light.light_color = Color(0.55, 0.7, 1.0)
	tv_light.light_energy = 0.9
	tv_light.omni_range = 4.5
	tv_light.position = TV_POS + Vector3(-0.9, 1.1, 0)
	add_child(tv_light)
	var tl := Label3D.new()
	tl.text = "BOOLAGE TV"   # DRAFT
	tl.font_size = 34
	tl.pixel_size = 0.006
	tl.outline_size = 8
	tl.modulate = Color("#9fd0ff")
	tl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tl.position = TV_POS + Vector3(0, 1.85, 0)
	add_child(tl)
	# a boombox on a stump (plays any song you've heard, like the car stereo)
	_prop("tree_stump_01", BOOMBOX_POS, 0.3, 0.5)
	_prop("boombox", BOOMBOX_POS + Vector3(0, 0.5, 0), 0.6, 0.32)
	# a lantern + snacks
	_prop("Lantern_01", COUCH_POS + Vector3(-0.2, 0, 1.4), 0.0, 0.45)
	var lan := OmniLight3D.new()
	lan.light_color = Color(1.0, 0.72, 0.4)
	lan.light_energy = 0.7
	lan.omni_range = 4.0
	lan.position = COUCH_POS + Vector3(-0.2, 0.5, 1.4)
	add_child(lan)
	add_glow(lan.position, Color(0.83, 0.53, 0.27), 4.0, func(): return 1.0)
	Models.place(self, "pot_enamel_01", Vector3(1.2, 0, 1.0), 0.4, 1.6)
	# string lights on four poles around the hangout
	var poles := [Vector3(-5.5, 0, -4.0), Vector3(7.5, 0, -4.0), Vector3(7.5, 0, 4.0), Vector3(-5.5, 0, 4.5)]
	var pole_m := Util.mat(Color(0.22, 0.15, 0.09))
	for p in poles:
		Models.cylinder(self, p, 0.07, 0.06, 3.0, pole_m, 8)
	var colors := [Color(1.0, 0.75, 0.4), Color(1.0, 0.55, 0.35), Color(0.95, 0.85, 0.55), Color(1.0, 0.65, 0.5)]
	var bm := SphereMesh.new()
	bm.radius = 0.06
	bm.height = 0.12
	for k in poles.size():
		var a: Vector3 = poles[k] + Vector3(0, 2.95, 0)
		var b: Vector3 = poles[(k + 1) % poles.size()] + Vector3(0, 2.95, 0)
		var n := int(a.distance_to(b) / 0.7)
		for i in range(1, n):
			var u := float(i) / n
			var p2 := a.lerp(b, u) - Vector3(0, sin(u * PI) * 0.55, 0)   # sag
			var m := _emit(colors[(i + k) % colors.size()], 1.3)
			var mi := Util.add_mesh(self, bm, m, p2)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bulbs.append([m, rng.randf() * TAU])
	for p in [Vector3(1.0, 2.6, -4.0), Vector3(1.0, 2.6, 4.2)]:
		var sl := OmniLight3D.new()
		sl.light_color = Color(1.0, 0.72, 0.45)
		sl.light_energy = 0.6
		sl.omni_range = 7.0
		sl.position = p
		add_child(sl)
	# the road sign
	wood_sign("boolage_sign", "WHERE TO?", SIGN_POS + Vector3(0, 1.25, 0), 0.4, 2.0, 0.6, true)   # DRAFT (12/02: was at y 0, half in the ground)
	Util.static_cyl(self, SIGN_POS, 0.2)
	# (12/02) a little lantern hanging on the sign so you can read it at night
	var lantern := Util.mat(Color(1.0, 0.75, 0.4))
	lantern.emission_enabled = true
	lantern.emission = Color(1.0, 0.7, 0.35)
	lantern.emission_energy_multiplier = 3.0
	var lb := BoxMesh.new()
	lb.size = Vector3(0.16, 0.22, 0.16)
	var fwd := Vector3(sin(0.4), 0, cos(0.4))
	Util.add_mesh(self, lb, lantern, SIGN_POS + Vector3(0, 1.85, 0) + fwd * 0.25)
	var sl := OmniLight3D.new()
	sl.light_color = Color(1.0, 0.75, 0.45)
	sl.light_energy = 1.4
	sl.omni_range = 4.5
	add_child(sl)
	sl.global_position = SIGN_POS + Vector3(0, 1.8, 0) + fwd * 0.7

func _level_process(_delta: float) -> void:
	fire_light.light_energy = 3.0 * (1.0 + noise.get_noise_1d(t * 9.0) * 0.33 + noise.get_noise_1d(t * 31.0) * 0.13)
	var to_cam := cam.global_position - FIRE_POS
	to_cam.y = 0.0
	var front := FIRE_POS + to_cam.normalized() * 0.12
	flames.global_position = front + Vector3(0, 0.32, 0)
	embers.global_position = front + Vector3(0, 0.7, 0)
	tv_light.light_energy = 0.7 + 0.35 * absf(noise.get_noise_1d(t * 14.0 + 50.0))
	for bl in bulbs:   # the string lights breathe a little
		(bl[0] as StandardMaterial3D).emission_energy_multiplier = 1.1 + 0.4 * sin(t * 1.3 + bl[1])

# ---------------------------------------------------------------- E
func _level_interactables() -> Array:
	return [
		{ "id": "tv", "label": "the TV", "verb": "Watch", "pos": TV_POS, "h": 1.7, "r": 2.6, "steps": [{ "do": "tv" }] },
		{ "id": "sign", "label": "Where to?", "verb": "Read", "pos": SIGN_POS, "h": 1.6, "r": 2.2, "steps": [{ "do": "drive_to" }] },
		{ "id": "boombox", "label": "the boombox", "verb": "Use", "pos": BOOMBOX_POS, "h": 1.2, "r": 1.8, "steps": [{ "do": "boombox" }] },
	]

func _on_action(n: String) -> void:
	match n:
		"tv":   # (Ebain 12/02) the same TV as the casino: CaveTV, every channel, remote, guide
			await CaveTV.watch(self)
			interact_cooldown = 0.3
		"drive_to":
			await _drive_menu()
		"boombox":
			await _boombox_menu()

var _menu: MenuUI
func _bl_menu(title: String, rows: Array, note: String) -> void:
	_menu = MenuUI.open(hud, title, rows, { "w": 560 })
	_menu.set_note(note)
	await _menu.closed
	_menu = null
	interact_cooldown = 0.3

func _close_m() -> void:
	if is_instance_valid(_menu):
		_menu.close()

func _tv_menu() -> void:
	var vids := seen_videos()
	var rows := []
	var pick := { "path": "" }
	for v in vids:
		var path: String = v[0]
		var vd := VideoCatalog.by_path(path)
		rows.append({ "text": v[1], "pick": func(): pick["path"] = path; _close_m(),
			"side": { "text": "Save", "pick": func(): await VideoCatalog.download(self, vd, func(t): if is_instance_valid(_menu): _menu.set_note(t)) } })
	rows.append({ "text": "Back", "pick": func(): _close_m() })
	await _bl_menu("BOOLAGE TV", rows, "Every cutscene and Cave Cable TV episode you've seen. Save = .mp4 to your PC." if not vids.is_empty() else "Nothing on yet. The videos you see in the story (and on the Cave TV) show up here.")
	if pick["path"] == "":
		return
	if boombox:
		boombox.stream_paused = true
	await fade_out(0.4)
	var cover: ColorRect = await VideoCutscene.play(hud, pick["path"], Color.BLACK, 400.0)
	if cover:
		cover.queue_free()
	if boombox:
		boombox.stream_paused = false
	await fade_in(0.6)

func _drive_menu() -> void:
	var rows := []
	var go := { "a": [] }
	for a in open_areas():
		var area: Array = a
		rows.append({ "text": area[1], "pick": func(): go["a"] = area; _close_m() })
	rows.append({ "text": BoolageCourse.NAME.capitalize() + " (down the road)", "pick": func(): go["a"] = ["speedway"]; _close_m() })   # DRAFT name
	rows.append({ "text": "Stay here", "pick": func(): _close_m() })
	await _bl_menu("WHERE TO?", rows, "Places your run has opened up. Get in the F80 first if you want to bring it.")
	if go["a"].is_empty():
		return
	if go["a"][0] == "speedway":   # same area: hop to the start line, in the car
		await fade_out(0.4)
		_to_speedway()
		fade_in(0.5)
		return
	busy = true
	freeze_all(true)
	await fade_out(0.6)
	Game.travel(go["a"][2], go["a"][3], leader.id)

func _to_speedway() -> void:
	var at := Vector3(BoolageCourse.START_X - 6.0, 0, BoolageCourse.C.z - 16.0)
	if car_drive and car_drive.car and not car_drive.driving:
		car_drive.car.global_position = at
		leader.global_position = at
		car_drive.enter()
	for u in party:
		u.global_position = at
	cam_target = at

func _boombox_menu() -> void:
	var rows := []
	for s in LibraryUI.SONGS:
		if LibraryUI.is_heard(s["id"]):
			var id: String = s["id"]
			rows.append({ "text": ("▶  " if id == boombox_song else "") + s["title"], "pick": func(): _boombox_play(id); _close_m() })
	rows.append({ "text": "Turn it off", "pick": func(): _boombox_play(""); _close_m() })
	rows.append({ "text": "Back", "pick": func(): _close_m() })
	await _bl_menu("BOOMBOX", rows, "Songs you've heard somewhere in the game.")

func _boombox_play(id: String) -> void:
	if is_instance_valid(boombox):
		boombox.queue_free()
	boombox = null
	boombox_song = id
	if id == "":
		return
	var st = load(LibraryUI._song_path(id))
	if st == null:
		return
	boombox = AudioStreamPlayer3D.new()
	boombox.stream = st
	boombox.bus = &"Music"
	boombox.unit_size = 6.0
	boombox.max_distance = 45.0
	boombox.position = BOOMBOX_POS + Vector3(0, 0.7, 0)
	add_child(boombox)
	boombox.play()

# ---------------------------------------------------------------- arriving / roaming
func can_resume() -> bool: return not busy
func can_resume_saved() -> bool: return true
func arrival(_from: String) -> Array: return [SIGN_POS + Vector3(1.2, 0, -1.5), Vector3(0, 0, -1)]
func map_buildings() -> Array:
	return [{ "pos": TV_POS, "name": "TV" }, { "pos": FIRE_POS, "name": "Campfire" }]

func _begin() -> void:
	fade_in(1.4)
	objective("Chill by the fire, watch the TV, or take the F80 out. No fights, no saves.", Vector3.INF)
	await wait(0.8)
	var back: String = str(Game.get_meta("boolage_back", ""))
	if back != "":
		Game.remove_meta("boolage_back")
		show_toast(back, 3.0)
	else:
		show_toast("Boolage Mode", 2.5)

func _resume(r: Dictionary) -> void:   # driving back in from an area (fast travel / the pause menu)
	await super._resume(r)
	objective("Chill by the fire, watch the TV, or take the F80 out. No fights, no saves.", Vector3.INF)

# ---------------------------------------------------------------- test tour
# The speedway (12/02): hop to the start in the car, hit the big jump (airtime), drive a lap through every zone.
func _course_test() -> bool:
	var good := true
	_to_speedway()
	await wait(0.6)
	print("COURSE in car=", car_drive.driving, " hud=", course.hud.visible)
	good = good and car_drive.driving
	await shot("bl_4_speedway")
	leader.global_position = Vector3(-17.5, 0, BoolageCourse.C.z)
	target_yaw = 0.0
	yaw = 0.0
	await wait(0.4)
	auto_dir = Vector3(1, 0, 0)
	var top := 0.0
	var car_top := 0.0
	var t0 := 0.0
	while t0 < 2.4:
		await get_tree().physics_frame
		t0 += get_physics_process_delta_time()
		top = maxf(top, leader.global_position.y)
		car_top = maxf(car_top, car_drive.car.global_position.y)
	auto_dir = Vector3.ZERO
	print("COURSE jump: highest driver y %.2f, car y %.2f, landed at x %.1f y %.2f" % [top, car_top, leader.global_position.x, leader.global_position.y])
	good = good and top > 2.0 and car_top > 2.0 and leader.global_position.y < 0.6 and leader.global_position.x > 0.0   # cleared the gap
	await shot("bl_5_after_jump")
	for p in [Vector3(BoolageCourse.START_X - 4, 0, 58), Vector3(BoolageCourse.START_X, 0, 58), Vector3(28, 0, 74), Vector3(0, 0, 90), Vector3(-28, 0, 74), Vector3(BoolageCourse.START_X - 4, 0, 58), Vector3(BoolageCourse.START_X, 0, 58)]:
		leader.global_position = p
		await wait(1.3)
	print("COURSE laps=", course.laps, " last=", BoolageCourse.fmt(course.last))
	good = good and course.laps == 1
	return good

func _shot_tour() -> void:
	if OS.get_environment("BOOLAGE_TOUR") == "":
		get_tree().quit()
		return
	var ok := true
	fade.color.a = 0.0
	if OS.get_environment("BOOLAGE_TOUR") == "sign":   # just the WHERE TO? sign, up close
		place_party(SIGN_POS + Vector3(0.8, 0, -2.2), Vector3(0, 0, 1))
		target_yaw = 0.4
		yaw = 0.4
		await wait(1.0)
		await shot("bl_sign")
		get_tree().quit()
		return
	await wait(1.0)
	await shot("bl_1_spot")
	place_party(COUCH_POS + Vector3(-1.5, 0, 2.5), Vector3(1, 0, -1))
	target_yaw = -0.8
	await wait(1.0)
	await shot("bl_2_couch_tv")
	place_party(SIGN_POS + Vector3(2.0, 0, -3.0), Vector3(0, 0, 1))
	await wait(0.8)
	await shot("bl_3_car_sign")
	print("BOOLAGE areas=", open_areas().map(func(a): return a[0]), " videos=", seen_videos().map(func(v): return v[1]))
	print("BOOLAGE car=", car_drive != null and car_drive.car != null, " boolage=", Game.boolage)
	if car_drive == null or car_drive.car == null:
		print("BOOLAGE FAIL: no F80 at the spot")
		ok = false
	ok = ok and await _course_test()
	var res := await fight("goblins")
	print("BOOLAGE fight -> ", res)
	if res != "fled":
		ok = false
	print("BOOLAGE save allowed=", Game.save_game("1", self))
	if Game.read_save("1").get("label", "") == subtitle:
		print("BOOLAGE FAIL: it saved")
		ok = false
	var pt := Game.play_time
	await wait(1.0)
	if Game.play_time != pt:
		print("BOOLAGE FAIL: playtime counted")
		ok = false
	print("BOOLAGE can_go village=", can_go("res://village.tscn"), " summit=", can_go("res://summit.tscn"))
	print("BOOLAGE TOUR: ", "ALL OK" if ok else "FAILED")
	get_tree().quit()
