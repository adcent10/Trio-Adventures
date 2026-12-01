# Live interactive Cave Cable TV broadcast: "Goblin Tank: Chudmoor Edition" (Ch 77).
# Self-contained Control holding a 960x540 SubViewport (own World3D) + Dialogue on CanvasLayer 96.
# Supports CaveTV.mount() inside the TV frame or standalone TvGoblinTank.play(lv) on CanvasLayer 95.
extends Control
class_name TvGoblinTank

signal finished
signal exited

const CH_NUM := 77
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

const CAMERA_PRESETS := {
	"cam_wide":    { "pos": Vector3(0.2, 2.55, 5.45), "look": Vector3(0.0, 1.05, -0.45), "fov": 52.0 },
	"cam_doors":   { "pos": Vector3(0.45, 1.65, 1.45), "look": Vector3(0.0, 1.15, -3.50), "fov": 44.0 },
	"cam_pitcher": { "pos": Vector3(0.55, 1.55, 1.85), "look": Vector3(0.0, 1.18, -0.45), "fov": 38.0 },
	"cam_sharks":  { "pos": Vector3(0.0, 1.85, -1.65), "look": Vector3(0.0, 1.05, 2.15), "fov": 54.0 },
	"cam_king":    { "pos": Vector3(-1.45, 1.52, -0.15), "look": Vector3(-2.60, 1.12, 2.15), "fov": 36.0 },
	"cam_trio":    { "pos": Vector3(0.0, 1.62, -0.45), "look": Vector3(0.0, 1.15, 2.15), "fov": 44.0 },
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

var _door_l: Node3D
var _door_r: Node3D
var _sharks := {}     # king, lykor, xylo, skorn, chief
var _goblin: Node3D
var _dulbers: Node3D
var _charis: Node3D
var _mattias: Node3D
var _bouncer_l: Node3D
var _bouncer_r: Node3D
var _king_base_y := 0.25

var _muted := false
var _aborted := false
var _user_left := false
var _t := 0.0


class _LiveDot extends Control:
	func _draw() -> void:
		var r := minf(size.x, size.y) * 0.42
		draw_circle(size * 0.5, r, BADGE_RED)


## Launch standalone on CanvasLayer 95 (above level fades). Returns when the broadcast finishes or exits.
static func play(level: Node, ch_num := CH_NUM) -> TvGoblinTank:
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

	var show := TvGoblinTank.new()
	show._standalone_layer = layer
	host.add_child(show)   # (ebain) in the tree first: _setup aims the camera with look_at
	show._setup(level, ch_num, true)
	await show.run_episode()
	if is_instance_valid(layer):
		layer.queue_free()
	return show


## Mount inside an existing TV screen host (e.g. CaveTV._screen_host). Caller calls run_episode().
static func mount(host: Control, level: Node, ch_num := CH_NUM) -> TvGoblinTank:
	var show := TvGoblinTank.new()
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
	env.background_color = Color(0.05, 0.07, 0.14)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.82, 0.96)
	env.ambient_light_energy = 0.52
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)

	var fill := DirectionalLight3D.new()
	fill.light_color = Color(0.95, 0.94, 1.0)
	fill.light_energy = 0.82
	fill.rotation_degrees = Vector3(-45, 18, 0)
	fill.shadow_enabled = true
	_world.add_child(fill)

	# Dramatic blue + gold Shark Tank SpotLight3D beams
	for spec in [
		[Vector3(-2.6, 4.2, -0.5), Vector3(0.0, 0.8, -0.4), Color(0.24, 0.56, 1.0), 3.6],
		[Vector3(2.6, 4.2, -0.5),  Vector3(0.0, 0.8, -0.4), Color(0.24, 0.56, 1.0), 3.6],
		[Vector3(0.0, 4.4, 0.6),   Vector3(0.0, 0.9, 2.0),  Color(1.0, 0.82, 0.34), 4.0],
	]:
		var sl := SpotLight3D.new()
		sl.position = spec[0]
		sl.light_color = spec[2]
		sl.light_energy = spec[3]
		sl.spot_range = 10.0
		sl.spot_angle = 36.0
		_world.add_child(sl)
		sl.look_at(spec[1], Vector3.UP)

	var wood_m := Models.mat("dark_wood", 2.0, Color(0.44, 0.28, 0.18))
	var carpet_m := Models.mat("floral_jacquard", 1.8, Color(0.78, 0.26, 0.28))
	var floor_m := Models.mat("dark_wood", 2.6, Color(0.22, 0.16, 0.14))
	var brass_m := Util.mat(Color(0.88, 0.72, 0.26), 0.25)
	brass_m.metallic = 0.75

	# Studio floor, carpet runner, paneled walls + double doors
	Models.block(_world, Vector3(0, -0.05, -0.2), Vector3(12.0, 0.1, 10.0), floor_m)
	Models.block(_world, Vector3(0, 0.015, -0.8), Vector3(2.2, 0.02, 6.2), carpet_m)
	Models.block(_world, Vector3(-3.6, 2.2, -3.9), Vector3(4.8, 4.4, 0.25), wood_m)
	Models.block(_world, Vector3(3.6, 2.2, -3.9), Vector3(4.8, 4.4, 0.25), wood_m)
	Models.block(_world, Vector3(0.0, 3.6, -3.9), Vector3(2.4, 1.6, 0.25), wood_m)
	Models.block(_world, Vector3(-5.8, 2.2, 0.0), Vector3(0.25, 4.4, 9.0), wood_m)
	Models.block(_world, Vector3(5.8, 2.2, 0.0), Vector3(0.25, 4.4, 9.0), wood_m)

	_door_l = _build_door(Vector3(-1.12, 0.0, -3.82), 0.56, wood_m, brass_m)
	_door_r = _build_door(Vector3(1.12, 0.0, -3.82), -0.56, wood_m, brass_m)

	# 5 ArmChair_01 seats + small CoffeeTable_01 side tables
	var shark_xs := [-2.6, -1.3, 0.0, 1.3, 2.6]
	for i in shark_xs.size():
		var cx: float = shark_xs[i]
		Models.place(_world, "ArmChair_01", Vector3(cx, 0.0, 2.15), PI, 1.05)
		Models.place(_world, "CoffeeTable_01", Vector3(cx + 0.58, 0.0, 1.65), 0.0, 0.42)

	# 5 Sharks: King Nibsworth III | Lykor | Xylo | Skorn | Chief Bogdrinker
	_sharks["king"] = _spawn_card("rat_king", 1.25, Vector3(-2.6, _king_base_y, 2.10))
	for pair in [["lykor", -1.3, 1.72], ["xylo", 0.0, 1.80], ["skorn", 1.3, 1.88]]:
		var c := _spawn_actor(pair[0], pair[2])
		c.position = Vector3(pair[1], 0.0, 2.08)
		c.rotation.y = PI
		if c is Char3D:
			c.set_sitting(true)
		_sharks[pair[0]] = c
	_sharks["chief"] = _spawn_card("goblin_chief", 1.35, Vector3(2.6, 0.22, 2.10))
	var crown_m := Util.mat(GOLD, 0.22)
	crown_m.metallic = 0.85
	Models.block(_sharks["chief"], Vector3(0.0, 1.38, 0.05), Vector3(0.30, 0.14, 0.30), crown_m)

	# 3 Pitchers (parked behind closed double doors until their turn)
	_goblin = _spawn_card("goblin", 1.45, Vector3(0, 0, -4.8))
	var mug_m := Util.mat(Color(0.45, 0.28, 0.14), 0.7)
	var foam_m := Util.mat(Color(0.98, 0.95, 0.82), 0.6)
	var cyl := CylinderMesh.new(); cyl.top_radius = 0.11; cyl.bottom_radius = 0.10; cyl.height = 0.24
	Util.add_mesh(_goblin, cyl, mug_m, Vector3(0.32, 0.82, 0.14))
	var fcyl := CylinderMesh.new(); fcyl.top_radius = 0.115; fcyl.bottom_radius = 0.11; fcyl.height = 0.06
	Util.add_mesh(_goblin, fcyl, foam_m, Vector3(0.32, 0.96, 0.14))

	_dulbers = _spawn_card("dulbers", 1.75, Vector3(0, 0, -4.8))
	var pill_m := StandardMaterial3D.new()
	pill_m.albedo_color = Color(0.68, 0.28, 0.95)
	pill_m.emission_enabled = true
	pill_m.emission = Color(0.55, 0.15, 0.90)
	pill_m.emission_energy_multiplier = 2.0
	var pm := SphereMesh.new(); pm.radius = 0.08; pm.height = 0.14
	Util.add_mesh(_dulbers, pm, pill_m, Vector3(0.30, 0.96, 0.18))

	_charis = _spawn_card("charis", 1.78, Vector3(0, 0, -4.8))
	var blue_m := StandardMaterial3D.new()
	blue_m.albedo_color = Color(0.20, 0.75, 1.0)
	blue_m.emission_enabled = true
	blue_m.emission = Color(0.15, 0.68, 1.0)
	blue_m.emission_energy_multiplier = 2.6
	var tum := CylinderMesh.new(); tum.top_radius = 0.09; tum.bottom_radius = 0.075; tum.height = 0.24
	Util.add_mesh(_charis, tum, blue_m, Vector3(0.30, 0.95, 0.18))

	# Cameos (off-stage until needed)
	_bouncer_l = _spawn_card("casino_staff_bouncer", 1.72, Vector3(-4.4, 0, -0.5))
	_bouncer_r = _spawn_card("casino_staff_bouncer", 1.72, Vector3(4.4, 0, -0.5))
	_mattias = _spawn_card("mattias", 1.85, Vector3(0.9, 0, -1.6))
	_mattias.visible = false
	_goblin.visible = false
	_dulbers.visible = false
	_charis.visible = false
	_bouncer_l.visible = false
	_bouncer_r.visible = false

	_cam = Camera3D.new()
	_cam.current = true
	_world.add_child(_cam)
	_apply_cam("cam_wide", true)


