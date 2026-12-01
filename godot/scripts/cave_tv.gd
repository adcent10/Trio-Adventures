# CaveTV: the Cave Cable TV player (casino step 7; Gemini 11/29 from Ebain's specs, merged by asar; remote 11/30 asar).
# Channels air continuously (live drop-in); A/D or Left/Right surfs channels with a static snow burst, R restarts,
# Space pause/play, Z slow-mo, X fast-forward, [ / ] skip -10s/+10s, the scrub bar seeks, C CRT, F fullscreen,
# G channel guide, M mute, H hides the HUD, E/Esc exits. The controls live on a TV-remote panel at the right.
class_name CaveTV
extends Control

signal closed

const DUR_CHIPOTLE := 75.4   # tv_chipotle.ogv length
const CHANNELS := [   # "dur" = seconds (get_stream_length() is 0 for .ogv, so live airing + the scrub bar use these)
	{ "ch": 67, "name": "Dulbmeethus Weather", "path": "res://assets/video/tv_weather.ogv", "dur": 121.0 },
	{ "ch": 23, "name": "Cookin' in de Bih with Skorn", "path": "res://assets/video/tv_cooking.ogv", "dur": 70.0 },   # Ebain's titles (don't rename)
	{ "ch": 51, "name": "Metocin Mattias: You ARE the Father", "path": "res://assets/video/tv_father.ogv", "dur": 152.0 },
	{ "ch": 76, "name": "Goblin Tank", "path": "res://assets/video/tv_goblin_tank.ogv", "dur": 229.0 },
	{ "ch": 14, "name": "Rise of Dulbmeethus", "path": "res://assets/video/tv_rise_of_dulbmeethus.ogv", "dur": 264.0 },
	{ "ch": 29, "name": "The Camp Days", "path": "res://assets/video/tv_camp_days.ogv", "dur": 221.0 },
	{ "ch": 42, "name": "The Chud House Reckoning", "path": "res://assets/video/tv_chud_house_reckoning.ogv", "dur": 517.0 },
	{ "ch": 88, "name": "On Some Rashaad Shi", "path": "res://assets/video/tv_on_some_rashaad_shi.ogv", "dur": 68.0 },
	{ "ch": 19, "name": "Deloye Lore: The Movie", "path": "res://assets/video/tv_deloye_movie.ogv", "dur": 86.0 },
	{ "ch": 99, "name": "Diddy Chud Sleep Sounds", "path": "res://assets/video/tv_sleep_sounds.ogv", "dur": 91.0 },
	{ "ch": 31, "name": "Cops Chudmoor", "path": "res://assets/video/tv_cops_chudmoor.ogv", "dur": 63.8 },   # Ebain's title
	{ "ch": 64, "name": "Chudmoor Cribs", "path": "res://assets/video/tv_mtv_da_crib.ogv", "dur": 75.5 },   # Ebain's title
	# Ch 55: was a LIVE code show with choices; Ebain 11/30 "should play like the rest": rendered by tools/tv_render
	{ "ch": 55, "name": "The Trio Goes to Chipotle", "path": "res://assets/video/tv_chipotle.ogv", "dur": DUR_CHIPOTLE },
	# Ch 77 LIVE Goblin Tank (Chudmoor Edition) is vaulted (Ebain 11/30: too close to Goblin Tank, needs work).
	# tv_goblin_tank.gd stays; to bring it back: { "ch": 77, "name": "LIVE: Goblin Tank (Chudmoor Edition)", "path": "live:goblin_tank" },
]
const LIVE_SHOWS := ["live:chipotle", "live:goblin_tank"]   # paths of the LIVE channels (see _mount_live)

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
var nested := false   # Asar 11/30: opened from Charis's PC (ChudFlix): the PC already owns lv.busy / freeze_all, so don't touch them
var _live_t := 0.0

var _layer: CanvasLayer
var _bezel: PanelContainer
var _screen_host: AspectRatioContainer
var _live_show: Control   # the running LIVE show (tv_chipotle.gd / tv_goblin_tank.gd), or null
var _vp: VideoStreamPlayer
var _crt_overlay: ColorRect
var _static_rect: ColorRect
var _osd: PanelContainer
var _osd_lbl: Label
var _guide: PanelContainer
var _guide_box: VBoxContainer
var _controls_bar: Control   # the remote (right side) + the timeline bar share H-hide
var _remote: PanelContainer
var _timeline: PanelContainer
var _scrub: HSlider
var _t_lbl: Label
var _play_btn: Button
var _slow_btn: Button
var _fast_btn: Button
var _scrubbing := false
var _speed := 1.0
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


