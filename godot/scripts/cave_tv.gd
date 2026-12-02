# CaveTV: the Cave Cable TV player (casino step 7; Gemini 11/29 from Ebain's specs, merged by asar; remote 11/30 asar).
# Channels air continuously (live drop-in); A/D or Left/Right surfs channels with a static snow burst, R restarts,
# Space pause/play, Z slow-mo, X fast-forward, [ / ] skip -10s/+10s, the scrub bar seeks, C CRT, F fullscreen,
# G channel guide, M mute, H hides the HUD, E/Esc exits. Up/Down volume, I info banner, 0-9 type a channel number.
# 12/01 redesign (Ebain: "I need it amazing looking like the remote and everything"): a wood-cabinet CRT set whose
# glow follows the picture, a real-looking remote (LCD, rockers, D-pad, colour keys), a cable-style channel banner
# and a Prevue-style guide with pictures (assets/video/thumbs). The drawn parts are in tv_widgets.gd.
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

# ---- the set (TV redesign 12/01) -------------------------------------------------------------------------------
const WOOD := "res://assets/textures/dark_wood/albedo.jpg"     # Poly Haven, CC0
const WALL := "res://assets/textures/dark_paneled_wood/albedo.jpg"
const THUMBS := "res://assets/video/thumbs/%s.jpg"             # guide previews (one frame of each video, 384x216)
const C_LCD := Color("#7dff9a")
const C_BRASS := Color("#c9a961")
const C_INK := Color("#e8e4da")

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
var _vol := 0.8        # the remote's VOL (0..1), on top of the game's own volume

var _layer: CanvasLayer
var _root: Control
var _glow: TextureRect          # the TV's light on the wall behind it (follows the picture's colour)
var _glow_col := Color(0.3, 0.35, 0.5)
var _glow_t := 0.0
var _set: Control               # cabinet + tube + side panel + the scrub bar
var _cabinet: ColorRect
var _tube: PanelContainer
var _side: VBoxContainer
var _bezel: Control             # (old name kept: the thing _apply_frame moves)
var _screen_host: AspectRatioContainer
var _screen_fx: Control         # power on/off squash
var _screen: Control            # the picture area: video + every overlay on it
var _live_show: Control         # the running LIVE show (tv_chipotle.gd / tv_goblin_tank.gd), or null
var _vp: VideoStreamPlayer
var _crt_overlay: ColorRect
var _static_rect: ColorRect
var _glass: ColorRect
var _osd: Control               # the channel banner (slides up on every tune)
var _osd_lbl: Label             # banner title
var _osd_seg: TvWidgets.SevenSeg
var _osd_sub: Label
var _osd_bar: ProgressBar
var _osd_next: Label
var _osd_new: Label
var _osd_tw: Tween
var _osd_hide_at := 0.0
var _pill: PanelContainer       # PAUSED / 2x / MUTED, top left of the picture
var _pill_lbl: Label
var _bug: Label                 # station bug, top right
var _guide: Control
var _guide_box: VBoxContainer
var _guide_rows: Array = []
var _guide_sel := 0
var _guide_thumb: TextureRect
var _guide_title: Label
var _guide_info: Label
var _guide_clock: Label
var _guide_scroll: ScrollContainer
var _controls_bar: Control      # the remote (H hides it)
var _remote: PanelContainer
var _lcd: TvWidgets.SevenSeg
var _lcd_state: Label
var _knob_ch: TvWidgets.Knob
var _knob_vol: TvWidgets.Knob
var _led: Panel
var _timeline: Control
var _scrub: HSlider
var _t_seg: TvWidgets.SevenSeg
var _t_total: Label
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
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_layer.add_child(_root)
	_build_room()
	_build_set()
	_build_banner()
	_build_guide()
	_controls_bar = Control.new()
	_controls_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_controls_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_controls_bar)
	_build_remote()
	_apply_frame()
	_root.modulate.a = 0.0
	lv.create_tween().tween_property(_root, "modulate:a", 1.0, 0.25)

	_idx = int(lv.get_meta("cave_tv_idx", 0)) % CHANNELS.size()
	_tune(_idx, false, false)
	_power_anim(true)
	await lv.get_tree().process_frame   # the E that opened the TV is still "just pressed" this frame

	while not _closed and is_instance_valid(lv):
		var dt := lv.get_process_delta_time()
		_live_t += dt
		if _live_t >= 2.0:
			_record_watched(_idx)
		_update_timeline()
		_update_glow(dt)
		if _osd.visible and _osd_hide_at > 0.0 and Time.get_ticks_msec() / 1000.0 > _osd_hide_at:
			_hide_banner()
		if _live_on() and _live_show.call("user_exited"):
			_closed = true
			continue
		if _guide_on:   # the guide has the keys: up/down pick, E/Enter watch, G/Esc close
			if Input.is_action_just_pressed("ui_up") or _just_key(KEY_W):
				_guide_select(_guide_sel - 1)
			elif Input.is_action_just_pressed("ui_down") or _just_key(KEY_S):
				_guide_select(_guide_sel + 1)
			elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_accept"):
				_tune(_guide_sel, false, true)
				_show_guide(false)
			elif _just_key(KEY_G) or Input.is_action_just_pressed("ui_cancel"):
				_show_guide(false)
			await lv.get_tree().process_frame
			continue
		if _typed != "" and Time.get_ticks_msec() / 1000.0 - _typed_at > 1.6:
			_commit_typed()   # one digit then a pause = that channel number (e.g. a single 9 would be Ch 9)
		for dk in 10:
			if _just_key(KEY_0 + dk) or _just_key(KEY_KP_0 + dk):
				_digit(dk)
		if Input.is_action_just_pressed("ui_left") or Input.is_key_pressed(KEY_A) and _just_key(KEY_A):
			_ch_step(-1)
		elif Input.is_action_just_pressed("ui_right") or _just_key(KEY_D):
			_ch_step(1)
		elif Input.is_action_just_pressed("ui_up"):
			_set_vol(_vol + 0.1)
		elif Input.is_action_just_pressed("ui_down"):
			_set_vol(_vol - 0.1)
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
			_show_guide(true)
		elif _just_key(KEY_I):
			_show_banner()
		elif _just_key(KEY_M):
			_toggle_mute()
		elif _just_key(KEY_H):
			_hud_on = not _hud_on
			_apply_frame()
		elif Input.is_action_just_pressed("ui_cancel") or (InputMap.has_action("pause") and Input.is_action_just_pressed("pause")) or (not _live_on() and Input.is_action_just_pressed("interact")):
			_closed = true   # (E advances a LIVE show's dialogue instead of closing)
		await lv.get_tree().process_frame

	lv.set_meta("cave_tv_idx", _idx)
	if is_instance_valid(_screen_fx):
		await _power_anim(false)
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


