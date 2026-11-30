# CaveTV: the Cave Cable TV player (casino step 7; Gemini 11/29 from Ebain's specs, merged by asar).
# Channels air continuously; A/D or Left/Right surfs channels with a static snow burst, R restarts from 0:00,
# C toggles CRT filter, F toggles fullscreen, G toggles channel guide, M mutes, H hides HUD, E/Esc exits.
class_name CaveTV
extends Control

signal closed

const CHANNELS := [
	{ "ch": 67, "name": "Dulbmeethus Weather", "path": "res://assets/video/tv_weather.ogv" },
	{ "ch": 1, "name": "Cookin' in de Bih with Skorn", "path": "res://assets/video/tv_cooking.ogv" },   # Ebain's titles (don't rename)
	{ "ch": 2, "name": "Metocin Mattias: You ARE the Father", "path": "res://assets/video/tv_father.ogv" },
	{ "ch": 77, "name": "LIVE: Goblin Tank (Chudmoor Edition)", "path": "live:goblin_tank" },
]

const CRT_SHADER := """
shader_type canvas_item;
uniform float crt_on = 1.0;
void fragment() {
	vec2 uv = UV;
	float scan = mix(1.0, 0.86 + 0.14 * sin(uv.y * 540.0 * 3.14159), crt_on);
	vec2 d = (uv - 0.5) * 2.0;
	float vig = mix(1.0, clamp(1.14 - dot(d, d) * 0.24, 0.25, 1.0), crt_on);
	COLOR = vec4(0.0, 0.0, 0.0, 1.0 - scan * vig);
}
"""

const STATIC_SHADER := """
shader_type canvas_item;
uniform float amount = 0.0;
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
void fragment() {
	float n = hash(floor(UV * vec2(320.0, 180.0)) + vec2(TIME * 37.0, TIME * 19.0));
	float bar = step(0.85, fract(UV.y * 4.0 + TIME * 3.2)) * 0.25;
	COLOR = vec4(vec3(n + bar), amount);
}
"""

var lv: Node
var _idx := 0
var _crt_on := true
var _fullscreen := false
var _muted := false
var _hud_on := true
var _guide_on := false
var _closed := false
var _live_t := 0.0

var _layer: CanvasLayer
var _bezel: PanelContainer
var _screen_host: AspectRatioContainer
var _vp: VideoStreamPlayer
var _crt_overlay: ColorRect
var _static_rect: ColorRect
var _osd: PanelContainer
var _osd_lbl: Label
var _guide: PanelContainer
var _guide_box: VBoxContainer
var _controls_bar: PanelContainer
var _live_show: Control
var _mus_idx := -1
var _mus_db := 0.0


static func watch(level: Node) -> void:
	Game.set_flag("tvWatched")
	if DisplayServer.get_name() == "headless" or (level != null and level.get("shots_mode")):
		return
	var tv := CaveTV.new()
	tv.lv = level
	await tv._run()
	tv.free()   # never added to the tree: free it ourselves