func _build_door(hinge_pos: Vector3, leaf_offset_x: float, wood_m: Material, brass_m: Material) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = hinge_pos
	_world.add_child(pivot)
	Models.block(pivot, Vector3(leaf_offset_x, 1.4, 0.0), Vector3(1.10, 2.8, 0.10), wood_m)
	Models.block(pivot, Vector3(leaf_offset_x * 1.7, 1.32, 0.08), Vector3(0.08, 0.26, 0.06), brass_m)
	return pivot


func _spawn_actor(id: String, h: float) -> Node3D:
	if Char3D.has_model(id):
		var c := Char3D.new()
		_world.add_child(c)
		c.setup(id, h)
		c.set_fill(Color(0.24, 0.26, 0.34))
		return c
	return _spawn_card(id, h, Vector3.ZERO)


func _spawn_card(id: String, h: float, pos: Vector3) -> Node3D:
	var root := Node3D.new()
	root.position = pos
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
	root.add_child(Util.blob_shadow(0.5))
	return root


func _build_overlay() -> void:
	var badge := PanelContainer.new()
	badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	badge.offset_left = -168; badge.offset_right = -18; badge.offset_top = 18; badge.offset_bottom = 52
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.05, 0.06, 0.12, 0.88)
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

	_lower_third = PanelContainer.new()
	_lower_third.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_lower_third.offset_left = 26; _lower_third.offset_right = 520
	_lower_third.offset_top = -126; _lower_third.offset_bottom = -56
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.06, 0.10, 0.22, 0.92)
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
	var lt1 := UITheme.lbl("GOBLIN TANK: CHUDMOOR EDITION", 18, Color.WHITE, UITheme.head_font())
	var lt2 := UITheme.lbl("RAT HAWK BASEMENT LIVE · SHARK PANEL", 12, GOLD)
	lt1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lt2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lcol.add_child(lt1)
	lcol.add_child(lt2)


