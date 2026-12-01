# "The Hymn of Metocin Mattias" music video (Ebain 12/01): plays once when the trio arrive at the Summit, right after
# the arrival lines (instead of the hymn just playing over the climb). Cinematic, not tightly synced: long slow
# camera moves in the quiet parts, cuts on the beat in the big ones, the tower's orb pulsing, snow falling, the far
# volcanoes erupting through the vista. Cast: the mountain + the trio (no Mattias, Ebain). Hold E to skip. Counts as
# hearing the hymn (hymnHeard + Library unlock). Clock = the song's own playback position (same as ChudMusical).
#
# Song map (seconds, librosa RMS): 0 quiet intro · 26.5 hush · 28.4 DROP 1 · 54.9 dip · 56.0 verse · 69.0 lift ·
# 82.0 second build · 96.6 dip · 98.2 BIG · 120.7 build · 124.2 FINAL · 152.0 outro · 162.5 end.
#
# Tests: headless / NO_CUTSCENE / --shots tours skip it, unless HYMN_SHOTS="30,60,125" is set (jumps to each time,
# saves hymn_<t>.png, quits). tools/test_hymn_cams.gd checks every fixed shot against the terrain.
class_name HymnMusical
extends Node

const SONG_ID := "the_hymn_of_metocin_mattias"
const SONG := "res://assets/music/the_hymn_of_metocin_mattias.ogg"
const LENGTH := 163.4
const HUSH := 26.5
const DROP1 := 28.4
const DIP := 54.9
const VERSE := 56.0
const LIFT := 69.0
const BUILD2 := 82.0
const DIP2 := 96.6
const BIG := 98.2
const BUILD3 := 120.7
const FINAL := 124.2
const OUTRO := 152.0
const FADE_OUT := 159.5
# librosa beat_track (~152 bpm)
const BEATS := [0.07, 0.49, 0.91, 1.30, 1.70, 2.11, 2.51, 2.93, 3.32, 3.72, 4.11, 4.55, 4.95, 5.36, 5.76, 6.18, 6.57, 6.97, 7.36, 7.76, 8.17, 8.59, 9.01, 9.40, 9.82, 10.22, 10.63, 11.03, 11.42, 11.84, 12.24, 12.65, 13.05, 13.47, 13.89, 14.28, 14.70, 15.09, 15.49, 15.88, 16.30, 16.67, 17.09, 17.51, 17.93, 18.34, 18.74, 19.13, 19.55, 19.95, 20.34, 20.76, 21.18, 21.57, 21.99, 22.38, 22.78, 23.20, 23.61, 24.01, 24.40, 24.80, 25.19, 25.61, 26.03, 26.42, 26.82, 27.21, 27.61, 28.03, 28.44, 28.86, 29.28, 29.70, 30.09, 30.51, 30.91, 31.30, 31.72, 32.11, 32.51, 32.93, 33.34, 33.74, 34.13, 34.55, 34.95, 35.36, 35.78, 36.18, 36.57, 36.99, 37.38, 37.80, 38.20, 38.61, 39.01, 39.43, 39.82, 40.22, 40.63, 41.03, 41.45, 41.84, 42.26, 42.66, 43.07, 43.47, 43.89, 44.28, 44.70, 45.09, 45.51, 45.91, 46.32, 46.72, 47.11, 47.53, 47.93, 48.32, 48.74, 49.13, 49.55, 49.95, 50.36, 50.76, 51.15, 51.57, 51.97, 52.38, 52.80, 53.20, 53.61, 54.01, 54.43, 54.82, 55.24, 55.64, 56.03, 56.47, 56.87, 57.26, 57.66, 58.05, 58.42, 58.82, 59.23, 59.65, 60.07, 60.46, 60.88, 61.32, 61.72, 62.11, 62.53, 62.95, 63.34, 63.79, 64.18, 64.60, 64.99, 65.36, 65.76, 66.18, 66.57, 66.99, 67.38, 67.80, 68.22, 68.61, 69.01, 69.43, 69.80, 70.22, 70.64, 71.03, 71.45, 71.87, 72.26, 72.66, 73.05, 73.44, 73.86, 74.26, 74.63, 75.05, 75.49, 75.91, 76.32, 76.72, 77.14, 77.55, 77.95, 78.34, 78.74, 79.16, 79.57, 79.97, 80.36, 80.78, 81.15, 81.55, 81.97, 82.36, 82.78, 83.20, 83.59, 84.01, 84.40, 84.80, 85.22, 85.64, 86.03, 86.42, 86.84, 87.26, 87.66, 88.05, 88.47, 88.89, 89.28, 89.68, 90.07, 90.49, 90.91, 91.30, 91.70, 92.11, 92.51, 92.93, 93.32, 93.74, 94.13, 94.55, 94.95, 95.36, 95.76, 96.15, 96.57, 96.99, 97.38, 97.78, 98.20, 98.62, 99.01, 99.40, 99.82, 100.22, 100.64, 101.03, 101.45, 101.84, 102.26, 102.66, 103.07, 103.47, 103.89, 104.28, 104.68, 105.09, 105.49, 105.88, 106.30, 106.72, 107.11, 107.51, 107.93, 108.34, 108.74, 109.13, 109.55, 109.97, 110.36, 110.76, 111.18, 111.57, 111.97, 112.38, 112.80, 113.20, 113.59, 114.01, 114.40, 114.82, 115.22, 115.64, 116.03, 116.45, 116.84, 117.26, 117.66, 118.07, 118.47, 118.86, 119.28, 119.70, 120.09, 120.49, 120.88, 121.28, 121.70, 122.09, 122.49, 122.88, 123.30, 123.72, 124.13, 124.55, 124.95, 125.36, 125.76, 126.15, 126.57, 126.99, 127.38, 127.78, 128.20, 128.59, 129.01, 129.40, 129.82, 130.22, 130.64, 131.05, 131.45, 131.84, 132.26, 132.66, 133.07, 133.45, 133.86, 134.28, 134.68, 135.09, 135.49, 135.91, 136.30, 136.72, 137.11, 137.53, 137.93, 138.32, 138.74, 139.13, 139.55, 139.95, 140.36, 140.78, 141.18, 141.60, 141.99, 142.38, 142.80, 143.20, 143.59, 144.01, 144.40, 144.82, 145.22, 145.64, 146.03, 146.45, 146.84, 147.26, 147.66, 148.07, 148.47, 148.86, 149.28, 149.68, 150.07, 150.47, 150.88, 151.30, 151.72, 152.11, 152.53, 152.93, 153.34, 153.74, 154.16, 154.53, 154.95, 155.36, 155.78, 156.22, 156.64, 157.01, 157.41, 157.80, 158.20]