# ---- building the room + the set --------------------------------------------------------------------------------

func _build_room() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("#07060a")
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(bg)
	if ResourceLoader.exists(WALL):   # dark wood panelling, barely there
		var wall := TextureRect.new()
		wall.texture = load(WALL)
		wall.stretch_mode = TextureRect.STRETCH_TILE
		wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		wall.modulate = Color(0.16, 0.12, 0.11)
		wall.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_root.add_child(wall)
	_glow = TextureRect.new()   # the picture's light spilling onto the wall
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 0.9))
	gr.set_color(1, Color(1, 1, 1, 0.0))
	gr.add_point(0.5, Color(1, 1, 1, 0.35))
	g.gradient = gr
	g.width = 256
	g.height = 256
	_glow.texture = g
	_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow.anchor_left = -0.2; _glow.anchor_right = 0.98; _glow.anchor_top = -0.45; _glow.anchor_bottom = 1.35
	_glow.modulate = _glow_col
	_root.add_child(_glow)
	var floor_shade := TextureRect.new()   # the floor / a sideboard edge in shadow at the bottom
	var fg := GradientTexture2D.new()
	fg.fill_from = Vector2(0, 0)
	fg.fill_to = Vector2(0, 1)
	var fgr := Gradient.new()
	fgr.set_color(0, Color(0, 0, 0, 0))
	fgr.set_color(1, Color(0, 0, 0, 0.85))
	fg.gradient = fgr
	floor_shade.texture = fg
	floor_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	floor_shade.anchor_left = 0; floor_shade.anchor_right = 1; floor_shade.anchor_top = 0.62; floor_shade.anchor_bottom = 1
	floor_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(floor_shade)


func _build_set() -> void:
	_set = Control.new()
	_set.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_set)
	_bezel = _set
	var shadow := Panel.new()   # the set's shadow on the wall
	var shs := StyleBoxFlat.new()
	shs.bg_color = Color(0, 0, 0, 0.0)
	shs.shadow_color = Color(0, 0, 0, 0.7)
	shs.shadow_size = 28
	shs.shadow_offset = Vector2(0, 14)
	shs.set_corner_radius_all(30)
	shadow.add_theme_stylebox_override("panel", shs)
	shadow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set.add_child(shadow)
	_cabinet = TvWidgets.shader_rect(TvWidgets.CABINET_SHADER)
	_cabinet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if ResourceLoader.exists(WOOD):
		(_cabinet.material as ShaderMaterial).set_shader_parameter("wood", load(WOOD))
	TvWidgets.track_size(_cabinet)
	_set.add_child(_cabinet)

	# the picture tube: black plastic surround, rounded, the screen inside it
	_tube = PanelContainer.new()
	var ts := StyleBoxFlat.new()
	ts.bg_color = Color("#070708")
	ts.border_color = Color("#1d1c1f")
	ts.set_border_width_all(10)
	ts.set_corner_radius_all(30)
	ts.content_margin_left = 14; ts.content_margin_right = 14; ts.content_margin_top = 14; ts.content_margin_bottom = 14
	_tube.add_theme_stylebox_override("panel", ts)
	_tube.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set.add_child(_tube)
	_screen_fx = Control.new()
	_screen_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tube.add_child(_screen_fx)
	_screen_fx.resized.connect(func(): _screen_fx.pivot_offset = _screen_fx.size * 0.5)
	_screen_host = AspectRatioContainer.new()
	_screen_host.ratio = 16.0 / 9.0
	_screen_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen_fx.add_child(_screen_host)
	_screen = Control.new()   # AspectRatioContainer sizes its children to the box, so the overlays live in here
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.clip_contents = true
	_screen_host.add_child(_screen)
	_vp = VideoStreamPlayer.new()
	_vp.expand = true
	if AudioServer.get_bus_index("SFX") != -1:
		_vp.bus = &"SFX"
	_vp.finished.connect(func(): _tune(_idx, true, false, true))
	_vp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_vp)
	_crt_overlay = TvWidgets.shader_rect(CRT_SHADER)
	_crt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_screen.add_child(_crt_overlay)
	_static_rect = TvWidgets.shader_rect(STATIC_SHADER)
	_static_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	(_static_rect.material as ShaderMaterial).set_shader_parameter("amount", 0.0)
	_screen.add_child(_static_rect)
	_glass = TvWidgets.shader_rect(TvWidgets.GLASS_SHADER)
	_glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	TvWidgets.track_size(_glass)
	_screen.add_child(_glass)
	_bug = UITheme.lbl("CHUDFLIX" if nested else "CAVE CABLE", 13, Color(1, 1, 1, 0.42), UITheme.head_font())
	_bug.anchor_left = 1.0; _bug.anchor_right = 1.0; _bug.offset_left = -170; _bug.offset_right = -22; _bug.offset_top = 16
	_bug.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bug.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	_bug.add_theme_constant_override("outline_size", 4)
	_screen.add_child(_bug)
	_pill = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0, 0, 0, 0.6)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 10; ps.content_margin_right = 10; ps.content_margin_top = 3; ps.content_margin_bottom = 4
	_pill.add_theme_stylebox_override("panel", ps)
	_pill.position = Vector2(22, 16)
	_pill.visible = false
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_pill)
	_pill_lbl = UITheme.lbl("", 15, C_LCD, TvWidgets.mono_font())
	_pill.add_child(_pill_lbl)

	# the right-hand side of the cabinet: badge, speaker, knobs, power light
	_side = VBoxContainer.new()
	_side.add_theme_constant_override("separation", 10)
	_side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_set.add_child(_side)
	var badge := PanelContainer.new()
	var bs := StyleBoxFlat.new()
	bs.bg_color = Color("#1a1512")
	bs.border_color = C_BRASS
	bs.set_border_width_all(2)
	bs.set_corner_radius_all(5)
	bs.content_margin_top = 4; bs.content_margin_bottom = 5
	badge.add_theme_stylebox_override("panel", bs)
	var bl := UITheme.lbl("CHUDVISION", 13, C_BRASS, UITheme.head_font())
	bl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_child(bl)
	_side.add_child(badge)
	var grille := TvWidgets.Grille.new()
	grille.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_side.add_child(grille)
	_knob_ch = TvWidgets.Knob.new()
	_knob_ch.label = "CHANNEL"
	_knob_ch.custom_minimum_size = Vector2(0, 92)
	_knob_ch.mouse_filter = Control.MOUSE_FILTER_STOP
	_knob_ch.tooltip_text = "Click: next channel · right-click: back"
	_knob_ch.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			_ch_step(-1 if e.button_index == MOUSE_BUTTON_RIGHT else 1))
	_side.add_child(_knob_ch)
	_knob_vol = TvWidgets.Knob.new()
	_knob_vol.label = "VOLUME"
	_knob_vol.custom_minimum_size = Vector2(0, 92)
	_knob_vol.mouse_filter = Control.MOUSE_FILTER_STOP
	_knob_vol.tooltip_text = "Scroll or click/right-click: volume"
	_knob_vol.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_LEFT]:
				_set_vol(_vol + 0.1)
			elif e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT]:
				_set_vol(_vol - 0.1))
	_side.add_child(_knob_vol)
	var led_row := HBoxContainer.new()
	led_row.alignment = BoxContainer.ALIGNMENT_CENTER
	led_row.add_theme_constant_override("separation", 6)
	_side.add_child(led_row)
	_led = Panel.new()
	_led.custom_minimum_size = Vector2(9, 9)
	var ls := StyleBoxFlat.new()
	ls.bg_color = Color("#ff3b30")
	ls.set_corner_radius_all(5)
	ls.shadow_color = Color(1, 0.2, 0.15, 0.8)
	ls.shadow_size = 5
	_led.add_theme_stylebox_override("panel", ls)
	led_row.add_child(_led)
	led_row.add_child(UITheme.lbl("POWER", 10, Color("#a8936a"), UITheme.head_font()))

	_build_timeline()


