# CarDrive: Charis's F80 is the party's after his questline (Ebain 11/28, CHARIS_QUEST_PLAN.md).
# level.gd attaches one in every area (attach() returns null until the car is unlocked or in areas you can't drive).
#  - E on the parked car: drive. The trio "get in" (hidden), the leader goes fast, the car model follows the leader.
#  - E while driving: get out. R while driving: the car stereo (any song you've unlocked in the Library; no buff).
#  - Drive off the edge into the next area and the car comes with you. Walk into an area you can't drive in
#    (caves, the library, the summit) and it waits where you left it (Game.flags car_area / car_pos).
#  - A fight starts: everyone steps out and the car idles where they stopped (level.gd fight()).
# Arcade on purpose: no real car physics, the leader's own body does the moving + collisions.
class_name CarDrive
extends Node

const DRIVE_AREAS := ["camp", "trail", "village", "mart", "ruins", "pass", "boolage"]   # outdoors (Ebain: drivable everywhere) + Boolage Mode's spot
const DRIVE_SPEED := 11.0
const BOOST_SPEED := 16.0      # holding Run
const CAR_LEN := 4.6
# Ebain 11/30 turned the engine loops + rev/blip off ("so the music can play"). Asar 12/02: back on, now that the
# footsteps/rustles are gone in the car; the whole engine (loops, rev, blip, startup) goes quiet while a song plays.
const ENGINE_SOUND := true
var _start_snd: Node           # the startup clip, so a song can cut it
var _mute_db := 0.0            # 0 → -60 while the stereo plays

var lv: Node
var car: Node3D                # root: rotates to face where you're going; the GLB sits inside it
var body: StaticBody3D         # the parked car's collision (off while driving)
var driving := false
var radio: AudioStreamPlayer
var radio_song := ""
var engine: AudioStreamPlayer   # cruise loop (Ebain's F80 recordings, 11/28)
var idle: AudioStreamPlayer     # idle loop; the two crossfade + pitch up with speed ("rpm")
var _rpm := 0.0                 # smoothed 0..1
var _rev_cd := 0.0
var _startup_t := 0.0           # the startup clip is playing: the loops wait under it
var _saved := {}               # leader speeds, zoom
var _yaw := 0.0

static func attach(level: Node) -> CarDrive:
	if Game.title_mode or not F80.car_unlocked():
		return null
	var c := CarDrive.new()
	c.lv = level
	level.add_child(c)
	level.set_meta("car_drive", c)
	if LibraryUI.unlock_car_songs():   # (Ebain 11/28) the F80-exclusive songs come with the car (and the Library)
		level.show_toast.call_deferred("New songs on the F80's stereo: [R] while driving.", 4.0)
	c._setup.call_deferred()
	return c

func allowed() -> bool:
	return lv.area_key() in DRIVE_AREAS

func _setup() -> void:
	var here: String = lv.area_key()
	if not allowed():
		Game.set_flag("inCar", false)   # walked in from a drivable area: the car waits back there
		Game.set_flag("charisInCar", false)   # (12/02) and Charis has gone on to Rat Hawk
		return
	var arrive := Game.flag("f80RideArrive")
	if Game.flag("inCar") or (arrive and str(Game.flags.get("car_area", "")) == here):
		Game.flags["car_area"] = here
		Game.flags["car_pos"] = Vector3.INF
	if str(Game.flags.get("car_area", "mart")) != here:
		return
	# (Asar 12/02) driving in: the car is there from the first frame (it used to wait out the area's opening
	# dialogue, so the trio walked around on foot until it ended). A parked car still waits for a free moment.
	if Game.flag("inCar"):
		await _wait_leader()
	else:
		await _wait_free()
	if not is_inside_tree() or not is_instance_valid(lv) or lv.leader == null:
		return
	var p: Vector3 = Game.flags.get("car_pos", Vector3.INF)
	if not p.is_finite():
		p = lv.leader.global_position if Game.flag("inCar") else (lv.leader.global_position + _side() * 2.8)
	_spawn(p, float(Game.flags.get("car_yaw", 0.0)))
	if Game.flag("inCar"):
		enter(true)
	if arrive:
		Game.set_flag("f80RideArrive", false)
		await _wait_free()
		if not is_inside_tree() or not is_instance_valid(lv):
			return
		await lv.wait(0.6)
		await lv.run_dialogue(F80.FS.RIDE_ARRIVE)
		lv.show_toast("The F80 is yours to drive. [E] at the car to get in, [R] in the car for the stereo.", 4.0)

