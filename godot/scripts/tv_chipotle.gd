# Live interactive Cave Cable TV broadcast: "The Trio Goes to Chipotle" (Ch 55).
# Self-contained Control holding a 960x540 SubViewport (own World3D) + Dialogue on CanvasLayer 96.
# Supports CaveTV.mount() inside the TV frame or standalone TvChipotle.play(lv) on CanvasLayer 95.
extends Control
class_name TvChipotle

signal finished
signal exited

const CH_NUM := 55
const GOLD := Color("#e8b923")
const BADGE_RED := Color(0.92, 0.16, 0.16)

const CRT_SHADER := """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	float scan = 0.88 + 0.12 * sin(uv.y * 540.0 * 3.14159);
	vec2 d = (uv - 0.5) * 2.0;
	float vig = clamp(1.12 - dot(d, d) * 0.22, 0.28, 1.0);
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - scan * vig);
}
"""

const CAMERA_PRESETS := {   # (ebain 11/30 video pass) nobody stands between the lens and the speaker any more
	"cam_wide":   { "pos": Vector3(3.9, 3.1, 4.4), "look": Vector3(-0.5, 0.95, 0.0), "fov": 50.0 },     # high in the front corner: trio + worker    # end of the counter: everyone in profile
	"cam_trio":   { "pos": Vector3(-0.35, 2.3, -0.75), "look": Vector3(-0.2, 1.25, 1.45), "fov": 54.0 },  # behind the counter, over the glass
	"cam_worker": { "pos": Vector3(0.48, 1.6, 2.75), "look": Vector3(0.0, 1.3, -1.08), "fov": 30.0 },   # between Xylo and Skorn
	"cam_lykor":  { "pos": Vector3(-0.85, 2.05, -0.3), "look": Vector3(-1.3, 1.42, 1.4), "fov": 30.0 },
	"cam_skorn":  { "pos": Vector3(0.6, 2.1, -0.3), "look": Vector3(1.0, 1.55, 1.32), "fov": 30.0 },
	"cam_xylo":   { "pos": Vector3(-0.15, 2.05, -0.3), "look": Vector3(-0.38, 1.48, 1.55), "fov": 30.0 },
}

var lv: Node
var _ch_num := CH_NUM
var _standalone_layer: CanvasLayer
var _svp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _cam_base := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_tw: Tween
var _dlg: Dialogue
var _live_dot: Control
var _lower_third: PanelContainer
var _trio := {}      # id -> Node3D (Char3D or Sprite3D fallback)
var _worker: Node3D
var _visor: Node3D
var _counter_top := Vector3(0.0, 1.08, 0.0)
var _muted := false
var _aborted := false
var _user_left := false
var _t := 0.0


class _LiveDot extends Control:
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.42
		draw_circle(size * 0.5, r, BADGE_RED)


## Launch standalone on CanvasLayer 95 (above level fades). Returns when the broadcast finishes or exits.
static func play(level: Node, ch_num := CH_NUM) -> TvChipotle:
	var layer := CanvasLayer.new()
	layer.layer = 95
	level.add_child(layer)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.012, 0.025, 0.98)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(bg)

	var host := AspectRatioContainer.new()
	host.ratio = 16.0 / 9.0
	host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(host)

	var show := TvChipotle.new()
	show._standalone_layer = layer
	host.add_child(show)   # (ebain) in the tree first: _setup aims the camera with look_at
	show._setup(level, ch_num, true)
	await show.run_episode()
	if is_instance_valid(layer):
		layer.queue_free()
	return show


## Mount inside an existing TV screen host (e.g. CaveTV._screen_host). Caller calls run_episode().
static func mount(host: Control, level: Node, ch_num := CH_NUM) -> TvChipotle:
	var show := TvChipotle.new()
	host.add_child(show)
	show._setup(level, ch_num, false)
	return show