func _run() -> void:
	lv.busy = true
	lv.freeze_all(true)
	_mus_idx = AudioServer.get_bus_index("Music")
	_mus_db = AudioServer.get_bus_volume_db(_mus_idx) if _mus_idx != -1 else 0.0
	if _mus_idx != -1:
		AudioServer.set_bus_volume_db(_mus_idx, -60.0)

	_layer = CanvasLayer.new()
	_layer.layer = 92
	lv.add_child(_layer)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.015, 0.012, 0.025, 0.96)
	bg.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(bg)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_layer.add_child(root)

	_bezel = PanelContainer.new()
	var bz_sb := StyleBoxFlat.new()
	bz_sb.bg_color = Color("#1c1512")
	bz_sb.border_color = Color("#8f6e33")
	bz_sb.set_border_width_all(6)
	bz_sb.set_corner_radius_all(18)
	bz_sb.content_margin_left = 18; bz_sb.content_margin_right = 18
	bz_sb.content_margin_top = 18; bz_sb.content_margin_bottom = 18
	_bezel.add_theme_stylebox_override("panel", bz_sb)
	root.add_child(_bezel)

	_screen_host = AspectRatioContainer.new()
	_screen_host.ratio = 16.0 / 9.0
	_screen_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bezel.add_child(_screen_host)

	_vp = VideoStreamPlayer.new()
	_vp.expand = true
	if AudioServer.get_bus_index("SFX") != -1:
		_vp.bus = &"SFX"
	_vp.finished.connect(func(): _tune(_idx, true, false))
	_screen_host.add_child(_vp)

	_crt_overlay = ColorRect.new()
	_crt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_crt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cm := ShaderMaterial.new()
	cm.shader = Shader.new()
	cm.shader.code = CRT_SHADER
	_crt_overlay.material = cm
	_screen_host.add_child(_crt_overlay)

	_static_rect = ColorRect.new()
	_static_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_static_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = STATIC_SHADER
	sm.set_shader_parameter("amount", 0.0)
	_static_rect.material = sm
	_screen_host.add_child(_static_rect)

	_osd = PanelContainer.new()
	_osd.position = Vector2(28, 24)
	_osd.add_theme_stylebox_override("panel", UITheme.panel(0.88))
	root.add_child(_osd)
	_osd_lbl = UITheme.lbl("", 18, Color("#7dff9a"), UITheme.head_font())
	_osd.add_child(_osd_lbl)

	_guide = PanelContainer.new()
	_guide.anchor_left = 1.0; _guide.anchor_right = 1.0
	_guide.offset_left = -360; _guide.offset_right = -24; _guide.offset_top = 24; _guide.offset_bottom = 300
	_guide.add_theme_stylebox_override("panel", UITheme.panel(0.95))
	_guide.visible = false
	root.add_child(_guide)
	_guide_box = VBoxContainer.new()
	_guide_box.add_theme_constant_override("separation", 6)
	_guide.add_child(_guide_box)
	_guide_box.add_child(UITheme.lbl("CAVE CABLE GUIDE", 17, "accent", UITheme.head_font()))
	for i in CHANNELS.size():
		var c: Dictionary = CHANNELS[i]
		var idx_copy: int = i
		var cb := UITheme.button("Ch %d · %s" % [int(c["ch"]), String(c["name"])], 14.0)
		cb.pressed.connect(func(): _tune(idx_copy, false, true))
		_guide_box.add_child(cb)

	_controls_bar = PanelContainer.new()
	_controls_bar.anchor_left = 0.05; _controls_bar.anchor_right = 0.95
	_controls_bar.anchor_top = 0.89; _controls_bar.anchor_bottom = 0.97
	_controls_bar.add_theme_stylebox_override("panel", UITheme.panel(0.9))
	root.add_child(_controls_bar)
	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 10)
	_controls_bar.add_child(crow)
	for pair in [
		["< Prev [A]", func(): _tune((_idx - 1 + CHANNELS.size()) % CHANNELS.size(), false, true)],
		["Next [D] >", func(): _tune((_idx + 1) % CHANNELS.size(), false, true)],
		["Restart [R]", func(): _tune(_idx, true, false)],
		["CRT [C]", func(): _toggle_crt()],
		["Full [F]", func(): _toggle_fullscreen()],
		["Guide [G]", func(): _guide_on = not _guide_on; _guide.visible = _guide_on],
		["Mute [M]", func(): _toggle_mute()],
		["Exit [Esc]", func(): _closed = true],
	]:
		var b := UITheme.button(pair[0], 13.5)
		b.pressed.connect(pair[1])
		crow.add_child(b)

	_apply_frame()
	_idx = int(lv.get_meta("cave_tv_idx", 0)) % CHANNELS.size()
	_tune(_idx, false, false)
	await lv.get_tree().process_frame   # the E that opened the TV is still "just pressed" this frame

	while not _closed and is_instance_valid(lv):
		var dt := lv.get_process_delta_time()
		_live_t += dt
		if _live_t >= 2.0:
			_record_watched(_idx)
		if _live_show != null and is_instance_valid(_live_show) and _live_show.call("user_exited"):
			_closed = true
			continue
		if Input.is_action_just_pressed("ui_left") or Input.is_key_pressed(KEY_A) and _just_key(KEY_A):
			_tune((_idx - 1 + CHANNELS.size()) % CHANNELS.size(), false, true)
		elif Input.is_action_just_pressed("ui_right") or _just_key(KEY_D):
			_tune((_idx + 1) % CHANNELS.size(), false, true)
		elif _just_key(KEY_R):
			_tune(_idx, true, false)
		elif _just_key(KEY_C):
			_toggle_crt()
		elif _just_key(KEY_F):
			_toggle_fullscreen()
		elif _just_key(KEY_G):
			_guide_on = not _guide_on
			_guide.visible = _guide_on
		elif _just_key(KEY_M):
			_toggle_mute()
		elif _just_key(KEY_H):
			_hud_on = not _hud_on
			_controls_bar.visible = _hud_on
			_osd.visible = _hud_on
		elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause") or ((_live_show == null or not is_instance_valid(_live_show)) and Input.is_action_just_pressed("interact")):
			_closed = true
		await lv.get_tree().process_frame

	lv.set_meta("cave_tv_idx", _idx)
	_stop_live()
	if is_instance_valid(_vp):
		_vp.stop()
	if _mus_idx != -1:
		AudioServer.set_bus_volume_db(_mus_idx, _mus_db)
	if is_instance_valid(_layer):
		_layer.queue_free()
	lv.interact_cooldown = 0.35
	lv.freeze_all(false)
	lv.busy = false
	closed.emit()