const TOWER := Vector3(0, 0, -72)
const ORB := Vector3(0, 43, -72)
const MOON := Vector3(0.35, 0.42, -0.84)    # = summit.gd light_dir
const WALK_A := [Vector3(0, 0, 59), Vector3(0.6, 0, 49)]      # the intro: up from the start
const VISTA_AT := Vector3(11.2, 0, 8.0)                        # the verse: on the shrine side, looking out east
const WALK_B := [Vector3(1.4, 0, 2.0), Vector3(-2.6, 0, -18)]  # the second build: on up the path
const PLAZA_AT := Vector3(0, 0, -47)                           # the final: in front of the tower

var lv
var t := 0.0
var wall := 0.0
var player: AudioStreamPlayer
var cam: Camera3D
var layer: CanvasLayer
var bars: Array = []
var flash: ColorRect
var title: Label
var ring
var skipped := false
var shots: Array = []        # {t0, t1, p0, l0, p1, l1, f0, f1, track, smooth}
var events: Array = []       # [time, Callable] fired once
var orb_light: OmniLight3D
var orb_kick := 0.0
var snow: CPUParticles3D
var sfx_db := 0.0
var fog_saved := []
var _beat_i := 0
var rng := RandomNumberGenerator.new()

func run(level) -> void:
	lv = level
	Game.set_flag("hymnHeard")   # the video is the hymn: Mattias is talkable after it, skipped or not
	Game.unlock("hymn_heard")
	if lv.hymn:
		lv.hymn.played_once = true
	var test := OS.get_environment("HYMN_SHOTS")
	if DisplayServer.get_name() == "headless" or OS.get_environment("NO_CUTSCENE") != "" or (lv.shots_mode and test == ""):
		return
	rng.seed = 4242
	lv.busy = true
	lv.auto_dir = Vector3.ZERO
	await lv.fade_out(0.8)
	_setup()
	if test != "":
		await _test_shots(test)
		return
	player.play()
	lv.fade_in(3.5)
	var tw := create_tween()
	for b in bars:
		tw.parallel().tween_property(b, "anchor_bottom" if b.anchor_top == 0.0 else "anchor_top", 0.1 if b.anchor_top == 0.0 else 0.9, 2.5)
	while t < LENGTH and not skipped:
		var dt := get_process_delta_time()
		_advance_clock(dt)
		_tick(dt)
		if Input.is_action_pressed("interact"):
			ring.progress = minf(1.0, ring.progress + dt / ChudMusical.SKIP_FILL_S)
		else:
			ring.progress = maxf(0.0, ring.progress - dt / ChudMusical.SKIP_DRAIN_S)
		ring.queue_redraw()
		if ring.progress >= 1.0:
			skipped = true
		await get_tree().process_frame
	if skipped:
		create_tween().tween_property(player, "volume_db", -40.0, 0.8)
		await lv.fade_out(0.8)
	elif lv.fade.color.a < 0.99:
		await lv.fade_out(0.4)
	_teardown()
	await lv.wait(0.3)