func _setup(level: Node, ch_num: int, with_crt: bool) -> void:
	lv = level
	_ch_num = ch_num
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var svp_wrap := SubViewportContainer.new()
	svp_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svp_wrap.stretch = true
	svp_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svp_wrap)

	_svp = SubViewport.new()
	_svp.size = Vector2i(960, 540)
	_svp.own_world_3d = true
	_svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp_wrap.add_child(_svp)

	_build_set()

	if with_crt:
		var crt := ColorRect.new()
		crt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = Shader.new()
		sm.shader.code = CRT_SHADER
		crt.material = sm
		add_child(crt)

	_build_overlay()

	_dlg = Dialogue.new()
	_dlg.layer = 96
	_dlg.can_leave = true
	add_child(_dlg)


func _build_set() -> void:
	_world = Node3D.new()
	_svp.add_child(_world)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.11, 0.10)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.90, 0.84)
	env.ambient_light_energy = 0.68
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.94, 0.86)
	sun.light_energy = 1.05
	sun.rotation_degrees = Vector3(-48, 22, 0)
	sun.shadow_enabled = true
	_world.add_child(sun)

	for lx in [-1.8, 1.8]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.88, 0.72)
		lamp.light_energy = 1.4
		lamp.omni_range = 8.0
		lamp.position = Vector3(lx, 3.3, 0.5)
		_world.add_child(lamp)

	# Room: marble_01 floor + warm Chipotle brick/plaster walls
	var floor_m := Models.mat("marble_01", 2.4, Color(0.86, 0.84, 0.80))
	var wall_m := Models.mat("dark_brick_wall", 2.2, Color(0.72, 0.50, 0.40))
	var wood_m := Models.mat("dark_wood", 1.5, Color(0.42, 0.25, 0.16))
	var steel_m := Util.mat(Color(0.78, 0.81, 0.85), 0.28)
	steel_m.metallic = 0.65

	Models.block(_world, Vector3(0, -0.05, 0.5), Vector3(11.0, 0.1, 9.0), floor_m)
	Models.block(_world, Vector3(0, 2.2, -3.2), Vector3(11.0, 4.4, 0.25), wall_m)
	Models.block(_world, Vector3(-4.8, 2.2, 0.5), Vector3(0.25, 4.4, 8.5), wall_m)
	Models.block(_world, Vector3(4.8, 2.2, 0.5), Vector3(0.25, 4.4, 8.5), wall_m)

	# (11/30) the front of the shop, so close-ups of the trio have a room behind them: wall, windows, door, tables
	Models.block(_world, Vector3(0, -0.05, 4.6), Vector3(11.0, 0.1, 3.0), floor_m)
	Models.block(_world, Vector3(-4.8, 2.2, 4.6), Vector3(0.25, 4.4, 3.2), wall_m)
	Models.block(_world, Vector3(4.8, 2.2, 4.6), Vector3(0.25, 4.4, 3.2), wall_m)
	Models.block(_world, Vector3(0, 0.45, 6.05), Vector3(11.0, 0.9, 0.25), wall_m)
	Models.block(_world, Vector3(0, 3.65, 6.05), Vector3(11.0, 1.5, 0.25), wall_m)
	for wx in [-5.0, -1.9, 1.9, 5.0]:
		Models.block(_world, Vector3(wx, 1.9, 6.05), Vector3(0.5 if absf(wx) < 4.0 else 1.2, 2.0, 0.25), wall_m)
	var win_m := StandardMaterial3D.new()   # bright street through the windows
	win_m.albedo_color = Color(0.72, 0.84, 0.95)
	win_m.emission_enabled = true
	win_m.emission = Color(0.62, 0.76, 0.92)
	win_m.emission_energy_multiplier = 0.8
	for wx in [-3.45, 3.45]:
		Models.block(_world, Vector3(wx, 1.9, 6.12), Vector3(2.6, 2.0, 0.05), win_m)
	Models.block(_world, Vector3(0, 1.9, 6.12), Vector3(3.3, 2.0, 0.05), Util.mat(Color(0.30, 0.20, 0.14), 0.6))   # the door
	var neon := Label3D.new()
	neon.text = "OPEN · NO OUTSIDE CHEESE"
	neon.font_size = 40
	neon.pixel_size = 0.005
	neon.modulate = Color("#ff4f6a")
	neon.outline_size = 6
	neon.outline_modulate = Color(0.25, 0.02, 0.05)
	neon.position = Vector3(3.45, 2.6, 5.98)
	neon.rotation.y = PI
	_world.add_child(neon)
	for t in [[-3.2, 4.3], [3.1, 4.4], [-3.4, 2.4]]:
		Models.place(_world, "round_wooden_table_01", Vector3(t[0], 0, t[1]), 0.0, 0.8)
		Models.place(_world, "bar_chair_round_01", Vector3(t[0] + 0.75, 0, t[1]), -PI / 2.0, 0.9)
		Models.place(_world, "bar_chair_round_01", Vector3(t[0] - 0.75, 0, t[1]), PI / 2.0, 0.9)
	Models.place(_world, "potted_plant_04", Vector3(-4.3, 0, 0.9), 0.0, 1.0)
	Models.place(_world, "potted_plant_04", Vector3(4.3, 0, 5.4), 0.0, 1.0)

	# Back menu board
	var board_m := Util.mat(Color(0.11, 0.08, 0.08), 0.75)
	Models.block(_world, Vector3(0, 2.72, -3.02), Vector3(5.6, 0.82, 0.08), board_m)
	var menu := Label3D.new()
	menu.text = "CHUD-POTLE — BOWLS 10G · GUAC IS EXTRA"
	menu.font_size = 42
	menu.pixel_size = 0.0052
	menu.modulate = Color("#ffd86a")
	menu.outline_modulate = Color(0.08, 0.04, 0.04)
	menu.outline_size = 6
	menu.position = Vector3(0, 2.72, -2.96)
	_world.add_child(menu)

	# Service counter + stainless trim + food line + glass sneeze guard
	Models.block(_world, Vector3(0, 0.52, 0.0), Vector3(5.2, 1.04, 0.95), wood_m)
	Models.block(_world, Vector3(0, 1.06, 0.0), Vector3(5.3, 0.05, 1.02), steel_m)
	Models.block(_world, Vector3(0, 1.11, -0.05), Vector3(4.3, 0.06, 0.68), steel_m)

	var trays := [
		[-1.65, Color(0.95, 0.94, 0.88)],  # rice
		[-1.00, Color(0.36, 0.21, 0.14)],  # beans
		[-0.35, Color(0.76, 0.50, 0.26)],  # chicken
		[0.30,  Color(0.34, 0.72, 0.24)],  # green guac tub
		[0.95,  Color(0.84, 0.18, 0.14)],  # red salsa
		[1.60,  Color(0.95, 0.82, 0.34)],  # cheese
	]
	for t in trays:
		var tm := Util.mat(t[1], 0.55)
		Models.block(_world, Vector3(float(t[0]), 1.15, -0.05), Vector3(0.50, 0.05, 0.50), tm)

	var glass_m := StandardMaterial3D.new()
	glass_m.albedo_color = Color(0.76, 0.90, 0.98, 0.28)
	glass_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_m.roughness = 0.08
	glass_m.metallic = 0.15
	glass_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	Models.block(_world, Vector3(0, 1.38, 0.38), Vector3(4.6, 0.58, 0.03), glass_m)
	Models.block(_world, Vector3(0, 1.68, 0.16), Vector3(4.6, 0.03, 0.48), glass_m)
	for px in [-2.25, 0.0, 2.25]:
		Models.block(_world, Vector3(px, 1.38, 0.38), Vector3(0.04, 0.62, 0.04), steel_m)

	# Trio in front of counter (facing counter / camera)
	var line_spots := [
		["lykor",  Vector3(-1.3, 0.0, 1.4), 1.76, 2.85],    # (11/30) spread out: Xylo used to stand right in front of the worker
		["xylo",   Vector3(-0.38, 0.0, 1.55), 1.84, PI],
		["skorn",  Vector3(1.0,  0.0, 1.32), 1.92, -2.82],
	]
	for sp in line_spots:
		var node := _spawn_actor(sp[0], sp[2])
		node.position = sp[1]
		node.rotation.y = sp[3]
		_trio[sp[0]] = node

	# Goblin worker behind the counter wearing a tiny 2-box visor
	_worker = Node3D.new()
	_worker.position = Vector3(0.0, 0.0, -1.08)
	_world.add_child(_worker)
	var gtex: Texture2D = load("res://assets/characters/goblin.png")
	var gsp := Sprite3D.new()
	gsp.texture = gtex
	gsp.pixel_size = 1.52 / float(gtex.get_height())
	gsp.shaded = false
	gsp.double_sided = true
	gsp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	gsp.offset = Vector2(0, gtex.get_height() / 2.0)
	_worker.add_child(gsp)
	_worker.add_child(Util.blob_shadow(0.55))

	var apron_m := Util.mat(Color(0.56, 0.10, 0.10), 0.7)
	Models.block(_worker, Vector3(0, 0.78, 0.05), Vector3(0.46, 0.52, 0.06), apron_m)

	_visor = Node3D.new()
	_visor.position = Vector3(0, 1.44, 0.06)
	_worker.add_child(_visor)
	var visor_m := Util.mat(Color(0.10, 0.10, 0.12), 0.45)
	Models.block(_visor, Vector3(0, 0.03, -0.02), Vector3(0.32, 0.06, 0.24), visor_m)
	Models.block(_visor, Vector3(0, 0.0, 0.15), Vector3(0.30, 0.025, 0.16), visor_m)

	_cam = Camera3D.new()
	_cam.current = true
	_world.add_child(_cam)
	_apply_cam("cam_wide", true)