var _key_prev := {}
func _just_key(k: int) -> bool:
	var down := Input.is_key_pressed(k)
	var was := bool(_key_prev.get(k, false))
	_key_prev[k] = down
	return down and not was


func _toggle_crt() -> void:
	_crt_on = not _crt_on
	(_crt_overlay.material as ShaderMaterial).set_shader_parameter("crt_on", 1.0 if _crt_on else 0.0)
	UITheme.play("pick")


func _toggle_fullscreen() -> void:
	_fullscreen = not _fullscreen
	_apply_frame()
	UITheme.play("pick")


func _toggle_mute() -> void:
	_muted = not _muted
	_vp.volume_db = -60.0 if _muted else 0.0
	if _live_show != null and is_instance_valid(_live_show):
		_live_show.call("set_muted", _muted)
	UITheme.play("pick")


func _apply_frame() -> void:
	if _fullscreen:
		_bezel.anchor_left = 0.0; _bezel.anchor_right = 1.0; _bezel.anchor_top = 0.0; _bezel.anchor_bottom = 1.0
		_bezel.offset_left = 0; _bezel.offset_right = 0; _bezel.offset_top = 0; _bezel.offset_bottom = 0
	else:
		_bezel.anchor_left = 0.08; _bezel.anchor_right = 0.92; _bezel.anchor_top = 0.06; _bezel.anchor_bottom = 0.87
		_bezel.offset_left = 0; _bezel.offset_right = 0; _bezel.offset_top = 0; _bezel.offset_bottom = 0


func _stop_live() -> void:
	if _live_show != null and is_instance_valid(_live_show):
		_live_show.call("stop")
	_live_show = null


func _tune(new_idx: int, from_start: bool, snow_burst: bool) -> void:
	_idx = new_idx
	_live_t = 0.0
	var c: Dictionary = CHANNELS[_idx]
	var path: String = c["path"]
	_osd_lbl.text = "CH %d  ·  %s" % [int(c["ch"]), String(c["name"]).to_upper()]
	if snow_burst:   # a manual flip (A/D, the buttons, the guide)
		Game.achieve("channel_surfing")
		lv.play_sound("ui_switch", -3.0)
		var sm := _static_rect.material as ShaderMaterial
		sm.set_shader_parameter("amount", 0.92)
		var tw := lv.create_tween()
		tw.tween_method(func(v: float): sm.set_shader_parameter("amount", v), 0.92, 0.0, 0.28)
	_stop_live()
	_vp.stop()
	if path == "live:goblin_tank":
		_vp.visible = false
		_live_show = TvGoblinTank.mount(_screen_host, lv, int(c["ch"]))
		_screen_host.move_child(_live_show, _vp.get_index() + 1)
		_live_show.call("set_muted", _muted)
		var show_ref: Control = _live_show
		show_ref.connect("finished", func():
			if is_instance_valid(self) and _live_show == show_ref and not show_ref.call("user_exited") and not _closed:
				_tune(_idx, true, true)
		)
		_live_show.call("run_episode")
		return
	_vp.visible = true
	if ResourceLoader.exists(path):
		var st = load(path)
		if st:
			Boolage.mark_seen(path)
			_vp.stream = st
			_vp.play()
			if not from_start:
				var slen: float = _vp.get_stream_length()
				if slen > 4.0:
					var offset: float = fmod(Time.get_unix_time_from_system() + float(_idx) * 37.0, slen - 2.0)
					_vp.stream_position = offset
			else:
				_record_watched(_idx)


func _record_watched(idx: int) -> void:
	var seen: Dictionary = Game.flags.get("tv_channels", {})
	var k := str(CHANNELS[idx]["ch"])
	if seen.has(k):
		return
	seen[k] = true
	Game.flags["tv_channels"] = seen
	if seen.size() >= CHANNELS.size():
		Game.achieve("couch_chud")