func _process(delta: float) -> void:
	_t += delta
	if is_instance_valid(_live_dot):
		_live_dot.modulate.a = 0.45 + 0.55 * (0.5 + 0.5 * sin(_t * 4.2))
	for id in _sharks:
		var n = _sharks[id]
		if n is Char3D:
			n.locomote(Vector3.ZERO, delta, true)


## Run the automated 3-pitch broadcast until completion or abort.
func run_episode() -> void:
	_aborted = false
	_user_left = false
	if is_instance_valid(_lower_third):
		_lower_third.visible = true
		_lower_third.modulate.a = 1.0
		var ltw: Tween = create_tween()
		ltw.tween_interval(4.2)
		ltw.tween_property(_lower_third, "modulate:a", 0.0, 0.6)
		ltw.finished.connect(func():
			if is_instance_valid(_lower_third):
				_lower_third.visible = false
		)

	if OS.get_environment("TV_GOBLIN_TANK_TOUR") != "":
		_drive_tour()

	await _dlg.run(_steps(), self)
	_user_left = _dlg.left
	if _user_left:
		exited.emit()
	finished.emit()


## Abort immediately (called when switching off Ch 77 in CaveTV).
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
		"enter_goblin":
			await _pitcher_enter(_goblin, false)
		"leave_goblin_sad":
			await _pitcher_exit(_goblin, false)
		"leave_goblin_hyped":
			_hop(_goblin)
			_sfx("sfx_goblin_cheer", -4.0)
			await _pitcher_exit(_goblin, true)
		"enter_dulbers":
			var pf := Fx.poof(Color(0.65, 0.25, 0.88))
			pf.position = Vector3(0, 1.0, -3.2)
			_world.add_child(pf)
			_sfx("sfx_magic", -4.0)
			await _pitcher_enter(_dulbers, false)
		"enter_charis":
			await _pitcher_enter(_charis, false)
		"sfx_buzzer":
			_sfx("f80_horn", -5.0)
		"fx_drag_dulbers":
			_bouncer_l.visible = true
			_bouncer_r.visible = true
			_bouncer_l.position = Vector3(-3.6, 0, -0.5)
			_bouncer_r.position = Vector3(3.6, 0, -0.5)
			var tw_in: Tween = create_tween().set_parallel(true)
			tw_in.tween_property(_bouncer_l, "position", Vector3(-0.75, 0, -0.45), 0.35)
			tw_in.tween_property(_bouncer_r, "position", Vector3(0.75, 0, -0.45), 0.35)
			await tw_in.finished
			await _set_doors(true)
			var tw_out: Tween = create_tween().set_parallel(true)
			tw_out.tween_property(_dulbers, "position:z", -4.8, 0.85)
			tw_out.tween_property(_bouncer_l, "position:z", -4.8, 0.85)
			tw_out.tween_property(_bouncer_r, "position:z", -4.8, 0.85)
			await tw_out.finished
			_dulbers.visible = false
			_bouncer_l.visible = false
			_bouncer_r.visible = false
			await _set_doors(false)
		"fx_fire":
			_sfx("sfx_fire_explosion", -3.0)
			for fpos in [Vector3(-0.7, 0.4, -0.6), Vector3(0.0, 0.4, -0.8), Vector3(0.7, 0.4, -0.6)]:
				var fl := Fx.flames(1.2)
				fl.position = fpos
				_world.add_child(fl)
			await _pitcher_exit(_dulbers, true)
		"fx_mattias_poof":
			_mattias.position = Vector3(1.1, 0, -1.2)
			_mattias.visible = true
			var mpf := Fx.poof(Color(0.25, 0.58, 1.0))
			mpf.position = _mattias.position + Vector3(0, 1.0, 0)
			_world.add_child(mpf)
			_sfx("sfx_magic", -3.0)
			await get_tree().create_timer(0.35).timeout
		"leave_dulbers_fast":
			await _pitcher_exit(_dulbers, true)
		"fx_king_float":
			var glow := Fx.embers()
			glow.position = _sharks["king"].position + Vector3(0, 0.8, 0)
			_world.add_child(glow)
			_sfx("sfx_magic", -4.0)
			var tw: Tween = create_tween()
			tw.tween_property(_sharks["king"], "position:y", _king_base_y + 0.6, 0.85).set_trans(Tween.TRANS_SINE)
			await tw.finished
		"outro_fade":
			var fade := ColorRect.new()
			fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			fade.color = Color(0, 0, 0, 0)
			fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(fade)
			var ftw: Tween = create_tween()
			ftw.tween_property(fade, "color:a", 1.0, 0.45)
			await ftw.finished