func _spawn_actor(id: String, h: float) -> Node3D:
	if Char3D.has_model(id):
		var c := Char3D.new()
		_world.add_child(c)
		c.setup(id, h)
		c.set_fill(Color(0.28, 0.24, 0.20))
		return c
	var root := Node3D.new()
	_world.add_child(root)
	var p := "res://assets/characters/%s.png" % id
	if ResourceLoader.exists(p):
		var tex: Texture2D = load(p)
		var sp := Sprite3D.new()
		sp.texture = tex
		sp.pixel_size = h / float(tex.get_height())
		sp.shaded = false
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.offset = Vector2(0, tex.get_height() / 2.0)
		root.add_child(sp)
	return root


func _build_overlay() -> void:
	# Top-right LIVE badge (simple shapes + ASCII text, zero emoji glyphs)
	var badge := PanelContainer.new()
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -168; badge.offset_right = -18; badge.offset_top = 18; badge.offset_bottom = 52
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.06, 0.04, 0.08, 0.86)
	bsb.border_color = BADGE_RED
	bsb.set_border_width_all(2)
	bsb.set_corner_radius_all(6)
	bsb.content_margin_left = 10; bsb.content_margin_right = 12; bsb.content_margin_top = 4; bsb.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", bsb)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(badge)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 7)
	brow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(brow)

	_live_dot = _LiveDot.new()
	_live_dot.custom_minimum_size = Vector2(14, 14)
	_live_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_live_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brow.add_child(_live_dot)

	var blbl := UITheme.lbl("LIVE · CH. %d" % _ch_num, 15, Color.WHITE, UITheme.head_font())
	blbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brow.add_child(blbl)

	# Brief lower-third broadcast card
	_lower_third = PanelContainer.new()
	_lower_third.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_lower_third.offset_left = 26; _lower_third.offset_right = 470
	_lower_third.offset_top = -126; _lower_third.offset_bottom = -56
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.10, 0.06, 0.16, 0.90)
	lsb.border_color = GOLD
	lsb.border_width_left = 6; lsb.border_width_bottom = 2
	lsb.set_corner_radius_all(4)
	lsb.content_margin_left = 14; lsb.content_margin_right = 14; lsb.content_margin_top = 8; lsb.content_margin_bottom = 8
	_lower_third.add_theme_stylebox_override("panel", lsb)
	_lower_third.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lower_third)

	var lcol := VBoxContainer.new()
	lcol.add_theme_constant_override("separation", 2)
	lcol.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lower_third.add_child(lcol)
	var lt1 := UITheme.lbl("THE TRIO GOES TO CHIPOTLE", 19, Color.WHITE, UITheme.head_font())
	var lt2 := UITheme.lbl("CAVE CABLE LIVE · CHUD-POTLE", 12, GOLD)
	lt1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lt2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_child(lt1)
	lcol.add_child(lt2)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_live_dot):
		_live_dot.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 4.2))
	for id in _trio:
		var n = _trio[id]
		if n is Char3D:
			n.locomote(Vector3.ZERO, delta, true)