func _apply_frame() -> void:
	var full := _fullscreen
	_cabinet.visible = not full
	_side.visible = not full
	_glow.visible = not full
	(_tube.get_theme_stylebox("panel") as StyleBoxFlat).set_corner_radius_all(0 if full else 30)
	(_tube.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(0 if full else 10)
	var ts := _tube.get_theme_stylebox("panel") as StyleBoxFlat
	for m in ["content_margin_left", "content_margin_right", "content_margin_top", "content_margin_bottom"]:
		ts.set(m, 0.0 if full else 14.0)
	_glass.visible = not full
	var wide := full or not _hud_on   # no remote: the set gets the whole room
	if full:
		_set.anchor_left = 0.0; _set.anchor_right = 1.0; _set.anchor_top = 0.0; _set.anchor_bottom = 1.0
	elif wide:
		_set.anchor_left = 0.1; _set.anchor_right = 0.9; _set.anchor_top = 0.06; _set.anchor_bottom = 0.94
	else:
		_set.anchor_left = 0.022; _set.anchor_right = 0.755; _set.anchor_top = 0.11; _set.anchor_bottom = 0.89
	for k in ["offset_left", "offset_right", "offset_top", "offset_bottom"]:
		_set.set(k, 0.0)
	# inside the set: tube left, side panel right, the scrub bar along the bottom rail
	if full:
		_tube.anchor_left = 0; _tube.anchor_right = 1; _tube.anchor_top = 0; _tube.anchor_bottom = 1
		_timeline.anchor_left = 0.02; _timeline.anchor_right = 0.98; _timeline.anchor_top = 0.92; _timeline.anchor_bottom = 0.985
	else:
		_tube.anchor_left = 0.03; _tube.anchor_right = 0.83; _tube.anchor_top = 0.045; _tube.anchor_bottom = 0.87
		_side.anchor_left = 0.855; _side.anchor_right = 0.975; _side.anchor_top = 0.06; _side.anchor_bottom = 0.86
		_timeline.anchor_left = 0.03; _timeline.anchor_right = 0.975; _timeline.anchor_top = 0.895; _timeline.anchor_bottom = 0.965
	for n in [_tube, _side, _timeline]:
		for k in ["offset_left", "offset_right", "offset_top", "offset_bottom"]:
			n.set(k, 0.0)
	_controls_bar.visible = _hud_on and not full
	_timeline.visible = _hud_on
	if not _hud_on:
		_show_guide(false)


## The tube warming up (a bright line opening out) / switching off (squashing to a dot).
func _power_anim(on: bool) -> void:
	_screen_fx.pivot_offset = _screen_fx.size * 0.5
	var tw := lv.create_tween()
	if on:
		_screen_fx.scale = Vector2(1.0, 0.004)
		_screen_fx.modulate = Color(3, 3, 3)
		tw.tween_property(_screen_fx, "scale", Vector2(1, 1), 0.22).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(_screen_fx, "modulate", Color.WHITE, 0.45)
	else:
		lv.play_sound("ui_switch", -6.0)
		tw.tween_property(_screen_fx, "scale", Vector2(1, 0.004), 0.13).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(_screen_fx, "modulate", Color(3, 3, 3), 0.13)
		tw.tween_property(_screen_fx, "scale", Vector2(0.0, 0.004), 0.1)
		tw.parallel().tween_property(_root, "modulate:a", 0.0, 0.18)
	await tw.finished


## The wall glow follows the picture (a tiny copy of the frame, 5 times a second).
func _update_glow(dt: float) -> void:
	if not _glow.visible:
		return
	_glow_t -= dt
	if _glow_t <= 0.0:
		_glow_t = 0.2
		var tex := _vp.get_video_texture() if _vp.visible else null
		if tex:
			var img := tex.get_image()
			if img and not img.is_empty():
				img.resize(4, 3, Image.INTERPOLATE_BILINEAR)
				var c := Color(0, 0, 0)
				for y in 3:
					for x in 4:
						c += img.get_pixel(x, y)
				c /= 12.0
				var v := maxf(c.v, 0.001)
				_glow_target = Color.from_hsv(c.h, minf(1.0, c.s * 1.4), clampf(v * 2.0, 0.18, 0.95))
	_glow_col = _glow_col.lerp(_glow_target, minf(1.0, dt * 3.0))
	_glow.modulate = Color(_glow_col.r, _glow_col.g, _glow_col.b, 0.9 if not _vp.paused else 0.6)
var _glow_target := Color(0.3, 0.35, 0.5)


# ---- the channel banner ------------------------------------------------------------------------------------------

func _build_banner() -> void:
	_osd = PanelContainer.new()
	_osd.anchor_left = 0.035; _osd.anchor_right = 0.965; _osd.anchor_top = 1.0; _osd.anchor_bottom = 1.0
	_osd.offset_top = -112; _osd.offset_bottom = -20
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.03, 0.05, 0.1, 0.88)
	s.border_color = Color(1, 1, 1, 0.12)
	s.border_width_top = 2
	s.set_corner_radius_all(8)
	s.content_margin_left = 0; s.content_margin_right = 16; s.content_margin_top = 0; s.content_margin_bottom = 0
	_osd.add_theme_stylebox_override("panel", s)
	_osd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_screen.add_child(_osd)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_osd.add_child(row)
	var chbox := PanelContainer.new()   # the channel number block
	var cs := StyleBoxFlat.new()
	cs.bg_color = Color("#123a8a")
	cs.corner_radius_top_left = 8; cs.corner_radius_bottom_left = 8
	cs.content_margin_left = 16; cs.content_margin_right = 16
	chbox.add_theme_stylebox_override("panel", cs)
	row.add_child(chbox)
	var chcol := VBoxContainer.new()
	chcol.alignment = BoxContainer.ALIGNMENT_CENTER
	chbox.add_child(chcol)
	var chl := UITheme.lbl("CH", 11, Color(1, 1, 1, 0.7), UITheme.head_font())
	chl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	chcol.add_child(chl)
	_osd_seg = TvWidgets.SevenSeg.new()
	_osd_seg.digit_w = 22.0
	_osd_seg.thick = 4.2
	_osd_seg.on_color = Color.WHITE
	_osd_seg.off_color = Color(1, 1, 1, 0.07)
	chcol.add_child(_osd_seg)
	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.alignment = BoxContainer.ALIGNMENT_CENTER
	info.add_theme_constant_override("separation", 3)
	row.add_child(info)
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 10)
	info.add_child(trow)
	_osd_lbl = UITheme.lbl("", 24, Color.WHITE, UITheme.head_font())
	_osd_lbl.clip_text = true
	_osd_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(_osd_lbl)
	_osd_new = UITheme.lbl(" NEW ", 12, Color("#1a1200"), UITheme.head_font())
	var ns := StyleBoxFlat.new()
	ns.bg_color = Color("#ffd23f")
	ns.set_corner_radius_all(4)
	ns.content_margin_left = 5; ns.content_margin_right = 5
	_osd_new.add_theme_stylebox_override("normal", ns)
	_osd_new.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	trow.add_child(_osd_new)
	_osd_sub = UITheme.lbl("", 13, Color(1, 1, 1, 0.75), TvWidgets.mono_font())
	info.add_child(_osd_sub)
	_osd_bar = ProgressBar.new()
	_osd_bar.show_percentage = false
	_osd_bar.custom_minimum_size = Vector2(0, 5)
	var bb := StyleBoxFlat.new()
	bb.bg_color = Color(1, 1, 1, 0.14)
	bb.set_corner_radius_all(3)
	var bf := StyleBoxFlat.new()
	bf.bg_color = Color("#ffd23f")
	bf.set_corner_radius_all(3)
	_osd_bar.add_theme_stylebox_override("background", bb)
	_osd_bar.add_theme_stylebox_override("fill", bf)
	info.add_child(_osd_bar)
	_osd_next = UITheme.lbl("", 12, Color(1, 1, 1, 0.55), TvWidgets.mono_font())
	_osd_next.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_osd_next.custom_minimum_size = Vector2(150, 0)
	_osd_next.clip_text = true
	_osd_next.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_osd_next)
	_osd.visible = false