func _wait_free() -> void:
	var tree := get_tree()
	if tree == null:
		return
	await tree.process_frame
	while is_inside_tree() and is_instance_valid(lv) and (lv.busy or lv.dialogue.active or lv.leader == null):
		tree = get_tree()
		if tree == null:
			return
		await tree.create_timer(0.3).timeout

func _wait_leader() -> void:
	var tree := get_tree()
	if tree == null:
		return
	await tree.process_frame
	while is_inside_tree() and is_instance_valid(lv) and lv.leader == null:
		await tree.process_frame

func _side() -> Vector3:
	var r: Vector3 = lv.cam.global_transform.basis.x
	r.y = 0.0
	return r.normalized() if r.length() > 0.01 else Vector3.RIGHT

func _spawn(p: Vector3, yaw: float) -> void:
	car = Node3D.new()
	car.name = "CharisF80"
	car.set_meta("no_fade", true)   # (Asar 12/02) the wall fade made the car see-through: the leader is inside it
	lv.add_child(car)
	car.global_position = Vector3(p.x, lv.mound_y(p), p.z)
	_yaw = yaw
	car.rotation.y = yaw
	if CharisProps._model(car, CharisProps.CAR, CAR_LEN, Vector3.ZERO, PI / 2.0, false, true) == null:
		var mi := MeshInstance3D.new()   # no GLB (tests): an orange box
		var bm := BoxMesh.new()
		bm.size = Vector3(1.9, 1.3, CAR_LEN)
		mi.mesh = bm
		mi.position.y = 0.65
		mi.material_override = Util.mat(Color("#ff7a1a"))
		car.add_child(mi)
	body = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, 1.4, CAR_LEN)
	cs.shape = bs
	cs.position.y = 0.7
	body.add_child(cs)
	car.add_child(body)

# ---------------------------------------------------------------- E on the car / E to get out
func interactables() -> Array:
	if car == null or driving or lv.busy:
		return []
	return [{ "id": "car_drive", "label": "the F80", "verb": "Drive", "pos": car.global_position, "h": 1.7, "r": 3.0, "steps": [{ "do": "car_enter" }] }]

func driving_interactables() -> Array:
	return [{ "id": "car_exit", "label": "of the F80", "verb": "Get out", "pos": lv.leader.global_position, "h": 2.2, "r": 99.0, "steps": [{ "do": "car_exit" }] }]

func enter(carry := false) -> void:
	if car == null or driving:
		return
	driving = true
	Game.set_flag("inCar")
	var L: Unit = lv.leader
	L.global_position = Vector3(car.global_position.x, L.global_position.y, car.global_position.z)
	_saved = { "walk": L.walk_speed, "run": L.run_speed, "zoom": lv.zoom }
	L.walk_speed = DRIVE_SPEED
	L.run_speed = BOOST_SPEED
	lv.zoom = lv.zoom + 3.0
	body.process_mode = Node.PROCESS_MODE_DISABLED
	(body.get_child(0) as CollisionShape3D).disabled = true
	for u in lv.party:
		u.visible = false
		if u != L:
			u.set_meta("car_layers", [u.collision_layer, u.collision_mask])
			u.collision_layer = 0
			u.collision_mask = 0
	if engine == null and ENGINE_SOUND:   # both loops start silent; _engine_mix() fades them in after the startup
		engine = lv.play_sound("f80_engine_loop", -60.0, 1.0, true)
		idle = lv.play_sound("f80_engine_idle", -60.0, 1.0, true)
		_rpm = 0.0
	if carry:   # drove in from the last area: already running (and the stereo keeps playing where it was, 11/28)
		_startup_t = 0.0
		var rs = Game.get_meta("car_radio", [])
		if rs is Array and rs.size() == 2:
			_radio_play(rs[0])
			if is_instance_valid(radio):
				radio.seek(float(rs[1]))
		Game.remove_meta("car_radio")
	else:
		if Game.has_meta("car_radio"):   # (a song left over from an older drive)
			Game.remove_meta("car_radio")
		_startup_t = 5.6   # the startup clip (crank, flare, settle) plays out unless you drive off
		_rev_cd = 2.2
		_start_snd = lv.play_sound("f80_engine_start", -4.0)
	if not Game.flag("f80Drove"):
		Game.set_flag("f80Drove")
		lv.show_toast(F80.FS.CAR_GET_IN + "  [E] get out · [R] stereo · hold Run to floor it", 3.5)
	_stereo_box_show(true)
	for n in lv.find_children("*", "AreaMusic", true, false):
		n.set_meta("car_quiet", true)