## Run the automated broadcast + 2 player dialogue choices until completion or abort.
func run_episode() -> void:
	_aborted = false
	_user_left = false
	if is_instance_valid(_lower_third):
		_lower_third.visible = true
		_lower_third.modulate.a = 1.0
		var ltw: Tween = create_tween()
		ltw.tween_interval(4.0)
		ltw.tween_property(_lower_third, "modulate:a", 0.0, 0.6)
		ltw.finished.connect(func():
			if is_instance_valid(_lower_third):
				_lower_third.visible = false
		)

	if OS.get_environment("TV_CHIPOTLE_TOUR") != "":
		_drive_tour()

	await _dlg.run(_steps(), self)
	_user_left = _dlg.left
	if _user_left:
		exited.emit()
	finished.emit()


## Abort immediately (called when switching away from Ch 55 in CaveTV).
func stop() -> void:
	_aborted = true
	if is_instance_valid(_dlg):
		_dlg.left = true
		_dlg.stop_voice()
		_dlg.hide_box()
		_dlg._picked.emit(-1)
		_dlg._next.emit()
	queue_free()


func set_muted(on: bool) -> void:
	_muted = on
	if is_instance_valid(_dlg):
		_dlg.tts_on = not on
		if on:
			_dlg.stop_voice()


func user_exited() -> bool:
	return _user_left