## ChudFlix (Charis's PC): the same TV + CHUDVISION remote, every channel in CHANNELS (new channels show up by themselves).
## Like watch() it does nothing headless / in shots_mode unless force is set (tour tests use force under xvfb).
static func watch_nested(level: Node, force := false) -> void:
	Game.set_flag("tvWatched")
	if not force and (DisplayServer.get_name() == "headless" or (level != null and level.get("shots_mode"))):
		return
	var tv := CaveTV.new()
	tv.lv = level
	tv.nested = true
	await tv._run()
	tv.free()


func _run() -> void:
	if not nested:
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
	_vp.finished.connect(func(): _tune(_idx, true, false, true))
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

	# Channel guide: overlays the left of the screen, inside the viewport, scrolls if it ever runs long
	_guide = PanelContainer.new()
	_guide.anchor_left = 0.0; _guide.anchor_right = 0.0; _guide.anchor_top = 0.0; _guide.anchor_bottom = 0.84
	_guide.offset_left = 28; _guide.offset_right = 28 + 380; _guide.offset_top = 70; _guide.offset_bottom = 0
	_guide.add_theme_stylebox_override("panel", UITheme.panel(0.95))
	_guide.visible = false
	root.add_child(_guide)
	var gscroll := ScrollContainer.new()
	gscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_guide.add_child(gscroll)
	_guide_box = VBoxContainer.new()
	_guide_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_box.add_theme_constant_override("separation", 5)
	gscroll.add_child(_guide_box)
	_guide_box.add_child(UITheme.lbl("CHUDFLIX LIBRARY" if nested else "CAVE CABLE GUIDE", 17, "accent", UITheme.head_font()))
	for i in CHANNELS.size():
		var c: Dictionary = CHANNELS[i]
		var idx_copy: int = i
		var cb := UITheme.button("Ch %d · %s" % [int(c["ch"]), String(c["name"])], 13.5)
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.clip_text = true
		cb.mouse_filter = Control.MOUSE_FILTER_PASS
		cb.pressed.connect(func(): _tune(idx_copy, false, true))
		_guide_box.add_child(cb)

	_controls_bar = Control.new()
	_controls_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_controls_bar)
	_build_timeline()
	_build_remote()

	_apply_frame()
	_idx = int(lv.get_meta("cave_tv_idx", 0)) % CHANNELS.size()
	_tune(_idx, false, false)
	await lv.get_tree().process_frame   # the E that opened the TV is still "just pressed" this frame

	while not _closed and is_instance_valid(lv):
		var dt := lv.get_process_delta_time()
		_live_t += dt
		if _live_t >= 2.0:
			_record_watched(_idx)
		_update_timeline()
		if _live_on() and _live_show.call("user_exited"):
			_closed = true
			continue
		if Input.is_action_just_pressed("ui_left") or Input.is_key_pressed(KEY_A) and _just_key(KEY_A):
			_tune((_idx - 1 + CHANNELS.size()) % CHANNELS.size(), false, true)
		elif Input.is_action_just_pressed("ui_right") or _just_key(KEY_D):
			_tune((_idx + 1) % CHANNELS.size(), false, true)
		elif _just_key(KEY_R):
			_tune(_idx, true, false)
		elif _just_key(KEY_SPACE):
			_toggle_pause()
		elif _just_key(KEY_Z):
			_set_speed(1.0 if _speed == 0.5 else 0.5)
		elif _just_key(KEY_X):
			_set_speed(1.0 if _speed == 2.0 else 2.0)
		elif _just_key(KEY_BRACKETLEFT):
			_skip(-10.0)
		elif _just_key(KEY_BRACKETRIGHT):
			_skip(10.0)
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
			if not _hud_on:
				_guide_on = false
				_guide.visible = false
		elif Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause") or (not _live_on() and Input.is_action_just_pressed("interact")):
			_closed = true   # (E advances a LIVE show's dialogue instead of closing)
		await lv.get_tree().process_frame

	lv.set_meta("cave_tv_idx", _idx)
	_stop_live()
	if is_instance_valid(_vp):
		_vp.stop()
	if _mus_idx != -1:
		AudioServer.set_bus_volume_db(_mus_idx, _mus_db)
	if is_instance_valid(_layer):
		_layer.queue_free()
	if not nested:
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
	if _live_on():
		_live_show.call("set_muted", _muted)
	UITheme.play("pick")