func exit(for_fight := false) -> void:
	if not driving:
		return
	if not for_fight and Game.flag("charisInCar"):   # (Ebain 12/02) the first time you get out, Charis heads to Rat Hawk
		F80.charis_leaves.call_deferred(lv)
	driving = false
	Game.set_flag("inCar", false)
	var L: Unit = lv.leader
	L.walk_speed = _saved.get("walk", 4.2)
	L.run_speed = _saved.get("run", 7.0)
	lv.zoom = _saved.get("zoom", lv.zoom)
	L.velocity = Vector3.ZERO
	(body.get_child(0) as CollisionShape3D).disabled = false
	body.process_mode = Node.PROCESS_MODE_INHERIT
	var out: Vector3 = car.global_position + car.global_transform.basis.x.normalized() * 1.9   # out the driver's side
	var k := 0
	for u in lv.party:
		u.visible = true
		if u.has_meta("car_layers"):
			var lm: Array = u.get_meta("car_layers")
			u.collision_layer = lm[0]
			u.collision_mask = lm[1]
			u.remove_meta("car_layers")
		u.global_position = Vector3(out.x, u.global_position.y, out.z) + car.global_transform.basis.z.normalized() * (k - 1) * 0.9
		u.trail.clear()
		k += 1
	for p in [engine, idle]:
		if is_instance_valid(p):
			var tw: Tween = p.create_tween()   # engine off: a quick fade, not a hard cut
			tw.tween_property(p, "volume_db", -60.0, 0.35)
			tw.tween_callback(p.queue_free)
	engine = null
	idle = null
	_radio_stop()
	_stereo_box_show(false)
	for n in lv.find_children("*", "AreaMusic", true, false):
		n.set_meta("car_quiet", false)
	_park_save()

# Switching characters while driving (Ebain 11/30: you phased through the map): the riders have no collision, so the
# new leader would drop through the ground. Hand the wheel over: the new driver gets collision + car speeds, the old
# one becomes a rider. level.gd set_leader() calls this.
func swap_driver(old: Unit, u: Unit) -> void:
	if not driving or old == u or not is_instance_valid(old) or not is_instance_valid(u):
		return
	var p := old.global_position
	old.walk_speed = _saved.get("walk", old.walk_speed)
	old.run_speed = _saved.get("run", old.run_speed)
	old.velocity = Vector3.ZERO
	if not old.has_meta("car_layers"):
		old.set_meta("car_layers", [old.collision_layer, old.collision_mask])
	old.collision_layer = 0
	old.collision_mask = 0
	if u.has_meta("car_layers"):
		var lm: Array = u.get_meta("car_layers")
		u.collision_layer = lm[0]
		u.collision_mask = lm[1]
		u.remove_meta("car_layers")
	_saved["walk"] = u.walk_speed
	_saved["run"] = u.run_speed
	u.walk_speed = DRIVE_SPEED
	u.run_speed = BOOST_SPEED
	u.velocity = Vector3.ZERO
	u.global_position = p
	u.trail.clear()

func exit_for_fight() -> void:   # level.gd fight(): step out, the car idles where you stopped
	if driving:
		exit(true)   # (Charis stays in the car through a fight)

func _park_save() -> void:
	Game.flags["car_area"] = lv.area_key()
	Game.flags["car_pos"] = Vector3(car.global_position.x, 0, car.global_position.z)
	Game.flags["car_yaw"] = _yaw