## Automated `{do: ...}` actions executed by Dialogue during the episode.
func do_action(act: String) -> void:
	if _aborted:
		return
	if CAMERA_PRESETS.has(act):
		await _apply_cam(act, false)
		return
	match act:
		"hop_skorn":
			_hop(_trio.get("skorn"))
			_sfx("sfx_boing", -6.0)
		"hop_lykor":
			_hop(_trio.get("lykor"))
		"fx_sparkle":
			var p: Node3D = _trio.get("lykor")
			if is_instance_valid(p):
				var em := Fx.embers()
				em.position = p.position + Vector3(0, 1.35, 0)
				_world.add_child(em)
			_sfx("sfx_magic", -4.0)
		"sfx_awkward":
			_sfx("sfx_vinyl_awkward", -4.0)
		"cam_skorn_tight":
			var p: Dictionary = CAMERA_PRESETS["cam_skorn"]
			_cam_base = p["pos"].lerp(p["look"], 0.35)
			_cam_look = p["look"]
			if _cam_tw and _cam_tw.is_running():
				_cam_tw.kill()
			var tw: Tween = create_tween().set_parallel(true)
			_cam_tw = tw
			tw.tween_property(_cam, "position", _cam_base, 0.32).set_trans(Tween.TRANS_SINE)
			tw.tween_property(_cam, "fov", 26.0, 0.32).set_trans(Tween.TRANS_SINE)
			_cam.look_at(_cam_look, Vector3.UP)
			await tw.finished
		"fx_fire":
			_sfx("sfx_fire_explosion", -3.0)
			for fx_pos in [Vector3(-0.9, 1.25, 0.25), Vector3(0.0, 1.30, 0.25), Vector3(0.9, 1.25, 0.25)]:
				var fl := Fx.flames(1.1)
				fl.position = fx_pos
				_world.add_child(fl)
				var pf := Fx.poof(Color(0.22, 0.22, 0.22))
				pf.position = fx_pos + Vector3(0, 0.25, 0)
				_world.add_child(pf)
			var shk: Tween = create_tween()
			for k in 6:
				shk.tween_property(_cam, "position", _cam_base + Vector3(randf_range(-0.14, 0.14), randf_range(-0.10, 0.10), 0.0), 0.045)
			shk.tween_property(_cam, "position", _cam_base, 0.05)
			await shk.finished
		"visor_drop":
			if is_instance_valid(_visor):
				var vtw: Tween = create_tween()
				vtw.tween_property(_visor, "position", Vector3(0.15, 1.12, 0.12), 0.22)
				await vtw.finished
		"goblin_leave":
			if is_instance_valid(_worker):
				var wtw: Tween = create_tween()
				wtw.tween_property(_worker, "position:x", 4.6, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				await wtw.finished
		"goblin_cheer":
			_hop(_worker)
			_sfx("sfx_goblin_cheer", -4.0)
		"outro_fade":
			var fade := ColorRect.new()
			fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			fade.color = Color(0, 0, 0, 0)
			fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(fade)
			var ftw: Tween = create_tween()
			ftw.tween_property(fade, "color:a", 1.0, 0.45)
			await ftw.finished


func _apply_cam(key: String, instant: bool) -> void:
	if not is_instance_valid(_cam) or not CAMERA_PRESETS.has(key):
		return
	var p: Dictionary = CAMERA_PRESETS[key]
	_cam_base = p["pos"]
	_cam_look = p["look"]
	if _cam_tw and _cam_tw.is_running():
		_cam_tw.kill()
	if instant:
		_cam.position = _cam_base
		_cam.fov = float(p["fov"])
		_cam.look_at(_cam_look, Vector3.UP)
		return
	_sfx("ui_switch", -10.0)
	var tw: Tween = create_tween().set_parallel(true)
	_cam_tw = tw
	tw.tween_property(_cam, "position", _cam_base, 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cam, "fov", float(p["fov"]), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float):
		if is_instance_valid(_cam):
			_cam.look_at(_cam_look, Vector3.UP)
	, 0.0, 1.0, 0.28)
	await tw.finished