func _fill_banner() -> void:
	var c: Dictionary = CHANNELS[_idx]
	var nxt: Dictionary = CHANNELS[(_idx + 1) % CHANNELS.size()]
	_osd_seg.text = "%02d" % int(c["ch"])
	_osd_lbl.text = String(c["name"])
	_osd_new.visible = not Game.flags.get("tv_channels", {}).has(str(c["ch"]))
	_osd_next.text = "NEXT  CH %d\n%s" % [int(nxt["ch"]), String(nxt["name"])]
	_update_banner_time()


func _update_banner_time() -> void:
	if not _osd.visible or not is_instance_valid(_vp):
		return
	var pos := _vp.stream_position
	_osd_bar.max_value = _dur()
	_osd_bar.value = pos
	_osd_sub.text = "NOW PLAYING   %s / %s" % [_clock(pos), _clock(_dur())]


func _show_banner(secs := 4.5) -> void:
	_fill_banner()
	if _osd_tw and _osd_tw.is_running():
		_osd_tw.kill()
	if not _osd.visible:
		_osd.visible = true
		_osd.modulate.a = 0.0
		_osd.position.y += 18
	_osd_tw = lv.create_tween().set_parallel()
	_osd_tw.tween_property(_osd, "modulate:a", 1.0, 0.18)
	_osd_tw.tween_property(_osd, "offset_top", -112.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_osd_tw.tween_property(_osd, "offset_bottom", -20.0, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_osd_hide_at = Time.get_ticks_msec() / 1000.0 + secs


func _hide_banner() -> void:
	_osd_hide_at = 0.0
	if _osd_tw and _osd_tw.is_running():
		_osd_tw.kill()
	_osd_tw = lv.create_tween()
	_osd_tw.tween_property(_osd, "modulate:a", 0.0, 0.3)
	_osd_tw.tween_callback(func(): _osd.visible = false)


func _refresh_pill() -> void:
	var t := ""
	if _vp.paused:
		t = "II PAUSED"
	elif _speed == 0.5:
		t = "> 0.5x SLOW"
	elif _speed == 2.0:
		t = ">> 2x FAST"
	if _muted:
		t = (t + "   " if t != "" else "") + "MUTE"
	_pill_lbl.text = t
	_pill.visible = t != ""


# ---- the guide (Prevue style: list on the left, a picture of the selected show on the right) ---------------------

func _build_guide() -> void:
	_guide = PanelContainer.new()
	_guide.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gs := StyleBoxFlat.new()
	gs.bg_color = Color(0.02, 0.03, 0.09, 0.94)
	gs.content_margin_left = 22; gs.content_margin_right = 22; gs.content_margin_top = 16; gs.content_margin_bottom = 16
	_guide.add_theme_stylebox_override("panel", gs)
	_guide.visible = false
	_screen.add_child(_guide)
	_screen.move_child(_glass, _screen.get_child_count() - 1)   # guide over the picture + banner, under the glass
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_guide.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title := UITheme.lbl("CHUDFLIX LIBRARY" if nested else "CAVE CABLE GUIDE", 24, Color("#ffd23f"), UITheme.head_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_guide_clock = UITheme.lbl("", 16, C_LCD, TvWidgets.mono_font())
	head.add_child(_guide_clock)
	var line := ColorRect.new()
	line.color = Color(1, 0.82, 0.25, 0.4)
	line.custom_minimum_size = Vector2(0, 2)
	col.add_child(line)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 22)
	col.add_child(body)
	_guide_scroll = ScrollContainer.new()
	_guide_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_guide_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_scroll.size_flags_stretch_ratio = 1.15
	body.add_child(_guide_scroll)
	_guide_box = VBoxContainer.new()
	_guide_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_guide_box.add_theme_constant_override("separation", 4)
	_guide_scroll.add_child(_guide_box)
	_guide_rows.clear()
	for i in CHANNELS.size():
		var c: Dictionary = CHANNELS[i]
		var idx_copy: int = i
		var r := Button.new()
		r.focus_mode = Control.FOCUS_NONE
		r.custom_minimum_size = Vector2(0, 34)
		r.alignment = HORIZONTAL_ALIGNMENT_LEFT
		r.clip_text = true
		r.text = "  %02d   %s" % [int(c["ch"]), String(c["name"])]
		r.add_theme_font_override("font", UITheme.head_font())
		r.add_theme_font_size_override("font_size", 15)
		r.add_theme_color_override("font_color", C_INK)
		r.add_theme_color_override("font_hover_color", Color.WHITE)
		r.add_theme_color_override("font_pressed_color", Color.WHITE)
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(1, 1, 1, 0.05)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 6
			r.add_theme_stylebox_override(st, sb)
		r.mouse_entered.connect(func(): _guide_select(idx_copy))
		r.pressed.connect(func():
			_tune(idx_copy, false, true)
			_show_guide(false))
		_guide_box.add_child(r)
		_guide_rows.append(r)
	var prev := VBoxContainer.new()
	prev.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev.add_theme_constant_override("separation", 8)
	body.add_child(prev)
	var frame := PanelContainer.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color.BLACK
	fs.border_color = Color(1, 0.82, 0.25, 0.6)
	fs.set_border_width_all(2)
	fs.set_corner_radius_all(6)
	frame.add_theme_stylebox_override("panel", fs)
	prev.add_child(frame)
	_guide_thumb = TextureRect.new()
	_guide_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_guide_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(_guide_thumb)
	frame.resized.connect(func(): frame.custom_minimum_size.y = frame.size.x * 9.0 / 16.0)   # keep the picture 16:9
	_guide_title = UITheme.lbl("", 21, Color.WHITE, UITheme.head_font())
	_guide_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev.add_child(_guide_title)
	_guide_info = UITheme.lbl("", 14, Color(1, 1, 1, 0.7), TvWidgets.mono_font())
	_guide_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev.add_child(_guide_info)
	var hint := UITheme.lbl("W/S or ↑↓ pick · E watch · G close", 12, Color(1, 1, 1, 0.45), TvWidgets.mono_font())
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hint.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	prev.add_child(hint)


func _show_guide(on: bool) -> void:
	if on == _guide_on and _guide.visible == on:
		return
	_guide_on = on
	if on:
		_hide_banner()
		var t := Time.get_time_dict_from_system()
		_guide_clock.text = "%d:%02d %s" % [(int(t["hour"]) + 11) % 12 + 1, int(t["minute"]), "PM" if int(t["hour"]) >= 12 else "AM"]
		_guide_select(_idx)
		_guide.visible = true
		_guide.modulate.a = 0.0
		lv.create_tween().tween_property(_guide, "modulate:a", 1.0, 0.15)
		UITheme.play("pick")
	else:
		_guide.visible = false


func _guide_select(i: int) -> void:
	if _guide_rows.is_empty():
		return
	_guide_sel = (i + CHANNELS.size()) % CHANNELS.size()
	var seen: Dictionary = Game.flags.get("tv_channels", {})
	for k in _guide_rows.size():
		var r: Button = _guide_rows[k]
		var on := k == _guide_sel
		for st in ["normal", "hover", "pressed", "focus"]:
			var sb := r.get_theme_stylebox(st) as StyleBoxFlat
			sb.bg_color = Color("#123a8a") if on else (Color(1, 1, 1, 0.09) if k == _idx else Color(1, 1, 1, 0.04))
			sb.border_color = Color("#ffd23f")
			sb.border_width_left = 4 if on else 0
	var c: Dictionary = CHANNELS[_guide_sel]
	var id := String(c["path"]).get_file().get_basename()
	_guide_thumb.texture = load(THUMBS % id) if ResourceLoader.exists(THUMBS % id) else null
	_guide_title.text = "CH %d  ·  %s" % [int(c["ch"]), String(c["name"])]
	var tags := []
	tags.append(_clock(float(c.get("dur", 0.0))) + " long")
	if _guide_sel == _idx:
		tags.append("ON NOW")
	tags.append("SEEN" if seen.has(str(c["ch"])) else "NEW")
	_guide_info.text = "  ·  ".join(tags)
	(_guide_rows[_guide_sel] as Control).get_parent()   # keep the picked row in view
	_guide_scroll.ensure_control_visible(_guide_rows[_guide_sel])


# ---- tuning -------------------------------------------------------------------------------------------------------

var _typed := ""
var _typed_at := 0.0
func _digit(d: int) -> void:
	_typed += str(d)
	_typed_at = Time.get_ticks_msec() / 1000.0
	_lcd.text = (_typed + "--").left(2).lpad(3, " ")
	UITheme.play("pick")
	if _typed.length() >= 2:
		_commit_typed()


func _commit_typed() -> void:
	var n := int(_typed)
	_typed = ""
	for i in CHANNELS.size():
		if int(CHANNELS[i]["ch"]) == n:
			_tune(i, false, true)
			return
	_lcd.text = "---"   # no such channel
	lv.get_tree().create_timer(0.9).timeout.connect(func():
		if is_instance_valid(_lcd) and _typed == "":
			_refresh_remote())


func _ch_step(d: int) -> void:
	_tune((_idx + d + CHANNELS.size()) % CHANNELS.size(), false, true)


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
	_apply_vol()
	if _live_on():
		_live_show.call("set_muted", _muted)
	_refresh_pill()
	_refresh_remote()
	UITheme.play("pick")


func _set_vol(v: float) -> void:
	_vol = clampf(v, 0.0, 1.0)
	_muted = false
	_apply_vol()
	_refresh_pill()
	_refresh_remote()
	_pill_lbl.text = "VOL " + "|".repeat(int(round(_vol * 10.0))) + ".".repeat(10 - int(round(_vol * 10.0)))
	_pill.visible = true
	var t := _vol
	lv.get_tree().create_timer(1.4).timeout.connect(func():
		if is_instance_valid(_pill) and is_equal_approx(t, _vol):
			_refresh_pill())


func _apply_vol() -> void:
	_vp.volume_db = -60.0 if _muted or _vol <= 0.01 else linear_to_db(_vol / 0.8)


func _tune(new_idx: int, from_start: bool, snow_burst: bool, keep_speed := false) -> void:
	_idx = new_idx
	_live_t = 0.0
	var c: Dictionary = CHANNELS[_idx]
	var path: String = c["path"]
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
	if _knob_ch:
		_knob_ch.value = float(_idx) / maxf(1.0, CHANNELS.size() - 1.0)
	if LIVE_SHOWS.has(path):   # a LIVE show: mount it over the screen, restart it when it ends
		_vp.visible = false
		_live_show = _mount_live(path, int(c["ch"]))
		_screen.move_child(_live_show, _vp.get_index() + 1)
		_live_show.call("set_muted", _muted)
		var show_ref: Control = _live_show
		show_ref.connect("finished", func():
			if is_instance_valid(self) and _live_show == show_ref and not show_ref.call("user_exited") and not _closed:
				_tune(_idx, true, true)
		)
		show_ref.call("run_episode")
		_record_watched(_idx)
		_refresh_remote()
		_show_banner()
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
			_apply_vol()
			if not from_start:
				var slen := _dur()
				if slen > 4.0:   # live airing: every channel runs on the wall clock, so flipping back lands later on
					var offset: float = fmod(Time.get_unix_time_from_system() + float(_idx) * 37.0, slen - 2.0)
					_vp.stream_position = offset
			else:
				_record_watched(_idx)
	_refresh_remote()
	if not keep_speed:
		_show_banner()


func _mount_live(path: String, ch: int) -> Control:
	if path == "live:goblin_tank":
		return TvGoblinTank.mount(_screen, lv, ch)
	return TvChipotle.mount(_screen, lv, ch)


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


# ---- the scrub bar (the cabinet's bottom rail) ------------------------------------------------------------------

func _build_timeline() -> void:
	_timeline = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.04, 0.035, 0.82)
	s.border_color = Color(0.79, 0.66, 0.38, 0.35)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.content_margin_left = 16; s.content_margin_right = 14; s.content_margin_top = 4; s.content_margin_bottom = 4
	_timeline.add_theme_stylebox_override("panel", s)
	_set.add_child(_timeline)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	_timeline.add_child(row)
	_scrub = HSlider.new()
	_scrub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scrub.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_scrub.min_value = 0.0
	_scrub.max_value = 100.0
	_scrub.step = 0.1
	_scrub.custom_minimum_size = Vector2(0, 22)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.75)
	track.border_color = Color(0.79, 0.66, 0.38, 0.45)
	track.border_width_bottom = 1
	track.set_corner_radius_all(4)
	track.content_margin_top = 4; track.content_margin_bottom = 4
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("#ffd23f")
	fill.set_corner_radius_all(4)
	fill.content_margin_top = 4; fill.content_margin_bottom = 4
	_scrub.add_theme_stylebox_override("slider", track)
	_scrub.add_theme_stylebox_override("grabber_area", fill)
	_scrub.add_theme_stylebox_override("grabber_area_highlight", fill)
	var knob := GradientTexture2D.new()   # a round brass grabber
	knob.width = 18; knob.height = 18
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.4, 0.35); knob.fill_to = Vector2(0.95, 0.5)
	var kg := Gradient.new()
	kg.offsets = PackedFloat32Array([0.0, 0.62, 0.66, 1.0])
	kg.colors = PackedColorArray([Color("#fff2c2"), Color("#c9a961"), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.0)])
	knob.gradient = kg
	_scrub.add_theme_icon_override("grabber", knob)
	_scrub.add_theme_icon_override("grabber_highlight", knob)
	_scrub.drag_started.connect(func(): _scrubbing = true)
	_scrub.drag_ended.connect(func(_changed: bool):
		_scrubbing = false
		_seek(_scrub.value))
	_scrub.value_changed.connect(func(v: float):   # click on the track (no drag) seeks straight away
		if not _scrubbing:
			_seek(v))
	row.add_child(_scrub)
	_t_seg = TvWidgets.SevenSeg.new()
	_t_seg.digit_w = 11.0
	_t_seg.thick = 2.4
	_t_seg.gap = 3.0
	_t_seg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_t_seg)
	_t_total = UITheme.lbl("/ 0:00", 15, Color(0.49, 1.0, 0.6, 0.6), TvWidgets.mono_font())
	_t_total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_t_total)