# ---------------------------------------------------------------- per frame
func _process(delta: float) -> void:
	if Game.changing or not is_instance_valid(lv) or not is_instance_valid(lv.leader):
		return
	_stereo_box_tick(delta)
	if driving and is_instance_valid(radio):   # driving into the next area keeps the song going from here (11/28)
		Game.set_meta("car_radio", [radio_song, radio.get_playback_position()])
	if not driving or car == null or not is_instance_valid(car):
		return
	var L: Unit = lv.leader
	for u in lv.party:   # the others ride along
		if u != L:
			u.global_position = L.global_position
		u.visible = false
	var v := Vector3(L.velocity.x, 0, L.velocity.z)
	if v.length() > 0.6:
		var want := atan2(v.x, v.z)
		_yaw = lerp_angle(_yaw, want, clampf(delta * 7.0, 0.0, 1.0))
	car.rotation.y = _yaw
	car.global_position = Vector3(L.global_position.x, maxf(lv.mound_y(L.global_position), L.global_position.y), L.global_position.z)   # (12/02) follows the driver up ramps / in the air
	_engine_mix(v.length(), delta)
	Game.flags["car_area"] = lv.area_key()   # leave the area while driving and the car comes with you
	Game.flags["car_pos"] = car.global_position
	Game.flags["car_yaw"] = _yaw
	if not lv.busy and Input.is_action_just_pressed("radio"):
		open_stereo()

# Engine sound design: idle loop at a stop, cruise loop on the move, equal-power crossfade on a smoothed "rpm"
# (speed / boost speed). Both pitch up with rpm (the cruise loop more). Flooring it (Run) from slow fires the
# launch/rev one-shot; a tap of movement from a stop gives a throttle blip. Startup: the loops wait under the clip.
func _engine_mix(speed: float, delta: float) -> void:
	if not is_instance_valid(engine) or not is_instance_valid(idle):
		return
	_rev_cd = maxf(0.0, _rev_cd - delta)
	var song := is_radio_on()
	_mute_db = move_toward(_mute_db, -60.0 if song else 0.0, delta * (120.0 if song else 40.0))
	if song:
		_rev_cd = maxf(_rev_cd, 0.5)   # no rev/blip one-shots over a song
	var want := clampf(speed / BOOST_SPEED, 0.0, 1.0)
	var was := _rpm
	_rpm = lerpf(_rpm, want, clampf(delta * (3.5 if want > _rpm else 1.8), 0.0, 1.0))   # revs up faster than it drops
	if _rev_cd <= 0.0:
		if Input.is_action_just_pressed("run") and _rpm < 0.75 and speed > 1.0:
			lv.play_sound("f80_rev", -5.0)
			_rev_cd = 3.0
		elif was < 0.05 and want > 0.3:
			lv.play_sound("f80_blip", -9.0)
			_rev_cd = 2.0
	_startup_t = maxf(0.0, _startup_t - delta)
	var startup := _startup_t > 0.0 and want < 0.1   # moving off cuts the wait short
	var x := _rpm
	var g_idle := cos(x * PI / 2.0)
	var g_drive := sin(x * PI / 2.0)
	var base := -60.0 if startup else 0.0
	idle.volume_db = maxf(-60.0, base + linear_to_db(maxf(g_idle, 0.001)) - 7.0)
	engine.volume_db = maxf(-60.0, base + linear_to_db(maxf(g_drive, 0.001)) - 6.0 + x * 3.0)
	idle.pitch_scale = 1.0 + x * 0.25
	engine.pitch_scale = 0.78 + x * 0.6
	if lv.busy:   # dialogue / menus: sit under it
		idle.volume_db -= 10.0
		engine.volume_db -= 10.0
	idle.volume_db = maxf(-60.0, idle.volume_db + _mute_db)
	engine.volume_db = maxf(-60.0, engine.volume_db + _mute_db)

# ---------------------------------------------------------------- the stereo (Ebain: any song you've unlocked)
func open_stereo() -> void:
	lv.busy = true
	lv.freeze_all(true)
	var rows := []
	for s in LibraryUI.SONGS:
		if LibraryUI.is_heard(s["id"]):
			var id: String = s["id"]
			rows.append({ "text": ("▶  " if id == radio_song else "") + s["title"] + ("  ★ F80" if s.get("car", false) else ""), "pick": func(): _radio_play(id); m_close() })
	rows.append({ "text": "Turn it off", "pick": func(): _radio_stop(); m_close() })
	rows.append({ "text": "Back", "pick": func(): m_close() })
	_menu = MenuUI.open(lv.hud, "CAR STEREO", rows, { "w": 560 })
	_menu.set_note("Songs you've heard somewhere in the game. Find more to fill it up.")
	await _menu.closed
	_menu = null
	lv.freeze_all(false)
	lv.busy = false
	lv.interact_cooldown = 0.3

var _menu: MenuUI
func m_close() -> void:
	if is_instance_valid(_menu):
		_menu.close()