func _apply_frame() -> void:
	if _fullscreen:
		_bezel.anchor_left = 0.0; _bezel.anchor_right = 1.0; _bezel.anchor_top = 0.0; _bezel.anchor_bottom = 1.0
		_bezel.offset_left = 0; _bezel.offset_right = 0; _bezel.offset_top = 0; _bezel.offset_bottom = 0
	else:
		_bezel.anchor_left = 0.025; _bezel.anchor_right = 0.79; _bezel.anchor_top = 0.04; _bezel.anchor_bottom = 0.86
		_bezel.offset_left = 0; _bezel.offset_right = 0; _bezel.offset_top = 0; _bezel.offset_bottom = 0


func _tune(new_idx: int, from_start: bool, snow_burst: bool, keep_speed := false) -> void:
	_idx = new_idx
	_live_t = 0.0
	var c: Dictionary = CHANNELS[_idx]
	var path: String = c["path"]
	_osd_lbl.text = ("CHUDFLIX  ·  " if nested else "") + "CH %d  ·  %s" % [int(c["ch"]), String(c["name"]).to_upper()]
	if snow_burst:   # a manual flip (A/D, the remote, the guide)
		Game.achieve("channel_surfing")
		lv.play_sound("ui_switch", -3.0)
		var sm := _static_rect.material as ShaderMaterial
		sm.set_shader_parameter("amount", 0.92)
		var tw := lv.create_tween()
		tw.tween_method(func(v: float): sm.set_shader_parameter("amount", v), 0.92, 0.0, 0.28)
	_stop_live()
	_vp.stop()
	_vp.visible = true
	_vp.paused = false
	if LIVE_SHOWS.has(path):   # a LIVE show: mount it over the screen, restart it when it ends
		_vp.visible = false
		_live_show = _mount_live(path, int(c["ch"]))
		_screen_host.move_child(_live_show, _vp.get_index() + 1)
		_live_show.call("set_muted", _muted)
		var show_ref: Control = _live_show
		show_ref.connect("finished", func():
			if is_instance_valid(self) and _live_show == show_ref and not show_ref.call("user_exited") and not _closed:
				_tune(_idx, true, true)
		)
		show_ref.call("run_episode")
		_record_watched(_idx)
		_refresh_remote()
		return
	if not keep_speed:
		_set_speed(1.0, true)
	if _scrub:
		_scrub.max_value = _dur()
	if ResourceLoader.exists(path):
		var st = load(path)
		if st:
			Boolage.mark_seen(path)
			_vp.stream = st
			_vp.play()
			_vp.speed_scale = _speed
			if not from_start:
				var slen := _dur()
				if slen > 4.0:   # live airing: every channel runs on the wall clock, so flipping back lands later on
					var offset: float = fmod(Time.get_unix_time_from_system() + float(_idx) * 37.0, slen - 2.0)
					_vp.stream_position = offset
			else:
				_record_watched(_idx)
	_refresh_remote()


func _mount_live(path: String, ch: int) -> Control:
	if path == "live:goblin_tank":
		return TvGoblinTank.mount(_screen_host, lv, ch)
	return TvChipotle.mount(_screen_host, lv, ch)


func _live_on() -> bool:
	return _live_show != null and is_instance_valid(_live_show)


func _stop_live() -> void:
	if _live_on():
		_live_show.call("stop")
	_live_show = null


func _dur() -> float:
	var d := float(CHANNELS[_idx].get("dur", 0.0))
	if d <= 0.0 and is_instance_valid(_vp):
		d = _vp.get_stream_length()
	return maxf(d, 1.0)


# --- The remote --------------------------------------------------------------------------------------