# ---- the remote ----------------------------------------------------------------------------------------------------

## A rubber remote button. shape: "pill" (default), "round", "rocker_top", "rocker_bottom".
func _remote_btn(text: String, cb: Callable, tint := Color("#2a2a30"), fsize := 13.0, shape := "pill") -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 34)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_override("font", UITheme.head_font())
	b.add_theme_font_size_override("font_size", int(fsize))
	b.add_theme_color_override("font_color", C_INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(0.8, 0.8, 0.8))
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = tint.lightened(0.12) if st == "hover" else (tint.darkened(0.25) if st == "pressed" else tint)
		var r := 999 if shape == "round" else 12
		sb.set_corner_radius_all(r)
		if shape == "rocker_top":
			sb.corner_radius_bottom_left = 3; sb.corner_radius_bottom_right = 3
		elif shape == "rocker_bottom":
			sb.corner_radius_top_left = 3; sb.corner_radius_top_right = 3
		sb.border_color = tint.lightened(0.3) if st != "pressed" else tint.darkened(0.4)
		sb.border_width_top = 1   # light catching the top edge of the rubber
		sb.shadow_color = Color(0, 0, 0, 0.7)
		sb.shadow_size = 0 if st == "pressed" else 3
		sb.shadow_offset = Vector2(0, 0 if st == "pressed" else 3)
		sb.content_margin_left = 4; sb.content_margin_right = 4
		sb.content_margin_top = 4 if st == "pressed" else 1   # pressed: the label drops a pixel or two
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(func():
		UITheme.play("pick")
		cb.call())
	return b