func _hop(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	var tw: Tween = create_tween()
	tw.tween_property(node, "position:y", 0.28, 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", 0.0, 0.13).set_ease(Tween.EASE_IN)


func _sfx(id: String, db := -4.0) -> void:
	if _muted or not is_instance_valid(lv):
		return
	lv.play_sound(id, db)


func _drive_tour() -> void:
	await get_tree().create_timer(0.4).timeout
	var guard := 0
	while is_instance_valid(self) and is_instance_valid(_dlg) and _dlg.active and not _aborted and guard < 120:
		guard += 1
		if not _dlg._choices.is_empty():
			_dlg._picked.emit(0)   # Test Path A (Mog + Burn the Sneeze Guard)
		else:
			if _dlg._typing and _dlg._typing.is_running():
				_dlg._typing.kill()
				_dlg.text_lbl.visible_ratio = 1.0
			_dlg._next.emit()
		await get_tree().create_timer(0.18).timeout


static func _steps() -> Array:
	return [
		# Beat 1 — Entering the Line (Automated)
		{ "do": "cam_wide" },
		{ "who": "narrator", "line": "Live on Cave Cable... The Trio Goes to Chipotle." },   # DRAFT
		{ "do": "cam_worker" },
		{ "who": "goblin", "line": "Welcome to Chud-potle. What can I get started for y'all... folk." },   # DRAFT
		{ "do": "cam_trio" },
		{ "do": "hop_skorn" },
		{ "who": "skorn", "line": "Hold on! Why is a goblin behind the counter?!" },   # DRAFT
		{ "do": "cam_worker" },
		{ "who": "goblin", "line": "Rent went up, mud. I'm the only employed goblin in Chudmoor. Please just order." },   # DRAFT
		{ "do": "cam_xylo" },
		{ "who": "xylo", "line": "Unbelievable. A goblin with a J-O-B. I need to write this in Deloye Lore." },   # DRAFT

		# Choice 1 — How Do You Order?
		{ "choice": [
			{ "text": "Let Lykor mog the worker for free double chicken", "steps": [
				{ "do": "cam_lykor" },
				{ "do": "fx_sparkle" },
				{ "who": "lykor", "line": "Excuse me, folk. You're gonna hook me up with that double chicken, right?" },   # DRAFT
				{ "do": "cam_worker" },
				{ "who": "goblin", "line": "Yo... his jawline is insane. Yeah, bet. Take the whole pan, bro." },   # DRAFT
				{ "do": "cam_trio" },
				{ "do": "hop_lykor" },
				{ "who": "lykor", "line": "Works every time.", "voice": "none" },   # DRAFT
			] },
			{ "text": "Let Xylo ask about the ancient lore of the Red Salsa", "steps": [
				{ "do": "cam_trio" },
				{ "who": "xylo", "line": "Tell me, scribe of the counter—does this crimson salsa hail from the ashes of Caelid?" },   # DRAFT
				{ "do": "cam_worker" },
				{ "do": "sfx_awkward" },
				{ "who": "goblin", "line": "Folk, it comes out of a plastic bag in the back. There are six rats behind you." },   # DRAFT
				{ "do": "cam_trio" },
				{ "who": "xylo", "line": "Fascinating. Truly deep lore." },   # DRAFT
			] },
			{ "text": "Let Skorn order normally", "steps": [
				{ "do": "cam_skorn" },
				{ "who": "skorn", "line": "Put everything in the bowl. Double meat. Double cheese. And light it on fire." },   # DRAFT
				{ "do": "cam_worker" },
				{ "who": "goblin", "line": "I'm not lighting your bowl on fire, big bro." },   # DRAFT
			] },
		] },

		# Beat 2 — The Guac Crisis (Automated)
		{ "do": "cam_worker" },
		{ "who": "goblin", "line": "Aight, you want guac on that? Just so you know... guac is extra." },   # DRAFT
		{ "do": "cam_skorn_tight" },
		{ "who": "skorn", "line": "What did you just say to me?" },   # DRAFT
		{ "do": "cam_worker" },
		{ "who": "goblin", "line": "Three gold extra. Corporate policy." },   # DRAFT

		# Choice 2 — Handle "Guac Is Extra"
		{ "choice": [
			{ "text": "Crash out and set the sneeze guard on fire", "steps": [
				{ "do": "cam_skorn" },
				{ "do": "hop_skorn" },
				{ "who": "skorn", "line": "THREE GOLD?! Nah, I'm burning this whole bit down!" },   # DRAFT
				{ "do": "cam_wide" },
				{ "do": "fx_fire" },
				{ "do": "cam_worker" },
				{ "do": "visor_drop" },
				{ "who": "goblin", "line": "You know what? I'm hella bad for J-O-B anyway. I quit." },   # DRAFT
				{ "do": "goblin_leave" },
				{ "do": "cam_trio" },
				{ "who": "lykor", "line": "Bro, we didn't even get our bowls!" },   # DRAFT
			] },
			{ "text": "Pay with a Half-Eaten Casino Cracker", "steps": [
				{ "do": "cam_trio" },
				{ "who": "xylo", "line": "Will you accept... one half-eaten cracker from Rat Hawk Casino?" },   # DRAFT
				{ "do": "cam_worker" },
				{ "do": "sfx_awkward" },
				{ "who": "goblin", "line": "Man, I make four gold an hour. Take the guac and leave." },   # DRAFT
				{ "do": "cam_skorn" },
				{ "do": "hop_skorn" },
				{ "who": "skorn", "line": "Bet! Best customer service in Chudmoor!" },   # DRAFT
			] },
			{ "text": "Walk out and go to Metocy Mart instead", "steps": [
				{ "do": "cam_trio" },
				{ "who": "lykor", "line": "Nah, this place is mid. Let's go see what Dulbers has." },   # DRAFT
				{ "who": "skorn", "line": "He doesn't even sell food!" },   # DRAFT
				{ "do": "cam_worker" },
				{ "do": "goblin_cheer" },
				{ "who": "goblin", "line": "Finally! Have a mid day, folk!" },   # DRAFT
			] },
		] },

		# Outro
		{ "do": "cam_wide" },
		{ "who": "narrator", "line": "Stay tuned for more live Cave Cable programming." },   # DRAFT
		{ "do": "outro_fade" },
	]