func _build_timeline() -> void:
	_timeline = PanelContainer.new()
	_timeline.anchor_left = 0.025; _timeline.anchor_right = 0.79; _timeline.anchor_top = 0.88; _timeline.anchor_bottom = 0.96
	_timeline.add_theme_stylebox_override("panel", UITheme.panel(0.9))
	_controls_bar.add_child(_timeline)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_timeline.add_child(row)
	_scrub = HSlider.new()
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scrub.min_value = 0.0
	_scrub.max_value = 100.0
	_scrub.step = 0.1
	_scrub.custom_minimum_size = Vector2(0, 26)
	_scrub.drag_started.connect(func(): _scrubbing = true)
	_scrub.drag_ended.connect(func(_changed: bool):
		_scrubbing = false
		_seek(_scrub.value))
	_scrub.value_changed.connect(func(v: float):   # click on the track (no drag) seeks straight away
		if not _scrubbing:
			_seek(v))
	row.add_child(_scrub)
	_t_lbl = UITheme.lbl("0:00 / 0:00", 16, Color("#7dff9a"), UITheme.head_font())
	_t_lbl.custom_minimum_size = Vector2(130, 0)
	_t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(_t_lbl)


func _remote_btn(text: String, cb: Callable, tint := Color("#2a2a30"), fsize := 13.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", UITheme.head_font())
	b.add_theme_font_size_override("font_size", int(fsize))
	b.add_theme_color_override("font_color", Color("#e8e4da"))
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = tint.lightened(0.18) if st == "hover" else (tint.darkened(0.3) if st == "pressed" else tint)
		sb.set_corner_radius_all(14)
		sb.border_color = Color(0, 0, 0, 0.6)
		sb.border_width_bottom = 3 if st != "pressed" else 1
		sb.content_margin_left = 4; sb.content_margin_right = 4
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func():
		UITheme.play("pick")
		cb.call())
	return b


