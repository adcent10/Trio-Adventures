# Charis's house (Asar 11/28): things you can look at up close.
#  - The collector shelf: E → the camera glides in and the room blurs around it (like the OG Metocy). Move the mouse:
#    the item under it gets a white outline and lifts a little. Click it → it opens big in its own little stage:
#    drag to spin it, scroll to zoom, Esc to put it back. The card and the anime girls get a line from Charis.
#  - The PC: E → the camera glides to the monitors and his desktop comes up (wallpaper, icons, taskbar with the real
#    clock). Double-click: the music app (track list, play/pause, skip, seek, shuffle, repeat, volume), notes.txt,
#    This PC, the Recycle Bin, and a folder he really doesn't want you opening.
# mart.gd makes one of these per look (CharisInspect.new(), add_child, await shelf()/pc(), queue_free).
class_name CharisInspect
extends Node

const RS := preload("res://scripts/ruins_script.gd")

const FOCUS_BLUR := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform vec2 center = vec2(0.5);
uniform vec2 radius = vec2(0.3, 0.42);
uniform float amount = 0.0;
uniform float dim = 0.0;
void fragment() {
	float d = length((SCREEN_UV - center) / radius);
	float m = clamp(smoothstep(0.75, 1.35, d) * amount + dim, 0.0, 1.0);
	vec3 sharp = texture(screen_tex, SCREEN_UV).rgb;
	vec2 px = SCREEN_PIXEL_SIZE * 3.0;
	vec3 c = vec3(0.0);
	float w = 0.0;
	for (int x = -4; x <= 4; x++) {
		for (int y = -4; y <= 4; y++) {
			float k = exp(-float(x * x + y * y) / 10.0);
			c += texture(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px).rgb * k;
			w += k;
		}
	}
	COLOR = vec4(mix(sharp, c / w * 0.72, m), 1.0);
}
"""

# white rim around whatever the mouse is over (an inverted hull drawn on top of the item's own meshes)
const OUTLINE := """
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float grow = 0.005;   // meters, whatever the model's scale
void vertex() {
	VERTEX += NORMAL * grow / max(length(MODEL_MATRIX[0].xyz), 0.0001);
}
void fragment() {
	ALBEDO = vec3(1.0);
}
"""

const WALLPAPER := """
shader_type canvas_item;
void fragment() {
	vec2 uv = UV;
	vec3 deep = vec3(0.02, 0.04, 0.14);
	vec3 sky = vec3(0.06, 0.32, 0.78);
	vec3 c = mix(deep, sky, smoothstep(0.0, 1.0, 1.0 - uv.y * 0.8 + 0.15 * sin(uv.x * 2.0 + TIME * 0.04)));
	float r1 = exp(-pow((uv.y - 0.56 - 0.17 * sin(uv.x * 3.1 + 0.4 + TIME * 0.03)) * 7.0, 2.0));
	float r2 = exp(-pow((uv.y - 0.64 - 0.11 * sin(uv.x * 2.3 + 2.1 - TIME * 0.025)) * 11.0, 2.0));
	float r3 = exp(-pow((uv.y - 0.48 - 0.2 * sin(uv.x * 1.7 + 4.0)) * 16.0, 2.0));
	c += vec3(0.25, 0.6, 1.0) * r1 * 0.85 + vec3(0.65, 0.4, 1.0) * r2 * 0.6 + vec3(0.9, 0.95, 1.0) * r3 * 0.25;
	COLOR = vec4(c, 1.0);
}
"""

const ALBUM_ART := """
shader_type canvas_item;
uniform float seed = 0.0;
uniform float playing = 0.0;
void fragment() {
	vec2 p = UV - 0.5;
	float a = atan(p.y, p.x);
	float r = length(p);
	float t = TIME * 0.4 * playing + seed * 7.0;
	float w = sin(r * 22.0 - t * 3.0 + sin(a * 3.0 + t) * 2.0);
	vec3 c = 0.5 + 0.5 * cos(vec3(0.0, 2.1, 4.2) + seed * 3.0 + w * 1.4 + r * 4.0);
	c = mix(c, vec3(0.05, 0.02, 0.1), smoothstep(0.42, 0.7, r));
	COLOR = vec4(c, 1.0);
}
"""

# Tame Impala's popular songs (Asar 11/28). The audio files go in res://assets/music/charis_pc/<file> (not included:
# they're real records). A track without its file still shows and "plays" silently with a note.
# 4th field: the album version's real length in seconds (Asar 12/02), used when the audio file isn't there.
const TRACKS := [
	["The Less I Know the Better", "Currents", "the_less_i_know_the_better", 218.0],
	["Let It Happen", "Currents", "let_it_happen", 467.0],
	["Mind Mischief", "Lonerism", "mind_mischief", 271.0],
	["Borderline", "The Slow Rush", "borderline", 237.0],
	["Eventually", "Currents", "eventually", 319.0],
	["New Person, Same Old Mistakes", "Currents", "new_person_same_old_mistakes", 363.0],
	["Elephant", "Lonerism", "elephant", 211.0],
	["Lost in Yesterday", "The Slow Rush", "lost_in_yesterday", 249.0],
	["Breathe Deeper", "The Slow Rush", "breathe_deeper", 372.0],
	["Apocalypse Dreams", "Lonerism", "apocalypse_dreams", 356.0],
]
const MUSIC_DIR := "res://assets/music/charis_pc/"
const PICS_DIR := "res://assets/images/f80_pics/"
const FAKE_LEN := 210.0   # fallback if a track has no length listed

var lv: Level
var layer: CanvasLayer
var blur: ColorRect
var blur_mat: ShaderMaterial
var hint: Label
var _saved := {}
var _hidden: Array = []
var _focus := Vector3.ZERO
var _mode := ""             # "shelf" / "item" / "pc"
var _done := false
var _outline: ShaderMaterial
var _items: Array = []      # [node, id, name, base_transform]
var _hover := -1
var _said := {}
var _t := 0.0
# item view
var _view_root: Control
var _pivot: Node3D
var _view_cam: Camera3D
var _cam_dist := 1.0
var _dragging := false
# pc
var _desk: Control
var _screen: Control
var _windows: Control
var _clock: Label
var _date: Label
var _start_menu: Control
var _music: AudioStreamPlayer
var _player_win: Control
var _track := -1
var _pos := 0.0             # playback position for tracks without a file
var _playing := false
var _shuffle := false
var _repeat := false
var _seek_lock := false
var _ui := {}               # player widgets
var _busy_line := false
var _tv_open := false       # ChudFlix (the Cave TV) is up: it reads its own keys, so _input stays out of its way
var _pv := {}               # open F80 photo viewer: {"go": Callable(dir)} so the arrow keys can flip pictures

func _init(level: Level) -> void:
	lv = level

# ---------------------------------------------------------------- shared: camera glide + blur layer

func _begin(focus: Vector3, zoom: float, look_h: float, height: float, radius: Vector2) -> void:
	lv.busy = true
	lv.freeze_all(true)
	_saved = { "zoom": lv.zoom, "look": lv.cam_look_h, "height": lv.cam_height, "yaw": lv.target_yaw }
	_focus = focus
	for u in lv.party + lv.npcs:   # nobody standing between the camera and the thing
		if u.visible and Vector2(u.global_position.x - focus.x, u.global_position.z - focus.z).length() < 3.2:
			u.visible = false
			_hidden.append(u)
	if lv.hud:
		lv.hud.visible = false
	lv.focus_override = lv.cam_target
	layer = CanvasLayer.new()
	layer.layer = 9   # under the dialogue box (10) so Charis can still talk
	add_child(layer)
	blur = ColorRect.new()
	blur.set_anchors_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_mat = ShaderMaterial.new()
	blur_mat.shader = Shader.new()
	blur_mat.shader.code = FOCUS_BLUR
	blur_mat.set_shader_parameter("radius", radius)
	blur.material = blur_mat
	layer.add_child(blur)
	hint = Label.new()
	hint.anchor_left = 0.0; hint.anchor_right = 1.0; hint.anchor_top = 1.0; hint.anchor_bottom = 1.0
	hint.offset_top = -44; hint.offset_bottom = -14
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 6)
	hint.modulate.a = 0.0
	layer.add_child(hint)
	var tw := lv.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(lv, "focus_override", Vector3(focus.x, 0, focus.z), 1.0)
	tw.tween_property(lv, "zoom", zoom, 1.0)
	tw.tween_property(lv, "cam_look_h", look_h, 1.0)
	tw.tween_property(lv, "cam_height", height, 1.0)
	tw.tween_property(lv, "target_yaw", 0.0, 1.0)
	tw.tween_method(func(v): blur_mat.set_shader_parameter("amount", v), 0.0, 1.0, 1.0).set_delay(0.3)
	tw.tween_property(hint, "modulate:a", 1.0, 0.5).set_delay(0.8)
	await tw.finished

func _end() -> void:
	var tw := lv.create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v): blur_mat.set_shader_parameter("amount", v), 1.0, 0.0, 0.5)
	tw.tween_property(hint, "modulate:a", 0.0, 0.3)
	tw.tween_property(lv, "focus_override", lv.leader.global_position, 0.9)
	tw.tween_property(lv, "zoom", _saved["zoom"], 0.9)
	tw.tween_property(lv, "cam_look_h", _saved["look"], 0.9)
	tw.tween_property(lv, "cam_height", _saved["height"], 0.9)
	lv.target_yaw = _saved["yaw"]
	await tw.finished
	for u in _hidden:
		if is_instance_valid(u):
			u.visible = true
	lv.focus_override = null
	if lv.hud:
		lv.hud.visible = true
	layer.queue_free()
	lv.interact_cooldown = 0.4
	lv.freeze_all(false)
	lv.busy = false

func _process(delta: float) -> void:
	_t += delta
	if blur_mat and lv.cam and _mode != "":
		var vp := lv.get_viewport().get_visible_rect().size
		blur_mat.set_shader_parameter("center", lv.cam.unproject_position(_focus) / vp)
	if _mode == "shelf":
		_shelf_hover()
	if _playing:
		_tick_music(delta)
	if _clock and _clock.is_inside_tree():
		_update_clock()

# Charis says something (his dialogue box shows over the blur), then we're back in the look-around.
func _charis(line: String) -> void:
	if _busy_line:
		return
	_busy_line = true
	await lv.run_nested([{ "who": "charis", "line": line }])   # (we're inside the interactable's dialogue run)
	lv.busy = true
	lv.freeze_all(true)
	lv.interact_cooldown = 0.3
	_busy_line = false

# ---------------------------------------------------------------- the collector shelf

func shelf() -> void:
	var root: Node3D = lv.get_meta("charis_shelf", null)
	if root == null:
		return
	for it in root.get_meta("inspect_items", []):
		var n: Node3D = it[0]
		if is_instance_valid(n):
			_items.append([n, it[1], it[2], n.transform])
	_outline = ShaderMaterial.new()
	_outline.shader = Shader.new()
	_outline.shader.code = OUTLINE
	await _begin(root.global_position + Vector3(0, 1.0, 0), 2.6, 1.0, 0.12, Vector2(0.34, 0.5))
	hint.text = "Hover to look  ·  Click to pick it up  ·  E / Esc to step back"
	_mode = "shelf"
	if lv.shots_mode:
		await lv.wait(0.6)
		_set_hover(0 if _items.size() > 0 else -1)
		await lv.wait(0.4)
		await lv.shot("ch_shelf_hover")
		if _items.size() > 0:
			await _open_item(0)
			await lv.wait(0.8)
			await lv.shot("ch_item_view")
			_close_item()
	else:
		while not _done:
			await get_tree().process_frame
	_set_hover(-1)
	_mode = ""
	await _end()

func _input(ev: InputEvent) -> void:
	if _mode == "" or _busy_line or _tv_open:
		return
	match _mode:
		"shelf":
			if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _hover >= 0:
				_open_item(_hover)
				get_viewport().set_input_as_handled()
			elif ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("interact") or ev.is_action_pressed("pause"):
				_done = true
				get_viewport().set_input_as_handled()
			elif ev is InputEventMouseButton or ev is InputEventMouseMotion and ev.button_mask != 0:
				get_viewport().set_input_as_handled()   # no camera zoom / spin while looking
		"item":
			if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("interact") or ev.is_action_pressed("pause") \
					or (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT):
				_close_item()
				get_viewport().set_input_as_handled()
			elif ev is InputEventMouseButton:
				if ev.button_index == MOUSE_BUTTON_LEFT:
					_dragging = ev.pressed
				elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
					_cam_dist = maxf(_cam_dist * 0.9, 0.12)
				elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
					_cam_dist = minf(_cam_dist * 1.1, 3.0)
				get_viewport().set_input_as_handled()
			elif ev is InputEventMouseMotion and _dragging and _pivot:
				_pivot.rotation.y += ev.relative.x * 0.01
				_pivot.rotation.x = clampf(_pivot.rotation.x + ev.relative.y * 0.01, -1.3, 1.3)
				get_viewport().set_input_as_handled()
		"pc":
			if _pv.has("go") and ev is InputEventKey and ev.pressed and not ev.echo and (ev.keycode == KEY_LEFT or ev.keycode == KEY_RIGHT):
				_pv["go"].call(-1 if ev.keycode == KEY_LEFT else 1)
				get_viewport().set_input_as_handled()
			elif ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pause"):
				if _start_menu and _start_menu.visible:
					_start_menu.visible = false
				elif _windows and _windows.get_child_count() > 0:
					_close_window(_windows.get_child(_windows.get_child_count() - 1))
				else:
					_done = true
				get_viewport().set_input_as_handled()
			elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
				get_viewport().set_input_as_handled()

# which item's on-screen box is the mouse in (the smallest one wins)
func _shelf_hover() -> void:
	if _busy_line:
		return
	var m := lv.get_viewport().get_mouse_position()
	var best := -1
	var best_area := INF
	for i in _items.size():
		var r := _screen_rect(_items[i][0])
		if r.has_point(m) and r.get_area() < best_area:
			best = i
			best_area = r.get_area()
	_set_hover(best)
	if _hover >= 0:   # a little wobble while it's lifted
		var it: Array = _items[_hover]
		var base: Transform3D = it[3]
		it[0].transform = base.translated_local(Vector3(0, 0.02, 0.05)).rotated_local(Vector3.UP, sin(_t * 2.4) * 0.12)

func _set_hover(i: int) -> void:
	if i == _hover:
		return
	if _hover >= 0:
		var old: Array = _items[_hover]
		old[0].transform = old[3]
		_set_overlay(old[0], null)
	_hover = i
	if i >= 0:
		_set_overlay(_items[i][0], _outline)
		lv.play_sound("ui_pick", -16.0, 1.3)

func _set_overlay(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		var mi := n as MeshInstance3D
		if not (mi.mesh is QuadMesh or mi.mesh is PlaneMesh):   # flat cards don't make a rim
			mi.material_overlay = m
	for c in n.get_children():
		_set_overlay(c, m)

func _screen_rect(n: Node3D) -> Rect2:
	var box := _world_aabb(n)
	if box.size == Vector3.ZERO or lv.cam == null:
		return Rect2()
	var r := Rect2()
	var first := true
	for k in 8:
		var p := box.get_endpoint(k)
		if lv.cam.is_position_behind(p):
			continue
		var s := lv.cam.unproject_position(p)
		if first:
			r = Rect2(s, Vector2.ZERO)
			first = false
		else:
			r = r.expand(s)
	return r.grow(6.0)

func _world_aabb(n: Node) -> AABB:
	var out := AABB()
	var have := false
	var stack: Array = [n]
	while not stack.is_empty():
		var c: Node = stack.pop_back()
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			var b: AABB = (c as MeshInstance3D).global_transform * (c as MeshInstance3D).get_aabb()
			out = b if not have else out.merge(b)
			have = true
		stack.append_array(c.get_children())
	return out

# ---- one item, big, in its own little stage (drag to spin)
func _open_item(i: int) -> void:
	var it: Array = _items[i]
	_set_hover(-1)
	_mode = "item"
	lv.play_sound("ui_open", -8.0)
	_view_root = Control.new()
	_view_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_view_root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_view_root)
	layer.move_child(hint, -1)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.02, 0.01, 0.04, 0.35)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_root.add_child(shade)
	var box := SubViewportContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view_root.add_child(box)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.msaa_3d = Viewport.MSAA_4X
	box.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.72, 0.8)
	env.environment.ambient_light_energy = 0.7
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var key := DirectionalLight3D.new()
	key.rotation = Vector3(-0.6, 0.5, 0)
	key.light_energy = 1.4
	vp.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation = Vector3(-0.3, PI + 0.6, 0)
	rim.light_energy = 0.7
	rim.light_color = Color(0.8, 0.85, 1.0)
	vp.add_child(rim)
	_pivot = Node3D.new()
	vp.add_child(_pivot)
	var copy: Node3D = it[0].duplicate()
	copy.transform = Transform3D.IDENTITY
	_pivot.add_child(copy)
	var b := _world_aabb(copy)   # (identity parent: local = world here)
	copy.position = -b.get_center()
	var sz := maxf(b.size.x, maxf(b.size.y, b.size.z))
	_cam_dist = sz * 1.9
	_view_cam = Camera3D.new()
	_view_cam.fov = 40.0
	_view_cam.near = 0.01
	vp.add_child(_view_cam)
	_pivot.rotation = Vector3(0.15, -0.5, 0)
	var title := Label.new()
	title.text = it[2]
	title.anchor_left = 0.0; title.anchor_right = 1.0
	title.offset_top = 40; title.offset_bottom = 90
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", load("res://assets/fonts/Cinzel.ttf"))
	title.add_theme_font_size_override("font_size", 38)
	title.add_theme_color_override("font_color", Color("#f3e3b0"))
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.add_theme_constant_override("outline_size", 8)
	_view_root.add_child(title)
	hint.text = "Drag to spin  ·  Scroll to zoom  ·  Esc / right-click to put it back"
	_view_root.modulate.a = 0.0
	var tw := lv.create_tween().set_parallel(true)
	tw.tween_property(_view_root, "modulate:a", 1.0, 0.25)
	tw.tween_method(func(v): blur_mat.set_shader_parameter("dim", v), 0.0, 1.0, 0.25)   # the shelf blurs too
	set_process(true)
	var line := ""
	match it[1]:
		"opcar_mini": line = RS.CHARIS_CARD_LINE
		"figures": line = RS.CHARIS_FIGURES_LINE
	if line != "" and not _said.has(it[1]) and not lv.shots_mode:
		_said[it[1]] = true
		await lv.wait(0.5)
		await _charis(line)

func _physics_process(_d: float) -> void:
	if _view_cam and is_instance_valid(_view_cam):
		_view_cam.position = Vector3(0, 0, _cam_dist)
		_view_cam.look_at(Vector3.ZERO)
		if not _dragging and _pivot:
			_pivot.rotation.y += _d * 0.15   # slow turntable when you're not holding it

func _close_item() -> void:
	if _view_root:
		_view_root.queue_free()
	_view_root = null
	_pivot = null
	_view_cam = null
	_dragging = false
	_mode = "shelf"
	blur_mat.set_shader_parameter("dim", 0.0)
	hint.text = "Hover to look  ·  Click to pick it up  ·  E / Esc to step back"
	lv.play_sound("ui_back", -10.0)

# ---------------------------------------------------------------- the PC

func pc(screen_at: Vector3) -> void:
	await _begin(screen_at, 0.92, 1.21, 1.32, Vector2(0.42, 0.42))
	blur_mat.set_shader_parameter("dim", 0.0)
	hint.text = "Double-click to open  ·  Esc to close a window / step back"
	_build_desktop()
	_mode = "pc"
	lv.play_sound("ui_open", -10.0, 0.8)
	if lv.shots_mode:
		await lv.wait(0.8)
		await lv.shot("ch_pc_desktop")
		_open_player()
		_play(0)
		await lv.wait(0.6)
		await lv.shot("ch_pc_music")
		_next()
		print("CHARIS PC track=", TRACKS[_track][0], " playing=", _playing, " windows=", _windows.get_child_count(), " clock=", _clock.text)
		# Asar 11/30: photo viewer (zoom + arrows) and ChudFlix (the Cave TV opened from the PC, same remote)
		var npics := _f80_pic_files().size()
		_open_f80_pic_viewer(0)
		await lv.wait(0.4)
		await lv.shot("ch_pc_viewer")
		var vstage: Control = null
		for w in _windows.get_children():
			if w.get_meta("id", "") == "f80_view":
				vstage = w.get_node("Body").get_child(0).get_child(0)
		var vok := vstage != null and _pv.has("go")
		if vok:
			_pv["go"].call(-1)   # wraps to the last picture
			_pv["go"].call(1)
			var tr0: TextureRect = vstage.get_child(0)
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = vstage.size / 2.0
			click.pressed = true
			vstage.gui_input.emit(click)
			var rel := click.duplicate()
			rel.pressed = false
			vstage.gui_input.emit(rel)
			print("CHARIS PC viewer zoomed=", tr0.size.x > vstage.size.x * 1.5)
			await lv.wait(0.3)
			await lv.shot("ch_pc_viewer_zoom")
		print("CHARIS PC pics=", npics, " viewer_ok=", vok)
		var tv := CaveTV.new()
		tv.lv = lv
		tv.nested = true
		_tv_open = true
		var was_busy: bool = lv.busy
		tv._run()
		await lv.wait(2.0)
		await lv.shot("ch_pc_chudflix")
		print("CHARIS PC chudflix channels=", CaveTV.CHANNELS.size(), " idx=", tv._idx, " busy_kept=", lv.busy == was_busy)
		tv._closed = true
		await tv.closed
		await get_tree().process_frame   # (can't free it from inside its own signal)
		tv.free()
		_tv_open = false
		print("CHARIS PC chudflix closed busy_kept=", lv.busy == was_busy)
	else:
		while not _done:
			await get_tree().process_frame
	_stop_music()
	_mode = ""
	var tw := lv.create_tween()
	tw.tween_property(_desk, "modulate:a", 0.0, 0.25)
	await tw.finished
	_desk.queue_free()
	_clock = null
	await _end()

func _build_desktop() -> void:
	_desk = Control.new()
	_desk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_desk.mouse_filter = Control.MOUSE_FILTER_STOP
	_desk.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and (ev.button_index == MOUSE_BUTTON_WHEEL_UP or ev.button_index == MOUSE_BUTTON_WHEEL_DOWN or ev.button_index == MOUSE_BUTTON_WHEEL_LEFT or ev.button_index == MOUSE_BUTTON_WHEEL_RIGHT or ev.button_index == MOUSE_BUTTON_RIGHT):
			_desk.accept_event()
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_RIGHT) != 0:
			_desk.accept_event())
	layer.add_child(_desk)
	layer.move_child(hint, -1)
	var vs := lv.get_viewport().get_visible_rect().size
	var w := minf(vs.x * 0.82, vs.y * 0.82 * 16.0 / 9.0)
	var h := w * 9.0 / 16.0
	var bezel := Panel.new()   # the monitor
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color(0.03, 0.03, 0.035)
	bs.set_corner_radius_all(10)
	bs.shadow_color = Color(0, 0, 0, 0.6)
	bs.shadow_size = 24
	bezel.add_theme_stylebox_override("panel", bs)
	bezel.size = Vector2(w + 28, h + 28)
	bezel.position = (vs - bezel.size) / 2.0 - Vector2(0, 14)
	_desk.add_child(bezel)
	_screen = Control.new()
	_screen.clip_contents = true
	_screen.position = Vector2(14, 14)
	_screen.size = Vector2(w, h)
	bezel.add_child(_screen)
	var wall := ColorRect.new()
	wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	var wm := ShaderMaterial.new()
	wm.shader = Shader.new()
	wm.shader.code = WALLPAPER
	wall.material = wm
	wall.mouse_filter = Control.MOUSE_FILTER_PASS
	wall.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_deselect()
			if _start_menu:
				_start_menu.visible = false)
	_screen.add_child(wall)
	# desktop icons (left column)
	var icons := [
		["This PC", "pc", func(): _open_this_pc()],
		["Recycle Bin", "bin", func(): _open_bin()],
		["Spotify", "music", func(): _open_player()],
		["notes.txt", "note", func(): _open_notes()],
		["CP", "folder", func(): _charis(RS.CHARIS_FOLDER_LINE)],
		["F80 pics", "folder", func(): _open_f80_pics()],
		["ChudFlix", "chudflix", func(): _open_chudflix()],
	]
	var sc := h / 720.0
	for k in icons.size():
		var ic := _icon(icons[k][0], icons[k][1], icons[k][2], sc)
		ic.position = Vector2((14 + (k / 6) * 100) * sc, (14 + (k % 6) * 104) * sc)   # a second column once the first fills up
		_screen.add_child(ic)
	_windows = Control.new()
	_windows.set_anchors_preset(Control.PRESET_FULL_RECT)
	_windows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_windows)
	_build_taskbar(sc)
	_desk.modulate.a = 0.0
	lv.create_tween().tween_property(_desk, "modulate:a", 1.0, 0.3)

func _icon(label: String, kind: String, open: Callable, sc: float) -> Control:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(96, 98) * sc
	var hov := StyleBoxFlat.new()
	hov.bg_color = Color(1, 1, 1, 0.12)
	hov.set_corner_radius_all(4)
	b.add_theme_stylebox_override("hover", hov)
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color(0.4, 0.65, 1.0, 0.32)
	sel.border_color = Color(0.6, 0.8, 1.0, 0.6)
	sel.set_border_width_all(1)
	sel.set_corner_radius_all(4)
	b.set_meta("sel_style", sel)
	b.add_to_group("desk_icons")
	var art := _icon_art(kind, 44 * sc)
	art.position = Vector2((96 * sc - 44 * sc) / 2.0, 6 * sc)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(art)
	var l := Label.new()
	l.text = label
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = Vector2(2, 54 * sc)
	l.size = Vector2(92 * sc, 40 * sc)
	l.add_theme_font_size_override("font_size", int(13 * sc))
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(l)
	b.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_deselect()
			b.add_theme_stylebox_override("normal", b.get_meta("sel_style"))
			if ev.double_click:
				lv.play_sound("ui_open", -12.0)
				open.call())
	return b

func _deselect() -> void:
	for n in get_tree().get_nodes_in_group("desk_icons"):
		(n as Button).remove_theme_stylebox_override("normal")

# little flat icons drawn from boxes (no real logos)
func _icon_art(kind: String, s: float) -> Control:
	var root := Control.new()
	root.size = Vector2(s, s)
	var add := func(pos: Vector2, size: Vector2, col: Color, rad: float) -> Panel:
		var p := Panel.new()
		var st := StyleBoxFlat.new()
		st.bg_color = col
		st.set_corner_radius_all(int(rad))
		p.add_theme_stylebox_override("panel", st)
		p.position = pos * s
		p.size = size * s
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(p)
		return p
	match kind:
		"folder":
			add.call(Vector2(0.05, 0.18), Vector2(0.4, 0.15), Color("#e9b949"), 2.0)
			add.call(Vector2(0.05, 0.28), Vector2(0.9, 0.6), Color("#f7cf5f"), 3)
		"pc":
			add.call(Vector2(0.05, 0.12), Vector2(0.9, 0.58), Color("#2b3442"), 3)
			add.call(Vector2(0.1, 0.17), Vector2(0.8, 0.48), Color("#4aa3ff"), 2)
			add.call(Vector2(0.42, 0.7), Vector2(0.16, 0.12), Color("#2b3442"), 0.0)
			add.call(Vector2(0.25, 0.82), Vector2(0.5, 0.06), Color("#2b3442"), 2.0)
		"bin":
			add.call(Vector2(0.2, 0.1), Vector2(0.6, 0.08), Color("#cfd8e3"), 2.0)
			add.call(Vector2(0.25, 0.2), Vector2(0.5, 0.7), Color("#aebccc"), 3)
			for x in [0.36, 0.48, 0.6]:
				add.call(Vector2(x - 0.02, 0.28), Vector2(0.05, 0.54), Color("#8597ab"), 1.0)
		"music":
			add.call(Vector2(0.05, 0.05), Vector2(0.9, 0.9), Color("#1ed760"), s * 0.45)
			var note := Control.new()
			note.size = Vector2(s, s)
			note.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_glyph(note, "note", Color("#0b1f12"))
			root.add_child(note)
		"chudflix":
			add.call(Vector2(0.04, 0.1), Vector2(0.92, 0.8), Color("#141414"), 5)
			add.call(Vector2(0.04, 0.1), Vector2(0.92, 0.07), Color("#e50914"), 3)
			var pl := Control.new()
			pl.size = Vector2(s, s)
			pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_glyph(pl, "play", Color("#e50914"))
			root.add_child(pl)
		"note":
			add.call(Vector2(0.18, 0.05), Vector2(0.64, 0.88), Color("#f4f4f4"), 2)
			for y in [0.25, 0.4, 0.55, 0.7]:
				add.call(Vector2(0.28, y), Vector2(0.44, 0.04), Color("#9aa7b5"), 1.0)
	return root

func _build_taskbar(sc: float) -> void:
	var bar := Panel.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.09, 0.1, 0.14, 0.88)
	bar.add_theme_stylebox_override("panel", st)
	bar.anchor_left = 0.0; bar.anchor_right = 1.0; bar.anchor_top = 1.0; bar.anchor_bottom = 1.0
	bar.offset_top = -46 * sc
	_screen.add_child(bar)
	var start := Button.new()   # a plain round start button (no logo)
	start.focus_mode = Control.FOCUS_NONE
	start.flat = true
	_glyph(start, "orb", Color("#7fc4ff"))
	start.position = Vector2(8 * sc, 4 * sc)
	start.size = Vector2(40 * sc, 38 * sc)
	start.pressed.connect(func(): _start_menu.visible = not _start_menu.visible)
	bar.add_child(start)
	var search := Panel.new()
	var ss := StyleBoxFlat.new()
	ss.bg_color = Color(1, 1, 1, 0.1)
	ss.set_corner_radius_all(int(14 * sc))
	search.add_theme_stylebox_override("panel", ss)
	search.position = Vector2(56 * sc, 8 * sc)
	search.size = Vector2(230 * sc, 30 * sc)
	search.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(search)
	var sl := Label.new()
	sl.text = "  Search"
	sl.add_theme_font_size_override("font_size", int(14 * sc))
	sl.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	sl.position = Vector2(10 * sc, 5 * sc)
	search.add_child(sl)
	var pinned := [["folder", func(): _open_f80_pics()], ["music", func(): _open_player()], ["note", func(): _open_notes()], ["chudflix", func(): _open_chudflix()]]
	for k in pinned.size():
		var pb := Button.new()
		pb.flat = true
		pb.focus_mode = Control.FOCUS_NONE
		pb.position = Vector2((300 + k * 46) * sc, 4 * sc)
		pb.size = Vector2(40 * sc, 38 * sc)
		var art := _icon_art(pinned[k][0], 28 * sc)
		art.position = Vector2(6 * sc, 5 * sc)
		pb.add_child(art)
		pb.pressed.connect(pinned[k][1])
		bar.add_child(pb)
	# tray: wifi, volume, battery, clock + date
	for k in 3:   # tray: wifi, volume, battery (drawn, no emoji fonts needed)
		var tic := Control.new()
		tic.anchor_left = 1.0; tic.anchor_right = 1.0
		tic.offset_left = (-210 + k * 32) * sc; tic.offset_right = (-186 + k * 32) * sc
		tic.offset_top = 11 * sc; tic.offset_bottom = 35 * sc
		tic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glyph(tic, ["wifi", "speaker", "battery"][k], Color(1, 1, 1, 0.85))
		bar.add_child(tic)
	_clock = Label.new()
	_date = Label.new()
	for k in 2:
		var l: Label = [_clock, _date][k]
		l.anchor_left = 1.0; l.anchor_right = 1.0
		l.offset_left = -104 * sc; l.offset_right = -10 * sc
		l.offset_top = (4 + k * 19) * sc
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_font_size_override("font_size", int(13 * sc))
		l.add_theme_color_override("font_color", Color.WHITE)
		bar.add_child(l)
	_update_clock()
	# start menu: his account + power
	_start_menu = Panel.new()
	var ms := StyleBoxFlat.new()
	ms.bg_color = Color(0.12, 0.13, 0.18, 0.96)
	ms.set_corner_radius_all(8)
	_start_menu.add_theme_stylebox_override("panel", ms)
	_start_menu.anchor_top = 1.0; _start_menu.anchor_bottom = 1.0
	_start_menu.offset_left = 8 * sc; _start_menu.offset_right = 300 * sc
	_start_menu.offset_top = -270 * sc; _start_menu.offset_bottom = -52 * sc
	_start_menu.visible = false
	_screen.add_child(_start_menu)
	var v := VBoxContainer.new()
	v.position = Vector2(16, 16) * sc
	v.size = Vector2(260, 218) * sc
	v.add_theme_constant_override("separation", int(8 * sc))
	_start_menu.add_child(v)
	var who := Label.new()
	who.text = "Charis"
	who.add_theme_font_size_override("font_size", int(20 * sc))
	v.add_child(who)
	for row in [["Spotify", func(): _start_menu.visible = false; _open_player()], ["notes.txt", func(): _start_menu.visible = false; _open_notes()],
			["F80 pics", func(): _start_menu.visible = false; _open_f80_pics()],
			["ChudFlix", func(): _start_menu.visible = false; _open_chudflix()], ["Shut down", func(): _done = true]]:
		var rb := Button.new()
		rb.text = row[0]
		rb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		rb.flat = true
		rb.focus_mode = Control.FOCUS_NONE
		rb.add_theme_font_size_override("font_size", int(15 * sc))
		rb.pressed.connect(row[1])
		v.add_child(rb)

func _update_clock() -> void:
	var d := Time.get_datetime_dict_from_system()
	var hr: int = d["hour"] % 12
	if hr == 0:
		hr = 12
	_clock.text = "%d:%02d %s" % [hr, d["minute"], "PM" if d["hour"] >= 12 else "AM"]
	_date.text = "%d/%d/%d" % [d["month"], d["day"], d["year"]]

# ---- windows (title bar you can drag, X to close)
func _window(title: String, size: Vector2, id: String) -> Control:
	for w in _windows.get_children():   # already open: bring it to the front
		if w.get_meta("id", "") == id:
			_windows.move_child(w, -1)
			return null
	var sc := _screen.size.y / 720.0
	var win := Panel.new()
	win.set_meta("id", id)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.13, 0.14, 0.18)
	st.border_color = Color(1, 1, 1, 0.12)
	st.set_border_width_all(1)
	st.set_corner_radius_all(8)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 18
	win.add_theme_stylebox_override("panel", st)
	win.size = size * sc
	var off := _windows.get_child_count() * 26.0 * sc
	win.position = (_screen.size - win.size) / 2.0 - Vector2(0, 20 * sc) + Vector2(off, off)
	win.mouse_filter = Control.MOUSE_FILTER_STOP
	win.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed: _windows.move_child(win, -1))
	_windows.add_child(win)
	var bar := Control.new()
	bar.anchor_right = 1.0
	bar.offset_bottom = 34 * sc
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	bar.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_windows.move_child(win, -1)
		elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT):
			win.position = (win.position + ev.relative).clamp(Vector2(-win.size.x + 80, 0), _screen.size - Vector2(80, 60 * sc)))
	win.add_child(bar)
	var tl := Label.new()
	tl.text = title
	tl.position = Vector2(12, 7) * sc
	tl.add_theme_font_size_override("font_size", int(14 * sc))
	tl.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(tl)
	var x := Button.new()
	x.flat = true
	_glyph(x, "x", Color(1, 1, 1, 0.8))
	x.focus_mode = Control.FOCUS_NONE
	x.anchor_left = 1.0; x.anchor_right = 1.0
	x.offset_left = -42 * sc; x.offset_right = -4 * sc
	x.offset_top = 2 * sc; x.offset_bottom = 32 * sc
	x.pressed.connect(func(): _close_window(win))
	bar.add_child(x)
	var body := Control.new()
	body.name = "Body"
	body.anchor_right = 1.0; body.anchor_bottom = 1.0
	body.offset_top = 36 * sc; body.offset_left = 12 * sc; body.offset_right = -12 * sc; body.offset_bottom = -12 * sc
	win.add_child(body)
	win.scale = Vector2(0.92, 0.92)
	win.pivot_offset = win.size / 2.0
	win.modulate.a = 0.0
	var tw := lv.create_tween().set_parallel(true)
	tw.tween_property(win, "scale", Vector2.ONE, 0.15)
	tw.tween_property(win, "modulate:a", 1.0, 0.15)
	return win

func _close_window(win: Control) -> void:
	if win.get_meta("id", "") == "f80_view":
		_pv = {}
	if win == _player_win:
		_stop_music()
		_player_win = null
	win.queue_free()
	lv.play_sound("ui_back", -14.0)

func _text_body(win: Control, text: String, mono := false) -> void:
	var sc := _screen.size.y / 720.0
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.add_theme_font_size_override("font_size", int(15 * sc))
	l.add_theme_color_override("font_color", Color(0.12, 0.12, 0.14) if mono else Color(1, 1, 1, 0.88))
	if mono:
		var bg := ColorRect.new()
		bg.color = Color(0.97, 0.97, 0.95)
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		win.get_node("Body").add_child(bg)
		l.offset_left = 8 * sc
		l.offset_top = 6 * sc
	win.get_node("Body").add_child(l)

func _open_notes() -> void:
	var w := _window("notes.txt - Notepad", Vector2(460, 330), "notes")
	if w:
		_text_body(w, RS.CHARIS_NOTES, true)

func _open_this_pc() -> void:
	var w := _window("This PC", Vector2(480, 260), "thispc")
	if w:
		_text_body(w, RS.CHARIS_THIS_PC)

func _open_bin() -> void:
	var w := _window("Recycle Bin", Vector2(400, 180), "bin")
	if w:
		_text_body(w, RS.CHARIS_BIN)

func _f80_pic_files() -> Array[String]:
	var files: Array[String] = []
	# ResourceLoader.list_directory works in exported builds too (DirAccess only sees .import stubs there)
	for name in ResourceLoader.list_directory(PICS_DIR):
		var low := name.to_lower()
		if low.ends_with(".png") or low.ends_with(".jpg") or low.ends_with(".jpeg") or low.ends_with(".webp"):
			files.append(name)
	files.sort()
	return files

# Asar 11/30: photo viewer. Click the picture to zoom (click again to zoom out, wheel zooms, drag pans when zoomed);
# the strips on either side (or the left/right keys) flip to the previous / next picture and wrap around.
func _open_f80_pic_viewer(idx: int) -> void:
	var files := _f80_pic_files()
	if files.is_empty():
		return
	for w in _windows.get_children():   # one viewer: reopen it on the picture that was clicked
		if w.get_meta("id", "") == "f80_view":
			_close_window(w)
			_windows.remove_child(w)
	var vw := _window("Photo viewer", Vector2(660, 460), "f80_view")
	if vw == null:
		return
	var sc := _screen.size.y / 720.0
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	vw.get_node("Body").add_child(box)
	var stage := Control.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.clip_contents = true
	stage.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	box.add_child(stage)
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage.add_child(tr)
	var cap := Label.new()
	cap.add_theme_font_size_override("font_size", int(12 * sc))
	cap.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	box.add_child(cap)
	var st := {"i": idx, "z": 1.0, "drag": false, "moved": false, "press": Vector2.ZERO}
	var apply := func() -> void:
		var z: float = st["z"]
		tr.size = stage.size * z
		tr.position = Vector2(clampf(tr.position.x, stage.size.x - tr.size.x, 0.0), clampf(tr.position.y, stage.size.y - tr.size.y, 0.0))
	var zoom_to := func(nz: float, anchor: Vector2) -> void:
		var oz: float = st["z"]
		nz = clampf(nz, 1.0, 6.0)
		tr.position = anchor - (anchor - tr.position) * (nz / oz)
		st["z"] = nz
		apply.call()
	var show := func(i: int) -> void:
		st["i"] = posmod(i, files.size())
		var fname: String = files[st["i"]]
		var path := PICS_DIR + fname
		tr.texture = load(path) if ResourceLoader.exists(path) else null
		st["z"] = 1.0
		tr.position = Vector2.ZERO
		apply.call()
		cap.text = "  %s   (%d / %d)     click: zoom   |   drag: pan   |   side arrows or left/right keys: next picture" % [fname, int(st["i"]) + 1, files.size()]
	stage.resized.connect(func(): apply.call())
	stage.gui_input.connect(func(ev):
		if ev is InputEventMouseButton:
			var z: float = st["z"]
			if ev.button_index == MOUSE_BUTTON_LEFT:
				if ev.pressed:
					st["drag"] = true
					st["moved"] = false
					st["press"] = ev.position
				else:
					st["drag"] = false
					if not st["moved"]:
						zoom_to.call(1.0 if z > 1.01 else 2.5, ev.position)
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_to.call(z * 1.2, ev.position)
			elif ev.pressed and ev.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_to.call(z / 1.2, ev.position)
		elif ev is InputEventMouseMotion and st["drag"]:
			if ev.position.distance_to(st["press"]) > 5.0:
				st["moved"] = true
			if st["moved"] and float(st["z"]) > 1.0:
				tr.position += ev.relative
				apply.call())
	for side in [-1, 1]:
		var ab := Button.new()
		ab.flat = true
		ab.focus_mode = Control.FOCUS_NONE
		ab.anchor_top = 0.0; ab.anchor_bottom = 1.0
		ab.offset_top = 0.0; ab.offset_bottom = 0.0
		if side < 0:
			ab.anchor_left = 0.0; ab.anchor_right = 0.0
			ab.offset_left = 0.0; ab.offset_right = 46 * sc
		else:
			ab.anchor_left = 1.0; ab.anchor_right = 1.0
			ab.offset_left = -46 * sc; ab.offset_right = 0.0
		var hov := StyleBoxFlat.new()
		hov.bg_color = Color(0, 0, 0, 0.35)
		ab.add_theme_stylebox_override("hover", hov)
		ab.add_theme_stylebox_override("pressed", hov)
		_glyph(ab, "arrow_l" if side < 0 else "arrow_r", Color(1, 1, 1, 0.9))
		ab.pressed.connect(func(): show.call(int(st["i"]) + side))
		stage.add_child(ab)
	_pv = {"go": func(d: int): show.call(int(st["i"]) + d)}
	show.call(idx)

func _open_chudflix() -> void:
	if _tv_open:
		return
	_tv_open = true
	if _start_menu:
		_start_menu.visible = false
	var resume: bool = _music != null and _music.playing and not _music.stream_paused
	if resume:
		_music.stream_paused = true   # Spotify takes a break while the TV's on
	await CaveTV.watch_nested(lv)
	_tv_open = false
	if resume and is_instance_valid(_music):
		_music.stream_paused = false

func _open_f80_pics() -> void:
	var w := _window("F80 pics", Vector2(520, 340), "f80")
	if w == null:
		return
	var sc := _screen.size.y / 720.0
	var root_box := VBoxContainer.new()
	root_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	w.get_node("Body").add_child(root_box)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", int(10 * sc))
	grid.add_theme_constant_override("v_separation", int(10 * sc))
	scroll.add_child(grid)
	var files := _f80_pic_files()
	if not files.is_empty():
		for fname in files:
			var path := PICS_DIR + fname
			var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
			var cell := VBoxContainer.new()
			if tex:
				var tr := TextureRect.new()
				tr.custom_minimum_size = Vector2(108, 66) * sc
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				tr.texture = tex
				tr.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
				tr.gui_input.connect(func(ev):
					if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
						_open_f80_pic_viewer(files.find(fname)))
				cell.add_child(tr)
			else:
				var th := ColorRect.new()
				th.custom_minimum_size = Vector2(108, 66) * sc
				th.color = Color(0.55, 0.2, 0.15)
				cell.add_child(th)
			var l := Label.new()
			l.text = fname
			l.add_theme_font_size_override("font_size", int(11 * sc))
			cell.add_child(l)
			grid.add_child(cell)
		return
	var names := ["IMG_0412.jpg", "IMG_0413.jpg", "IMG_0414.jpg", "rims.jpg", "night.jpg", "IMG_0420.jpg", "dyno.jpg", "IMG_0421.jpg"]
	for k in names.size():
		var cell := VBoxContainer.new()
		var th := ColorRect.new()
		th.custom_minimum_size = Vector2(108, 66) * sc
		th.color = Color.from_hsv(0.0 + 0.02 * k, 0.75, 0.45 + 0.05 * (k % 3))   # red car-ish thumbnails
		cell.add_child(th)
		var l := Label.new()
		l.text = names[k]
		l.add_theme_font_size_override("font_size", int(11 * sc))
		cell.add_child(l)
		grid.add_child(cell)
	var note := Label.new()
	note.text = "Drop F80 M3 photos in godot/assets/images/f80_pics/ to replace placeholders."
	note.add_theme_font_size_override("font_size", int(11 * sc))
	note.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	root_box.add_child(note)

# ---- the music app
func _open_player() -> void:
	var w := _window("Spotify", Vector2(700, 430), "music")
	if w == null:
		return
	_player_win = w
	var sc := _screen.size.y / 720.0
	var body: Control = w.get_node("Body")
	var art := ColorRect.new()
	var am := ShaderMaterial.new()
	am.shader = Shader.new()
	am.shader.code = ALBUM_ART
	art.material = am
	art.position = Vector2(0, 0)
	art.size = Vector2(190, 190) * sc
	body.add_child(art)
	_ui["art"] = am
	var title := Label.new()
	title.position = Vector2(0, 198) * sc
	title.size = Vector2(200, 50) * sc
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_font_size_override("font_size", int(16 * sc))
	body.add_child(title)
	_ui["title"] = title
	var artist := Label.new()
	artist.position = Vector2(0, 246) * sc
	artist.add_theme_font_size_override("font_size", int(13 * sc))
	artist.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	body.add_child(artist)
	_ui["artist"] = artist
	var note := Label.new()
	note.position = Vector2(0, 266) * sc
	note.add_theme_font_size_override("font_size", int(11 * sc))
	note.add_theme_color_override("font_color", Color(1, 0.75, 0.4, 0.8))
	body.add_child(note)
	_ui["note"] = note
	var list := ItemList.new()
	list.position = Vector2(214, 0) * sc
	list.size = Vector2(462, 270) * sc
	list.add_theme_font_size_override("font_size", int(14 * sc))
	for k in TRACKS.size():
		list.add_item("%2d   %s" % [k + 1, TRACKS[k][0]])
		list.set_item_tooltip(k, TRACKS[k][1])
	list.item_activated.connect(func(i): _play(i))
	body.add_child(list)
	_ui["list"] = list
	# controls: shuffle, back, play/pause, next, repeat + seek bar + volume
	var row := HBoxContainer.new()
	row.position = Vector2(214, 282) * sc
	row.add_theme_constant_override("separation", int(10 * sc))
	body.add_child(row)
	var mk := func(kind: String, cb: Callable) -> Button:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(46, 36) * sc
		b.set_meta("glyph", kind)
		_glyph(b, kind, Color.WHITE)
		b.pressed.connect(cb)
		row.add_child(b)
		return b
	_ui["shuffle"] = mk.call("shuffle", func(): _shuffle = not _shuffle; _refresh_player())
	mk.call("prev", func(): _prev())
	_ui["play"] = mk.call("play", func(): _toggle())
	mk.call("next", func(): _next())
	_ui["repeat"] = mk.call("repeat", func(): _repeat = not _repeat; _refresh_player())
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.01
	vol.value = 0.8
	vol.custom_minimum_size = Vector2(110, 30) * sc
	vol.focus_mode = Control.FOCUS_NONE
	vol.value_changed.connect(func(v): if _music: _music.volume_db = linear_to_db(maxf(v, 0.001)) - 4.0)
	row.add_child(vol)
	_ui["vol"] = vol
	var seek := HSlider.new()
	seek.position = Vector2(214, 330) * sc
	seek.size = Vector2(462, 20) * sc
	seek.min_value = 0.0
	seek.max_value = 1.0
	seek.step = 0.001
	seek.focus_mode = Control.FOCUS_NONE
	seek.value_changed.connect(func(v):
		if _seek_lock:
			return
		var tl := _track_len()
		if _music.stream:
			_music.seek(v * tl)
		else:
			_pos = v * tl
		_refresh_time())
	body.add_child(seek)
	_ui["seek"] = seek
	var tl := Label.new()
	tl.position = Vector2(214, 352) * sc
	tl.size = Vector2(462, 20) * sc
	tl.add_theme_font_size_override("font_size", int(12 * sc))
	tl.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	body.add_child(tl)
	_ui["time"] = tl
	if _music == null:
		_music = AudioStreamPlayer.new()
		_music.bus = &"Music"
		_music.volume_db = linear_to_db(0.8) - 4.0
		_music.finished.connect(func(): _on_track_end())
		add_child(_music)
	_refresh_player()

func _play(i: int) -> void:
	if _player_win == null:
		_open_player()
	_track = clampi(i, 0, TRACKS.size() - 1)
	var base: String = MUSIC_DIR + TRACKS[_track][2]
	var stream: AudioStream = null
	for ext in [".ogg", ".mp3"]:
		if ResourceLoader.exists(base + ext):
			stream = load(base + ext)
			break
	if stream is AudioStreamOggVorbis or stream is AudioStreamMP3:
		stream = stream.duplicate()
		stream.loop = false
	_music.stream = stream
	_pos = 0.0
	if stream:
		_music.play()
	_playing = true
	_duck_area_music(true)
	_refresh_player()

func _toggle() -> void:
	if _track < 0:
		_play(0)
		return
	_playing = not _playing
	if _music.stream:
		_music.stream_paused = not _playing
	_refresh_player()

func _next() -> void:
	if _shuffle:
		_play((_track + 1 + randi() % (TRACKS.size() - 1)) % TRACKS.size())
	else:
		_play((_track + 1) % TRACKS.size())

func _prev() -> void:
	if _cur_pos() > 3.0:   # like every music app: back = restart the song first
		_play(_track)
	else:
		_play((_track - 1 + TRACKS.size()) % TRACKS.size())

func _on_track_end() -> void:
	if _repeat:
		_play(_track)
	else:
		_next()

func _track_len() -> float:
	return _music.stream.get_length() if _music and _music.stream else _listed_len()

func _listed_len() -> float:
	return float(TRACKS[_track][3]) if TRACKS[_track].size() > 3 else FAKE_LEN

func _cur_pos() -> float:
	return _music.get_playback_position() if _music and _music.stream else _pos

func _tick_music(delta: float) -> void:
	if _music.stream == null:
		_pos += delta
		if _pos >= _listed_len():
			_on_track_end()
	if _player_win and is_instance_valid(_player_win):
		_seek_lock = true
		_ui["seek"].value = _cur_pos() / maxf(_track_len(), 0.01)
		_seek_lock = false
		_refresh_time()

func _refresh_time() -> void:
	if not _ui.has("time") or not is_instance_valid(_ui["time"]):
		return
	var f := func(s: float) -> String: return "%d:%02d" % [int(s) / 60, int(s) % 60]
	_ui["time"].text = "%s / %s" % [f.call(_cur_pos()), f.call(_track_len())]

func _refresh_player() -> void:
	if _player_win == null or not is_instance_valid(_player_win):
		return
	_ui["play"].set_meta("glyph", "pause" if _playing else "play")
	_ui["play"].queue_redraw()
	_ui["shuffle"].modulate = Color("#1ed760") if _shuffle else Color.WHITE
	_ui["repeat"].modulate = Color("#1ed760") if _repeat else Color.WHITE
	_ui["art"].set_shader_parameter("playing", 1.0 if _playing else 0.0)
	if _track >= 0:
		_ui["title"].text = TRACKS[_track][0]
		_ui["artist"].text = "Tame Impala · %s" % TRACKS[_track][1]
		_ui["art"].set_shader_parameter("seed", float(_track) * 0.37)
		_ui["note"].text = "" if _music.stream else "(song file not added yet)"
		_ui["list"].select(_track)
	else:
		_ui["title"].text = "Pick a song"
		_ui["artist"].text = "Tame Impala"
		_ui["note"].text = ""
	_refresh_time()

func _stop_music() -> void:
	_playing = false
	if _music:
		_music.stop()
	_duck_area_music(false)

func _duck_area_music(on: bool) -> void:
	for c in lv.get_children():
		if c is AreaMusic:
			c.gain_db = -60.0 if on else 0.0

# Little vector icons drawn on a Control (no symbol fonts needed). The kind lives in meta "glyph" so it can change.
func _glyph(c: Control, kind: String, col: Color) -> void:
	c.set_meta("glyph", kind)
	c.draw.connect(_draw_glyph.bind(c, col))
	c.queue_redraw()

func _draw_glyph(c: Control, col: Color) -> void:
	var sz := c.size
	var m := minf(sz.x, sz.y)
	var o := (sz - Vector2(m, m)) / 2.0
	var w := maxf(1.5, m * 0.07)
	var P := func(x: float, y: float) -> Vector2: return o + Vector2(x, y) * m
	match str(c.get_meta("glyph")):
		"play":
			c.draw_colored_polygon(PackedVector2Array([P.call(0.36, 0.26), P.call(0.36, 0.74), P.call(0.74, 0.5)]), col)
		"pause":
			c.draw_rect(Rect2(P.call(0.33, 0.27), Vector2(0.11, 0.46) * m), col)
			c.draw_rect(Rect2(P.call(0.56, 0.27), Vector2(0.11, 0.46) * m), col)
		"next":
			c.draw_colored_polygon(PackedVector2Array([P.call(0.3, 0.28), P.call(0.3, 0.72), P.call(0.62, 0.5)]), col)
			c.draw_rect(Rect2(P.call(0.63, 0.28), Vector2(0.08, 0.44) * m), col)
		"prev":
			c.draw_colored_polygon(PackedVector2Array([P.call(0.7, 0.28), P.call(0.7, 0.72), P.call(0.38, 0.5)]), col)
			c.draw_rect(Rect2(P.call(0.29, 0.28), Vector2(0.08, 0.44) * m), col)
		"shuffle":
			c.draw_line(P.call(0.25, 0.32), P.call(0.72, 0.68), col, w)
			c.draw_line(P.call(0.25, 0.68), P.call(0.72, 0.32), col, w)
			c.draw_colored_polygon(PackedVector2Array([P.call(0.78, 0.26), P.call(0.66, 0.26), P.call(0.78, 0.38)]), col)
			c.draw_colored_polygon(PackedVector2Array([P.call(0.78, 0.74), P.call(0.66, 0.74), P.call(0.78, 0.62)]), col)
		"repeat":
			c.draw_arc(P.call(0.5, 0.5), m * 0.2, 0.4, TAU - 0.4, 24, col, w)
			c.draw_colored_polygon(PackedVector2Array([P.call(0.66, 0.36), P.call(0.76, 0.5), P.call(0.6, 0.52)]), col)
		"arrow_l":
			c.draw_polyline(PackedVector2Array([P.call(0.62, 0.2), P.call(0.36, 0.5), P.call(0.62, 0.8)]), col, w * 2.2)
		"arrow_r":
			c.draw_polyline(PackedVector2Array([P.call(0.38, 0.2), P.call(0.64, 0.5), P.call(0.38, 0.8)]), col, w * 2.2)
		"x":
			c.draw_line(P.call(0.36, 0.36), P.call(0.64, 0.64), col, w)
			c.draw_line(P.call(0.64, 0.36), P.call(0.36, 0.64), col, w)
		"orb":
			c.draw_circle(P.call(0.5, 0.5), m * 0.24, col)
			c.draw_circle(P.call(0.5, 0.5), m * 0.12, Color(0.09, 0.1, 0.14))
		"note":
			c.draw_circle(P.call(0.4, 0.68), m * 0.11, col)
			c.draw_rect(Rect2(P.call(0.47, 0.22), Vector2(0.06, 0.46) * m), col)
			c.draw_colored_polygon(PackedVector2Array([P.call(0.53, 0.22), P.call(0.7, 0.3), P.call(0.7, 0.4), P.call(0.53, 0.33)]), col)
		"wifi":
			for k in 3:
				c.draw_arc(P.call(0.5, 0.78), m * (0.18 + k * 0.17), PI * 1.25, PI * 1.75, 12, col, w)
			c.draw_circle(P.call(0.5, 0.76), m * 0.05, col)
		"speaker":
			c.draw_colored_polygon(PackedVector2Array([P.call(0.18, 0.4), P.call(0.32, 0.4), P.call(0.5, 0.24), P.call(0.5, 0.76), P.call(0.32, 0.6), P.call(0.18, 0.6)]), col)
			c.draw_arc(P.call(0.5, 0.5), m * 0.16, -0.8, 0.8, 8, col, w)
			c.draw_arc(P.call(0.5, 0.5), m * 0.3, -0.8, 0.8, 10, col, w)
		"battery":
			c.draw_rect(Rect2(P.call(0.12, 0.34), Vector2(0.68, 0.32) * m), col, false, w)
			c.draw_rect(Rect2(P.call(0.8, 0.43), Vector2(0.06, 0.14) * m), col)
			c.draw_rect(Rect2(P.call(0.17, 0.39), Vector2(0.5, 0.22) * m), col)