func _remote_label(t: String) -> Label:
	var l := UITheme.lbl(t, 9, Color("#77706a"), UITheme.head_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _build_remote() -> void:
	var holder := Control.new()   # tilted a few degrees, like it's lying on the arm of the couch
	holder.anchor_left = 0.775; holder.anchor_right = 0.975; holder.anchor_top = 0.035; holder.anchor_bottom = 0.975
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_controls_bar.add_child(holder)
	_remote = PanelContainer.new()
	var body := StyleBoxFlat.new()
	body.bg_color = Color("#16161b")
	body.border_color = Color("#34343e")
	body.set_border_width_all(2)
	body.border_width_top = 3
	body.set_corner_radius_all(44)
	body.corner_radius_bottom_left = 60; body.corner_radius_bottom_right = 60
	body.shadow_color = Color(0, 0, 0, 0.75)
	body.shadow_size = 18
	body.shadow_offset = Vector2(6, 10)
	body.content_margin_left = 18; body.content_margin_right = 18
	body.content_margin_top = 16; body.content_margin_bottom = 20
	_remote.add_theme_stylebox_override("panel", body)
	_remote.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(_remote)
	holder.resized.connect(func():
		_remote.pivot_offset = holder.size * 0.5
		_remote.rotation = deg_to_rad(2.5))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	_remote.add_child(col)

	# IR window + power
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	col.add_child(top)
	var ir := Panel.new()
	ir.custom_minimum_size = Vector2(44, 12)
	ir.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var irs := StyleBoxFlat.new()
	irs.bg_color = Color("#3a0d10")
	irs.set_corner_radius_all(6)
	irs.border_color = Color("#5a1a1e")
	irs.border_width_top = 1
	ir.add_theme_stylebox_override("panel", irs)
	top.add_child(ir)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	var power := _remote_btn("⏻", func(): _closed = true, Color("#b3231e"), 16.0, "round")
	power.size_flags_horizontal = Control.SIZE_SHRINK_END
	power.custom_minimum_size = Vector2(40, 40)
	power.tooltip_text = "Turn it off [Esc]"
	top.add_child(power)

	# the LCD
	var lcd := PanelContainer.new()
	var lcs := StyleBoxFlat.new()
	lcs.bg_color = Color("#0b1a10")
	lcs.border_color = Color("#050806")
	lcs.set_border_width_all(3)
	lcs.set_corner_radius_all(6)
	lcs.content_margin_left = 10; lcs.content_margin_right = 10; lcs.content_margin_top = 6; lcs.content_margin_bottom = 6
	lcd.add_theme_stylebox_override("panel", lcs)
	col.add_child(lcd)
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 8)
	lcd.add_child(lrow)
	var lch := UITheme.lbl("CH", 11, Color(0.49, 1.0, 0.6, 0.65), TvWidgets.mono_font())
	lch.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lrow.add_child(lch)
	_lcd = TvWidgets.SevenSeg.new()
	_lcd.digit_w = 17.0
	_lcd.thick = 3.2
	lrow.add_child(_lcd)
	_lcd_state = UITheme.lbl("PLAY", 11, C_LCD, TvWidgets.mono_font())
	_lcd_state.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lcd_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lcd_state.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_lcd_state.size_flags_vertical = Control.SIZE_FILL
	lrow.add_child(_lcd_state)

	# number keys: type a channel (two digits, like 5 1 → Ch 51)
	var pad_grid := GridContainer.new()
	pad_grid.columns = 3
	pad_grid.add_theme_constant_override("h_separation", 8)
	pad_grid.add_theme_constant_override("v_separation", 6)
	col.add_child(pad_grid)
	for d in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", ""]:
		if d == "":
			pad_grid.add_child(Control.new())
			continue
		var dk: String = d
		var nb := _remote_btn(dk, func(): _digit(int(dk)), Color("#2b2b33"), 15.0)
		nb.custom_minimum_size = Vector2(0, 28)
		pad_grid.add_child(nb)

	# CH and VOL rockers
	var rockers := HBoxContainer.new()
	rockers.add_theme_constant_override("separation", 14)
	col.add_child(rockers)
	for spec in [["CH", func(): _ch_step(1), func(): _ch_step(-1)], ["VOL", func(): _set_vol(_vol + 0.1), func(): _set_vol(_vol - 0.1)]]:
		var rc := VBoxContainer.new()
		rc.add_theme_constant_override("separation", 2)
		rc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rockers.add_child(rc)
		var up := _remote_btn("▲", spec[1], Color("#2b2b33"), 14.0, "rocker_top")
		up.custom_minimum_size = Vector2(0, 30)
		rc.add_child(up)
		rc.add_child(_remote_label(spec[0]))
		var dn := _remote_btn("▼", spec[2], Color("#2b2b33"), 14.0, "rocker_bottom")
		dn.custom_minimum_size = Vector2(0, 30)
		rc.add_child(dn)

	# the D-pad: up FAST, down SLOW, left -10s, right +10s, middle play/pause
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 138)
	col.add_child(pad)
	var ring := Panel.new()
	var rs := StyleBoxFlat.new()
	rs.bg_color = Color("#22222a")
	rs.border_color = Color("#3c3c46")
	rs.border_width_top = 2
	rs.set_corner_radius_all(999)
	rs.shadow_color = Color(0, 0, 0, 0.6)
	rs.shadow_size = 4
	rs.shadow_offset = Vector2(0, 3)
	ring.add_theme_stylebox_override("panel", rs)
	pad.add_child(ring)
	_fast_btn = _remote_btn("▲▲", func(): _set_speed(1.0 if _speed == 2.0 else 2.0), Color("#22222a"), 11.0, "round")
	_slow_btn = _remote_btn("▼", func(): _set_speed(1.0 if _speed == 0.5 else 0.5), Color("#22222a"), 11.0, "round")
	var back := _remote_btn("◀◀", func(): _skip(-10.0), Color("#22222a"), 11.0, "round")
	var fwd := _remote_btn("▶▶", func(): _skip(10.0), Color("#22222a"), 11.0, "round")
	_play_btn = _remote_btn("II", func(): _toggle_pause(), Color("#2f6a3a"), 18.0, "round")
	_fast_btn.tooltip_text = "Fast (2x) [X]"
	_slow_btn.tooltip_text = "Slow (0.5x) [Z]"
	back.tooltip_text = "Back 10 s [ [ ]"
	fwd.tooltip_text = "Forward 10 s [ ] ]"
	_play_btn.tooltip_text = "Play / pause [Space]"
	for b in [_fast_btn, _slow_btn, back, fwd, _play_btn]:
		b.size_flags_horizontal = Control.SIZE_FILL
		pad.add_child(b)
	pad.resized.connect(func():
		var d := minf(pad.size.x, pad.size.y)
		var c := pad.size * 0.5
		ring.position = c - Vector2(d, d) * 0.5
		ring.size = Vector2(d, d)
		var bs := d * 0.27
		for pair in [[_fast_btn, Vector2(0, -1)], [_slow_btn, Vector2(0, 1)], [back, Vector2(-1, 0)], [fwd, Vector2(1, 0)]]:
			var b: Button = pair[0]
			b.custom_minimum_size = Vector2(bs, bs)
			b.size = Vector2(bs, bs)
			b.position = c + pair[1] * d * 0.33 - Vector2(bs, bs) * 0.5
		var ps := d * 0.36
		_play_btn.custom_minimum_size = Vector2(ps, ps)
		_play_btn.size = Vector2(ps, ps)
		_play_btn.position = c - Vector2(ps, ps) * 0.5)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	row.add_child(_remote_btn("↺ START", func(): _tune(_idx, true, false), Color("#2b2b33"), 11.0))
	_mute_btn = _remote_btn("MUTE", func(): _toggle_mute(), Color("#2b2b33"), 11.0)
	row.add_child(_mute_btn)
	row.add_child(_remote_btn("INFO", func(): _show_banner(), Color("#2b2b33"), 11.0))

	# the colour keys, like a real cable remote
	var keys := HBoxContainer.new()
	keys.add_theme_constant_override("separation", 7)
	col.add_child(keys)
	var labels := HBoxContainer.new()
	labels.add_theme_constant_override("separation", 7)
	col.add_child(labels)
	for spec in [["GUIDE", Color("#c9302c"), func(): _show_guide(not _guide_on)], ["CRT", Color("#2f9e44"), func(): _toggle_crt()],
			["FULL", Color("#e0b000"), func(): _toggle_fullscreen()], ["SAVE", Color("#2a6fdb"), func(): _save_episode()]]:
		var k := _remote_btn("", spec[2], spec[1], 10.0)
		k.custom_minimum_size = Vector2(0, 16)
		k.tooltip_text = {"GUIDE": "Channel guide [G]", "CRT": "CRT lines on/off [C]", "FULL": "Full screen [F]", "SAVE": "Save this episode to your PC (.mp4)"}[spec[0]]
		keys.add_child(k)
		var l := _remote_label(spec[0])
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		labels.add_child(l)
	_dl_lbl = UITheme.lbl("", 10, Color("#bfb7a6"))
	_dl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_dl_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var brand := UITheme.lbl("CHUDVISION", 15, Color("#4a4a55"), UITheme.head_font())
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(brand)
	var hint := UITheme.lbl("A/D ch · 0-9 type a channel · ↑↓ vol · Space · Z/X · [ ] · G guide · I info · H hide · Esc off", 9, Color("#6a655d"))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)
var _mute_btn: Button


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
	_t_seg.text = _clock(shown)
	_t_total.text = "/ " + _clock(_dur())
	_update_banner_time()


func _clock(t: float) -> String:
	var s := int(maxf(t, 0.0))
	return "%d:%02d" % [s / 60, s % 60]


func _refresh_remote() -> void:
	if _play_btn == null:
		return
	_play_btn.text = "▶" if _vp.paused else "II"
	_slow_btn.modulate = Color(1.5, 1.3, 0.6) if _speed == 0.5 else Color.WHITE
	_fast_btn.modulate = Color(1.5, 1.3, 0.6) if _speed == 2.0 else Color.WHITE
	if _mute_btn:
		_mute_btn.modulate = Color(1.5, 1.3, 0.6) if _muted else Color.WHITE
	_lcd.text = "%03d" % int(CHANNELS[_idx]["ch"])
	_lcd_state.text = "PAUSE" if _vp.paused else ("SLOW" if _speed == 0.5 else ("FAST" if _speed == 2.0 else "PLAY"))
	if _knob_vol:
		_knob_vol.value = 0.0 if _muted else _vol
	_refresh_pill()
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