func _advance_clock(dt: float) -> void:
	wall += dt
	if player.playing:
		var pos := player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		t = maxf(t, minf(pos, wall + 0.3))
	else:
		t += dt

# ---------------------------------------------------------------- setup / teardown
func _setup() -> void:
	player = AudioStreamPlayer.new()
	player.bus = &"Music"
	var st: AudioStream = load(SONG)
	if st is AudioStreamOggVorbis:
		st = st.duplicate()
		(st as AudioStreamOggVorbis).loop = false
	player.stream = st
	add_child(player)
	LibraryUI.mark_heard(SONG_ID)
	var sfx := AudioServer.get_bus_index("SFX")   # the wind drops under the song
	if sfx >= 0:
		sfx_db = AudioServer.get_bus_volume_db(sfx)
		AudioServer.set_bus_volume_db(sfx, sfx_db - 12.0)
	var env: Environment = lv.world_env.environment
	fog_saved = [env.fog_density, env.volumetric_fog_density]
	env.fog_density = 0.003
	cam = Camera3D.new()
	cam.fov = 55.0
	cam.near = 0.2
	cam.far = 900.0
	lv.add_child(cam)
	cam.current = true
	lv.hud.visible = false
	for u in lv.party:
		u.frozen = false
		u.set_view("front")
	_place(WALK_A[0], WALK_A[1])
	orb_light = OmniLight3D.new()   # the orb's heartbeat
	orb_light.light_color = Color(0.72, 0.5, 1.0)
	orb_light.light_energy = 1.0
	orb_light.omni_range = 34.0
	orb_light.position = ORB
	lv.add_child(orb_light)
	snow = CPUParticles3D.new()   # light snow drifting past the lens the whole way
	snow.amount = 220
	snow.lifetime = 7.0
	snow.preprocess = 7.0
	snow.local_coords = false
	snow.mesh = Fx.quad(0.07, true)
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents = Vector3(16, 1, 16)
	snow.direction = Vector3(0.3, -1, 0.1)
	snow.spread = 25.0
	snow.gravity = Vector3(0.25, -0.35, 0)
	snow.initial_velocity_min = 0.6
	snow.initial_velocity_max = 1.3
	snow.color = Color(0.85, 0.9, 1.0, 0.85)
	lv.add_child(snow)
	_build_ui()
	_build_shots()
	_build_events()

func _teardown() -> void:
	player.stop()
	var env: Environment = lv.world_env.environment
	env.fog_density = fog_saved[0]
	env.volumetric_fog_density = fog_saved[1]
	cam.current = false
	lv.cam.current = true
	cam.queue_free()
	orb_light.queue_free()
	snow.queue_free()
	var sfx := AudioServer.get_bus_index("SFX")
	if sfx >= 0:
		AudioServer.set_bus_volume_db(sfx, sfx_db)
	for v in lv.far_volcanoes:
		v["light"].light_energy = 2.0
	for u in lv.party:
		u.remove_meta("goal")
		u.velocity = Vector3.ZERO
		u.set_view("back")
	lv.place_party(lv.START, Vector3(0, 0, -1))   # back where the climb starts
	lv.hud.visible = true
	layer.queue_free()