func _radio_play(id: String) -> void:
	_radio_stop()
	var st = load(LibraryUI._song_path(id))
	if st == null:
		return
	radio = AudioStreamPlayer.new()
	radio.stream = st
	radio.bus = &"Music"
	radio.volume_db = -6.0
	add_child(radio)
	radio.play()
	radio_song = id
	if is_instance_valid(_start_snd):   # a song cuts the engine (Asar 12/02)
		_start_snd.stop()
	_duck_area_music(true)
	_stereo_box_refresh()

func _radio_stop() -> void:
	if Game.has_meta("car_radio"):
		Game.remove_meta("car_radio")
	if is_instance_valid(radio):
		radio.queue_free()
	radio = null
	radio_song = ""
	_duck_area_music(false)
	_stereo_box_refresh()

func _duck_area_music(on: bool) -> void:
	for n in lv.find_children("*", "AreaMusic", true, false):
		n.set_meta("radio_duck", on)

func is_radio_on() -> bool:
	return is_instance_valid(radio)


# ---------------------------------------------------------------- the stereo box (Asar 12/02, idea #1)
# While you drive, a little car-stereo panel sits bottom-left so you can tell there's music: "Off · [R] play music",
# or the song that's on with bouncing level bars. Hidden during dialogue/menus.
var _box: PanelContainer
var _box_song: Label
var _box_hint: Label
var _box_bars: Array = []
var _box_t := 0.0

func _stereo_box_show(on: bool) -> void:
	if on and _box == null and is_instance_valid(lv) and lv.get("hud"):
		_box = PanelContainer.new()
		_box.name = "CarStereoBox"
		_box.add_theme_stylebox_override("panel", UITheme.panel(0.82))
		_box.anchor_top = 1.0
		_box.anchor_bottom = 1.0
		_box.offset_left = 20
		_box.offset_bottom = -40
		_box.offset_top = -40
		_box.grow_vertical = Control.GROW_DIRECTION_BEGIN
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_box.add_child(row)
		var bars := HBoxContainer.new()   # 4 level bars: flat when off, bouncing when a song plays
		bars.add_theme_constant_override("separation", 3)
		bars.custom_minimum_size = Vector2(26, 30)
		bars.alignment = BoxContainer.ALIGNMENT_CENTER
		for i in 4:
			var b := ColorRect.new()
			b.color = Color("#ff9a3c")
			b.custom_minimum_size = Vector2(4, 4)
			b.size_flags_vertical = Control.SIZE_SHRINK_END
			bars.add_child(b)
			_box_bars.append(b)
		row.add_child(bars)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		row.add_child(col)
		var head := UITheme.lbl("F80 STEREO", 13, Color("#ff9a3c"), UITheme.head_font())
		col.add_child(head)
		_box_song = UITheme.lbl("", 17, "text")
		col.add_child(_box_song)
		_box_hint = UITheme.lbl("", 13, Color(1, 1, 1, 0.7))
		col.add_child(_box_hint)
		lv.hud.add_child(_box)
		_stereo_box_refresh()
		UITheme.fade_in(_box)
	elif not on and _box != null:
		if is_instance_valid(_box):
			_box.queue_free()
		_box = null
		_box_bars.clear()

func _stereo_box_refresh() -> void:
	if _box == null or not is_instance_valid(_box):
		return
	var key := Keybinds.key_name(Keybinds.key_of("radio"))
	if is_radio_on():
		var title := radio_song
		for s in LibraryUI.SONGS:
			if s["id"] == radio_song:
				title = s["title"]
		_box_song.text = title
		_box_hint.text = "[%s] change song" % key
	else:
		_box_song.text = "Off"
		_box_hint.text = "[%s] to play music" % key

func _stereo_box_tick(delta: float) -> void:
	if _box == null or not is_instance_valid(_box):
		return
	_box.visible = driving and not lv.busy and not lv.dialogue.active
	_box_t += delta
	var on := is_radio_on()
	for i in _box_bars.size():
		var h := 4.0
		if on:
			h = 6.0 + 20.0 * absf(sin(_box_t * (5.0 + i * 1.7) + i * 1.3)) * (0.55 + 0.45 * absf(sin(_box_t * 1.9 + i)))
		(_box_bars[i] as ColorRect).custom_minimum_size.y = lerpf((_box_bars[i] as ColorRect).custom_minimum_size.y, h, clampf(delta * 14.0, 0.0, 1.0))