func _set_doors(open: bool) -> void:
	var tw: Tween = create_tween().set_parallel(true)
	tw.tween_property(_door_l, "rotation:y", -1.25 if open else 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_door_r, "rotation:y", 1.25 if open else 0.0, 0.32).set_trans(Tween.TRANS_SINE)
	await tw.finished


func _pitcher_enter(node: Node3D, fast: bool) -> void:
	await _set_doors(true)
	node.position = Vector3(0, 0, -4.4)
	node.visible = true
	var tw: Tween = create_tween()
	tw.tween_property(node, "position:z", -0.45, 0.5 if fast else 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await tw.finished
	await _set_doors(false)


func _pitcher_exit(node: Node3D, fast: bool) -> void:
	await _set_doors(true)
	var tw: Tween = create_tween()
	tw.tween_property(node, "position:z", -4.8, 0.45 if fast else 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	node.visible = false
	await _set_doors(false)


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
	tw.tween_method(func(_a: float):
		if is_instance_valid(_cam):
			_cam.look_at(_cam_look, Vector3.UP)
	, 0.0, 1.0, 0.28)
	await tw.finished


func _hop(node: Node3D) -> void:
	if not is_instance_valid(node):
		return
	var y0 := node.position.y
	var tw: Tween = create_tween()
	tw.tween_property(node, "position:y", y0 + 0.28, 0.11).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "position:y", y0, 0.13).set_ease(Tween.EASE_IN)


func _sfx(id: String, db := -4.0) -> void:
	if _muted or not is_instance_valid(lv):
		return
	lv.play_sound(id, db)


func _drive_tour() -> void:
	await get_tree().create_timer(0.4).timeout
	var guard := 0
	while is_instance_valid(self) and is_instance_valid(_dlg) and _dlg.active and not _aborted and guard < 150:
		guard += 1
		if not _dlg._choices.is_empty():
			_dlg._picked.emit(0)   # Test Path A across all 3 pitches (incl. King floating!)
		else:
			if _dlg._typing and _dlg._typing.is_running():
				_dlg._typing.kill()
				_dlg.text_lbl.visible_ratio = 1.0
			_dlg._next.emit()
		await get_tree().create_timer(0.18).timeout


static func _steps() -> Array:
	return [
		# Intro (Automated)
		{ "do": "cam_wide" },
		{ "who": "narrator", "line": "Live from the Rat Hawk basement... welcome to Goblin Tank: Chudmoor Edition." },   # DRAFT
		{ "do": "cam_king" },
		{ "who": "rat_king", "line": "Five legends. Zero real businesses. Send in the first idiot." },   # DRAFT

		# Pitch 1 — Unemployed Goblin (Beezy)
		{ "do": "cam_doors" },
		{ "do": "enter_goblin" },
		{ "do": "cam_pitcher" },
		{ "who": "goblin", "line": "Yo. Seeking five hundred thousand gold for two percent of my invention... Beezy." },   # DRAFT
		{ "do": "cam_sharks" },
		{ "who": "chief", "line": "Folk, you literally stole that warm beer from my hut." },   # DRAFT
		{ "do": "cam_pitcher" },
		{ "who": "goblin", "line": "I quit looking for a job just to invent this, Chief! My whole village is hella bad for J-O-B!" },   # DRAFT

		{ "choice": [
			{ "text": "\"You're cooked. Get out.\" (King Nibsworth hits buzzer)", "steps": [
				{ "do": "cam_king" },
				{ "do": "sfx_buzzer" },
				{ "who": "rat_king", "line": "Half a million for a lukewarm mug? Get off my carpet." },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "who": "goblin", "line": "Aight... y'all hiring though?" },   # DRAFT
				{ "do": "leave_goblin_sad" },
			] },
			{ "text": "Skorn steals the Beezy and invests 1 gold", "steps": [
				{ "do": "cam_trio" },
				{ "who": "skorn", "line": "Deal! One gold for ninety-nine percent! Hand that bih over!" },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "who": "goblin", "line": "Bet! I'm a founder now, mud!" },   # DRAFT
				{ "do": "leave_goblin_hyped" },
			] },
			{ "text": "Lykor roasts it for not being conditioner", "steps": [
				{ "do": "cam_trio" },
				{ "who": "lykor", "line": "Does it help my jawline? No. Does it condition my hair? No. I'm out." },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "who": "goblin", "line": "Tough crowd, folk." },   # DRAFT
				{ "do": "leave_goblin_sad" },
			] },
		] },

		# Pitch 2 — Dulbers Frint (Midtocy)
		{ "do": "cam_doors" },
		{ "do": "enter_dulbers" },
		{ "do": "cam_pitcher" },
		{ "who": "dulbers", "line": "Hey guys, it's your boy Dulbers Frint! One million gold for five percent of one hundred percent real... metocy. No refunds." },   # DRAFT
		{ "do": "cam_trio" },
		{ "who": "xylo", "line": "Chapter eight thousand seven hundred eighty-four, section B twelve. True metocy is dry and blue. Never moist! This is midtocy!" },   # DRAFT
		{ "do": "cam_pitcher" },
		{ "who": "dulbers", "line": "Look, y'all could either invest or get the fuck out my pitch, doe! Fo' I call up Dulbmeethus!" },   # DRAFT

		{ "choice": [
			{ "text": "Call Rat Security", "steps": [
				{ "do": "cam_king" },
				{ "do": "sfx_buzzer" },
				{ "who": "rat_king", "line": "Security! Throw this demon out my cave!" },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "do": "fx_drag_dulbers" },
				{ "who": "dulbers", "line": "Y'all are cooked! No refunds!" },   # DRAFT
			] },
			{ "text": "Let Skorn burn the set", "steps": [
				{ "do": "cam_trio" },
				{ "who": "skorn", "line": "I'm burning this whole studio down!" },   # DRAFT
				{ "do": "cam_wide" },
				{ "do": "fx_fire" },
				{ "do": "cam_king" },
				{ "who": "rat_king", "line": "Somebody get a bucket before the Wheel Rat blacks us out!" },   # DRAFT
			] },
			{ "text": "Call his bluff (Metocin Mattias appears)", "steps": [
				{ "do": "cam_pitcher" },
				{ "do": "fx_mattias_poof" },
				{ "who": "mattias", "line": "You had called?" },   # DRAFT
				{ "who": "dulbers", "line": "Oh, hell no. I'm out!" },   # DRAFT
				{ "do": "leave_dulbers_fast" },
			] },
		] },

		# Pitch 3 — Charis (Metocy Juice)
		{ "do": "cam_doors" },
		{ "do": "enter_charis" },
		{ "do": "cam_pitcher" },
		{ "who": "charis", "line": "Yo, what's good sharks. One million gold for ten percent of... Metocy Juice. I blended Beezy with real blue metocy. Dat bih compy." },   # DRAFT
		{ "do": "cam_sharks" },
		{ "who": "chief", "line": "Wait... you combined the first two pitches?" },   # DRAFT
		{ "do": "cam_king" },
		{ "who": "rat_king", "line": "Now you got my attention." },   # DRAFT

		{ "choice": [
			{ "text": "King Nibsworth takes a sip (\"Bet, here we go, folk.\")", "steps": [
				{ "do": "cam_king" },
				{ "who": "rat_king", "line": "Bet, here we go, folk.", "voice": "none" },   # DRAFT
				{ "do": "fx_king_float" },
				{ "who": "rat_king", "line": "Whoa... I can see my casino royalties in the fourth dimension. Two million gold! Deal!" },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "who": "charis", "line": "Bet. Let's shake on it, mud." },   # DRAFT
			] },
			{ "text": "Offer him a spot at the Cheddar Slots instead", "steps": [
				{ "do": "cam_king" },
				{ "who": "rat_king", "line": "Forget equity. I'll give you unlimited chips and your own Cheddar Slot machine." },   # DRAFT
				{ "do": "cam_pitcher" },
				{ "who": "charis", "line": "Deadahh? Say less, folk. I'm parked out front anyway." },   # DRAFT
			] },
			{ "text": "Metocin Mattias outbids everyone", "steps": [
				{ "do": "cam_pitcher" },
				{ "do": "fx_mattias_poof" },
				{ "who": "mattias", "line": "I will take one hundred percent. For the beezy." },   # DRAFT
				{ "do": "cam_trio" },
				{ "who": "lykor", "line": "Pops, what are you even doing here?!" },   # DRAFT
			] },
		] },

		# Outro
		{ "do": "cam_wide" },
		{ "who": "narrator", "line": "Another completely normal night on Goblin Tank: Chudmoor Edition." },   # DRAFT
		{ "do": "outro_fade" },
	]