func _build_ui() -> void:
	layer = CanvasLayer.new()
	layer.layer = 85
	add_child(layer)
	for top in [true, false]:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_left = 0.0; b.anchor_right = 1.0
		b.anchor_top = 0.0 if top else 1.0
		b.anchor_bottom = 0.0 if top else 1.0
		layer.add_child(b)
		bars.append(b)
	flash = ColorRect.new()
	flash.color = Color(0.85, 0.75, 1.0, 0.0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(flash)
	title = Label.new()
	title.text = "The Hymn of Metocin Mattias"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.anchor_left = 0.0; title.anchor_right = 1.0; title.anchor_top = 0.7; title.anchor_bottom = 0.8
	title.add_theme_font_size_override("font_size", 56)
	title.add_theme_font_override("font", UITheme.head_font())
	title.add_theme_color_override("font_color", Color("#e6dcff"))
	title.add_theme_color_override("font_outline_color", Color(0.12, 0.05, 0.2))
	title.add_theme_constant_override("outline_size", 14)
	title.modulate.a = 0.0
	layer.add_child(title)
	ring = ChudMusical.SkipRing.new()
	ring.anchor_left = 1.0; ring.anchor_right = 1.0; ring.anchor_top = 1.0; ring.anchor_bottom = 1.0
	ring.offset_left = -300; ring.offset_right = -36; ring.offset_top = -92; ring.offset_bottom = -36
	ring.key_text = Keybinds.key_name(Keybinds.key_of("interact")) if Keybinds.key_of("interact") > 0 else "E"
	layer.add_child(ring)

# ---------------------------------------------------------------- the trio
# stand the trio at a (facing b) and, if walk, walk them slowly toward b
func _place(a: Vector3, b: Vector3, walk := true) -> void:
	var f := (b - a)
	f.y = 0.0
	lv.place_party(a, f.normalized())
	for u in lv.party:
		u.velocity = Vector3.ZERO
		u.remove_meta("goal")
		u.body3d.rotation.y = atan2(f.x, f.z) if u.body3d else 0.0
	if walk:
		lv.leader.set_meta("goal", b)
		lv.leader.set_meta("goal_speed", 0.45)

func _stand_facing(at: Vector3, look: Vector3) -> void:
	_place(at, look, false)

func _lead() -> Vector3:
	return lv.leader.global_position if lv.leader else Vector3.ZERO

# ---------------------------------------------------------------- camera shots
func _shot(t0: float, t1: float, p0: Vector3, l0: Vector3, p1: Vector3, l1: Vector3, f0 := 50.0, f1 := -1.0, smooth := true) -> void:
	shots.append({ "t0": t0, "t1": t1, "p0": p0, "l0": l0, "p1": p1, "l1": l1, "f0": f0, "f1": f0 if f1 < 0 else f1, "smooth": smooth, "track": false })

# a camera that rides along with the leader (offsets from him)
func _track(t0: float, t1: float, o0: Vector3, lo0: Vector3, o1: Vector3, lo1: Vector3, f0 := 50.0) -> void:
	shots.append({ "t0": t0, "t1": t1, "p0": o0, "l0": lo0, "p1": o1, "l1": lo1, "f0": f0, "f1": f0, "smooth": true, "track": true })

func _vtop(i: int) -> Vector3:
	var v: Array = lv.FAR_VOLCANOES[i] if lv else [Vector3.ZERO, 0.0]
	return v[0] + Vector3(0, v[1], 0)

func _beat_at(tt: float) -> int:
	var i := 0
	while i < BEATS.size() and BEATS[i] < tt:
		i += 1
	return i

# cut every n beats from t0 to t1, cycling through a set of [pos, look, fov] (a slow push in each)
func _cuts(t0: float, t1: float, every: int, set: Array, start: int) -> void:
	var times: Array = [t0]
	var k := _beat_at(t0) + every
	while k < BEATS.size() and BEATS[k] < t1 - 0.5:
		times.append(BEATS[k])
		k += every
	times.append(t1)
	for j in times.size() - 1:
		var s: Array = set[(start + j) % set.size()]
		if s.size() > 3:   # a tracking shot in the set: [offset, look offset, fov, "track"]
			_track(times[j], times[j + 1], s[0], s[1], s[0] * 0.92, s[1], s[2])
			continue
		var p: Vector3 = s[0]
		var l: Vector3 = s[1]
		var drift := (l - p).normalized() * minf(2.5, p.distance_to(l) * 0.1)
		_shot(times[j], times[j + 1], p, l, p + drift, l, s[2], s[2] * 0.95, false)

# the big-section angles: the whole mountain, the tower over the void, the far volcanoes, the crystals, the rims
func big_set() -> Array:
	return [
		[Vector3(0, 42, 74), Vector3(0, 6, -10), 50.0],                    # high down the whole ravine
		[Vector3(30, 14, -64), TOWER + Vector3(0, 16, 0), 48.0],           # the tower from over the void
		[Vector3(12.4, 2.6, 6.0), _vtop(0) + Vector3(0, 4, 0), 24.0],      # telephoto: the volcanoes through the vista
		[Vector3(2.8, 0.7, 21.0), Vector3(0, 2.4, 6.0), 52.0],             # low through the glowing crystals
		[Vector3(-26, 44, -18), Vector3(18, 28, -32), 50.0],               # across the snowy rims
		[Vector3(1.8, 0.9, -42), Vector3(0, 30, -80), 60.0],               # up at the tower from the plaza
		[Vector3(15.4, 5.5, -70), Vector3(50, -45, -82), 56.0],            # over the rim, straight down into the void
		[Vector3(-30, 20, -100), ORB, 40.0],                               # behind the tower, the orb against the sky
	]

func _build_shots() -> void:
	shots.clear()
	# ---- intro: slow
	_shot(0.0, 7.5, Vector3(-62, 30, -98), TOWER + Vector3(0, 20, 0), Vector3(-44, 23, -86), TOWER + Vector3(0, 22, 0), 46.0)
	_shot(7.5, 14.0, Vector3(3.0, 1.2, 41), Vector3(0, 4, -10), Vector3(1.6, 1.4, 31), Vector3(0, 5, -20), 52.0)
	_track(14.0, 20.2, Vector3(3.4, 1.5, -6.2), Vector3(-0.3, 1.2, 1.0), Vector3(2.6, 1.6, -4.8), Vector3(-0.3, 1.3, 1.0), 46.0)
	_shot(20.2, HUSH, Vector3(6, 30, -40), ORB, Vector3(3, 37, -52), ORB, 40.0, 28.0)
	# ---- hush: the trio's faces, looking up
	_track(HUSH, DROP1, Vector3(0.2, 1.6, -2.7), Vector3(0, 1.55, 0), Vector3(0.1, 1.6, -2.3), Vector3(0, 1.6, 0), 40.0)
	# ---- drop 1: crane up out of the ravine to the tower, then cuts every 8 beats
	_shot(DROP1, DROP1 + 4.8, Vector3(0, 1.0, 44), Vector3(0, 10, -72), Vector3(0, 26, 36), ORB, 54.0, 50.0)
	_cuts(DROP1 + 4.8, DIP, 8, big_set() + [[Vector3(1.6, 1.8, 4.2), Vector3(0, 1.6, 0), 50.0, "track"]], 0)
	# ---- dip: the orb close, held
	_shot(DIP, VERSE, Vector3(3, 41, -58), ORB, Vector3(2.5, 41.5, -60), ORB, 30.0)
	# ---- verse: the trio on the vista ledge, the far volcanoes
	_shot(VERSE, 62.5, Vector3(6.4, 2.6, 9.6), _vtop(0) + Vector3(0, 7, 0), Vector3(7.6, 2.9, 9.0), _vtop(0) + Vector3(0, 10, 0), 40.0, 34.0)
	_track(62.5, LIFT, Vector3(1.6, 0.4, -5.0), Vector3(0, 1.5, 0), Vector3(1.6, 0.6, 5.0), Vector3(0, 1.5, 0), 44.0)
	# ---- lift: up the cliff to the snow, then the whole climb from above
	_shot(LIFT, 75.5, Vector3(8, 1.5, -6), Vector3(16, 6, -14), Vector3(8, 33, -6), Vector3(22, 30, -22), 52.0)
	_shot(75.5, BUILD2, Vector3(-9, 46, 22), ORB, Vector3(-4, 50, -6), ORB, 46.0, 40.0)
	# ---- second build: walking up with them, cuts every 8 beats
	_cuts(BUILD2, DIP2, 8, [
		[Vector3(4.5, 1.4, 0.0), Vector3(0, 1.4, -1.0), 48.0, "track"],
		[Vector3(0.5, 0.7, -5.0), Vector3(0, 1.6, 0), 50.0, "track"],
		[Vector3(0, 9.0, 8.0), Vector3(0, 0, -8), 50.0, "track"],
		[Vector3(-1.2, 2.0, 3.5), Vector3(0, 3.0, -20), 52.0, "track"],
	], 0)
	# ---- dip: the moon
	_shot(DIP2, BIG, Vector3(0, 2.0, -26), Vector3(0, 2.0, -26) + MOON * 100.0, Vector3(0, 2.4, -27), Vector3(0, 2.4, -27) + MOON * 100.0, 34.0)
	# ---- big: faster cuts (every 4 beats), the volcanoes erupt
	_cuts(BIG, BUILD3, 4, big_set(), 2)
	# ---- build: push up to the tower door, brightening
	_shot(BUILD3, FINAL, Vector3(0, 1.6, -38), Vector3(0, 3.2, -62), Vector3(0, 2.2, -53), Vector3(0, 3.6, -62), 54.0, 44.0)
	# ---- final: a grand orbit round the tower over the void, then cuts
	var orbit: Array = []
	for k in 2:
		var a0 := deg_to_rad(70.0 + 110.0 * k)
		orbit.append(TOWER + Vector3(sin(a0) * 36.0, 16.0 + 4.0 * k, cos(a0) * 36.0))
	_shot(FINAL, 138.0, orbit[0], TOWER + Vector3(0, 18, 0), orbit[1], TOWER + Vector3(0, 22, 0), 50.0)
	_cuts(138.0, OUTRO, 8, [
		[Vector3(0.4, 1.8, 3.6), Vector3(0, 3.2, -20.0), 50.0, "track"],      # behind the trio, up at the tower
		[Vector3(9, 1.0, -47), Vector3(0, 35, -72), 58.0],                    # low hero on the tower
		[Vector3(-72, 60, -150), Vector3(0, 10, -60), 44.0],                  # far out over the void: the whole peak
		[Vector3(15.4, 5.5, -70), Vector3(50, -45, -82), 56.0],               # down into the void
		[Vector3(2.6, 1.5, -4.0), Vector3(0, 1.55, 0), 44.0, "track"],        # their faces
	], 0)
	# ---- outro: pull back and up off the peak, fade out
	_shot(OUTRO, LENGTH, Vector3(0, 3, -40), TOWER + Vector3(0, 18, 0), Vector3(0, 60, 12), TOWER + Vector3(0, 14, 0), 50.0, 46.0)

func _build_events() -> void:
	events = [
		[3.0, func(): create_tween().tween_property(title, "modulate:a", 1.0, 2.0)],
		[10.5, func(): create_tween().tween_property(title, "modulate:a", 0.0, 2.5)],
		[DROP1, func(): _flash(0.75)],
		[DIP, func(): _stand_facing(VISTA_AT, VISTA_AT + Vector3(10, 0, -1))],
		[BUILD2 - 0.05, func(): _place(WALK_B[0], WALK_B[1])],
		[BIG, func(): _flash(0.6); _erupt(0)],
		[BIG + 6.4, func(): _erupt(1)],
		[BIG + 12.8, func(): _erupt(2)],
		[BIG + 19.2, func(): _erupt(0)],
		[BUILD3, func(): _stand_facing(PLAZA_AT, PLAZA_AT + Vector3(0, 0, -10))],
		[BUILD3 + 0.2, func(): create_tween().tween_property(flash, "color:a", 0.35, FINAL - BUILD3 - 0.2).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)],
		[FINAL, func(): _flash(0.9); _erupt(0); _erupt(1); _erupt(2)],
		[FADE_OUT, func(): lv.fade_out(LENGTH - FADE_OUT - 0.6)],
	]