func _build_remote() -> void:
	_remote = PanelContainer.new()
	_remote.anchor_left = 0.81; _remote.anchor_right = 0.975; _remote.anchor_top = 0.04; _remote.anchor_bottom = 0.96
	var body := StyleBoxFlat.new()   # a chunky black plastic remote
	body.bg_color = Color("#141418")
	body.border_color = Color("#3a3a44")
	body.set_border_width_all(3)
	body.set_corner_radius_all(40)
	body.shadow_color = Color(0, 0, 0, 0.6)
	body.shadow_size = 10
	body.content_margin_left = 16; body.content_margin_right = 16
	body.content_margin_top = 18; body.content_margin_bottom = 18
	_remote.add_theme_stylebox_override("panel", body)
	_controls_bar.add_child(_remote)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 9)
	_remote.add_child(col)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var brand := UITheme.lbl("CHUDVISION", 12, Color("#8f6e33"), UITheme.head_font())
	brand.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(brand)
	var power := _remote_btn("OFF", func(): _closed = true, Color("#a3201c"), 12.0)
	power.size_flags_horizontal = Control.SIZE_SHRINK_END
	power.custom_minimum_size = Vector2(54, 38)
	power.tooltip_text = "Turn it off [Esc]"
	top.add_child(power)

	col.add_child(_remote_label("CHANNEL"))
	var chs := HBoxContainer.new()
	chs.add_theme_constant_override("separation", 8)
	col.add_child(chs)
	chs.add_child(_remote_btn("CH -", func(): _tune((_idx - 1 + CHANNELS.size()) % CHANNELS.size(), false, true), Color("#26324a"), 15.0))
	chs.add_child(_remote_btn("CH +", func(): _tune((_idx + 1) % CHANNELS.size(), false, true), Color("#26324a"), 15.0))

	col.add_child(_remote_label("PLAYBACK"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	col.add_child(grid)
	grid.add_child(_remote_btn("-10s", func(): _skip(-10.0)))
	_play_btn = _remote_btn("PAUSE", func(): _toggle_pause(), Color("#2f5a34"), 12.0)
	grid.add_child(_play_btn)
	grid.add_child(_remote_btn("+10s", func(): _skip(10.0)))
	_slow_btn = _remote_btn("SLOW", func(): _set_speed(1.0 if _speed == 0.5 else 0.5), Color("#2a2a30"), 12.0)
	grid.add_child(_slow_btn)
	grid.add_child(_remote_btn("0:00", func(): _tune(_idx, true, false), Color("#2a2a30"), 12.0))
	_fast_btn = _remote_btn("FAST", func(): _set_speed(1.0 if _speed == 2.0 else 2.0), Color("#2a2a30"), 12.0)
	grid.add_child(_fast_btn)

	col.add_child(_remote_label("PICTURE"))
	var grid2 := GridContainer.new()
	grid2.columns = 2
	grid2.add_theme_constant_override("h_separation", 8)
	grid2.add_theme_constant_override("v_separation", 8)
	col.add_child(grid2)
	grid2.add_child(_remote_btn("GUIDE", func(): _guide_on = not _guide_on; _guide.visible = _guide_on, Color("#4a3a1c"), 12.0))
	grid2.add_child(_remote_btn("MUTE", func(): _toggle_mute(), Color("#2a2a30"), 12.0))
	grid2.add_child(_remote_btn("CRT", func(): _toggle_crt(), Color("#2a2a30"), 12.0))
	grid2.add_child(_remote_btn("FULL", func(): _toggle_fullscreen(), Color("#2a2a30"), 12.0))

	col.add_child(_remote_label("DOWNLOAD"))   # (Ebain 11/30) save this episode to your PC as an .mp4
	var dl := _remote_btn("SAVE EPISODE", func(): _save_episode(), Color("#1f4a5a"), 12.0)
	col.add_child(dl)
	_dl_lbl = UITheme.lbl("", 10, Color("#bfb7a6"))
	_dl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_dl_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var keys := UITheme.lbl("A/D ch · Space pause · Z slow · X fast\n[ ] skip · G guide · H hide · Esc off", 11, Color("#8a8478"))
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(keys)


var _dl_lbl: Label
var _dl_busy := false
func _save_episode() -> void:
	var v := VideoCatalog.by_path(String(CHANNELS[_idx]["path"]))
	if v.is_empty() or _dl_busy:
		return
	_dl_busy = true
	await VideoCatalog.download(self, v, func(t):
		if is_instance_valid(_dl_lbl):
			_dl_lbl.text = t)
	_dl_busy = false


func _remote_label(t: String) -> Label:
	var l := UITheme.lbl(t, 10, Color("#6f6a60"), UITheme.head_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _toggle_pause() -> void:
	_vp.paused = not _vp.paused
	_refresh_remote()


func _set_speed(v: float, quiet := false) -> void:
	_speed = v
	if is_instance_valid(_vp):
		_vp.speed_scale = v
	if not quiet:
		_refresh_remote()


func _skip(sec: float) -> void:
	_seek(_vp.stream_position + sec)


func _seek(t: float) -> void:
	if not is_instance_valid(_vp) or _vp.stream == null:
		return
	t = clampf(t, 0.0, _dur() - 0.5)
	if absf(t - _vp.stream_position) < 0.25:
		return
	_vp.stream_position = t
	_update_timeline()


func _update_timeline() -> void:
	if _scrub == null or not is_instance_valid(_vp):
		return
	var pos := _vp.stream_position
	if not _scrubbing:
		_scrub.set_value_no_signal(pos)
	var shown := _scrub.value if _scrubbing else pos
	var tag := ""
	if _vp.paused:
		tag = "  ||"
	elif _speed == 0.5:
		tag = "  0.5x"
	elif _speed == 2.0:
		tag = "  2x"
	_t_lbl.text = "%s / %s%s" % [_clock(shown), _clock(_dur()), tag]


func _clock(t: float) -> String:
	var s := int(maxf(t, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


func _refresh_remote() -> void:
	if _play_btn == null:
		return
	_play_btn.text = "PLAY" if _vp.paused else "PAUSE"
	_slow_btn.modulate = Color(1.4, 1.25, 0.6) if _speed == 0.5 else Color.WHITE
	_fast_btn.modulate = Color(1.4, 1.25, 0.6) if _speed == 2.0 else Color.WHITE
	_update_timeline()


func _record_watched(idx: int) -> void:
	var seen: Dictionary = Game.flags.get("tv_channels", {})
	var k := str(CHANNELS[idx]["ch"])
	if seen.has(k):
		return
	seen[k] = true
	Game.flags["tv_channels"] = seen
	var have := 0   # count current numbers only (old saves may hold the pre-11/30 Ch 1/2/4 keys)
	for c in CHANNELS:
		if seen.has(str(c["ch"])):
			have += 1
	if have >= CHANNELS.size():
		Game.achieve("couch_chud")