func _flash(a: float) -> void:
	flash.color.a = a
	create_tween().tween_property(flash, "color:a", 0.0, 1.1).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

func _erupt(i: int) -> void:
	if i >= lv.far_volcanoes.size():
		return
	var v: Dictionary = lv.far_volcanoes[i]
	for k in ["fountain", "burst", "puff"]:
		(v[k] as CPUParticles3D).restart()
		(v[k] as CPUParticles3D).emitting = true
	v["heat"] = 1.0

# ---------------------------------------------------------------- per frame
func in_big() -> bool:
	return (t >= DROP1 and t < DIP) or (t >= BIG and t < BUILD3) or (t >= FINAL and t < OUTRO)

func _tick(dt: float) -> void:
	while not events.is_empty() and t >= events[0][0]:
		(events.pop_front()[1] as Callable).call()
	# the orb's heartbeat: a kick on the beat in the big parts, a slow breath otherwise
	while _beat_i < BEATS.size() and BEATS[_beat_i] <= t:
		if in_big() and _beat_i % 2 == 0:
			orb_kick = 1.0
		_beat_i += 1
	orb_kick = maxf(0.0, orb_kick - dt * 2.6)
	orb_light.light_energy = 1.2 + sin(t * 1.3) * 0.3 + orb_kick * 3.5 + (2.0 if t >= FINAL and t < OUTRO else 0.0)
	for v in lv.far_volcanoes:   # crater glow, flaring after an eruption
		v["heat"] = maxf(0.0, float(v["heat"]) - dt * 0.25)
		v["light"].light_energy = 2.0 + float(v["heat"]) * 6.0
	_camera()
	snow.global_position = cam.global_position + Vector3(0, 6, 0)

func _camera() -> void:
	var s := {}
	for sh in shots:
		if t >= sh["t0"] and t < sh["t1"]:
			s = sh
			break
	if s.is_empty():
		s = shots[shots.size() - 1]
	var u := clampf((t - float(s["t0"])) / maxf(0.01, float(s["t1"]) - float(s["t0"])), 0.0, 1.0)
	if s["smooth"]:
		u = u * u * (3.0 - 2.0 * u)
	var p: Vector3 = (s["p0"] as Vector3).lerp(s["p1"], u)
	var l: Vector3 = (s["l0"] as Vector3).lerp(s["l1"], u)
	if s["track"]:   # offsets ride along with the leader (turned with the way they face)
		var lp := _lead()
		var f: Vector3 = lv.leader.get_meta("goal", lp + Vector3(0, 0, -1)) - lp if lv.leader else Vector3(0, 0, -1)
		if lv.leader and not lv.leader.has_meta("goal") and lv.leader.body3d:
			var ry: float = lv.leader.body3d.rotation.y
			f = Vector3(sin(ry), 0, cos(ry))
		f.y = 0.0
		if f.length() < 0.01:
			f = Vector3(0, 0, -1)
		var yaw := atan2(-f.x, -f.z)   # offsets are written for a leader facing -Z
		p = lp + p.rotated(Vector3.UP, yaw)
		l = lp + l.rotated(Vector3.UP, yaw)
	cam.global_position = p
	if not p.is_equal_approx(l):
		cam.look_at(l, Vector3.UP)
	cam.fov = lerpf(s["f0"], s["f1"], u)

# ---------------------------------------------------------------- test pictures (HYMN_SHOTS="30,60,125")
func _test_shots(list: String) -> void:
	lv.fade.color.a = 0.0
	for b in bars:
		b.anchor_bottom = 0.1 if b.anchor_top == 0.0 else b.anchor_bottom
		b.anchor_top = 0.9 if b.anchor_top == 1.0 else b.anchor_top
	for s in list.split(",", false):
		var target := float(s)
		while t < target:   # run the clock forward through the events so the trio are where they'd be
			var step := minf(0.5, target - t)
			t += step
			_tick(step)
			await get_tree().process_frame
		for k in 20:
			_tick(0.016)
			await get_tree().process_frame
		await lv.shot("hymn_%s" % s.replace(".", "_"))
	get_tree().quit()
