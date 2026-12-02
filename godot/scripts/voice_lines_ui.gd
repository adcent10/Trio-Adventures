# VoiceLinesUI: Library → Voice Lines (Ebain 11/24; two-page layout 12/01). Every recorded line in the game, a tab per
# character and a search box on top; the lines on the left page, the picked one on the right (the speaker's portrait,
# the whole line, a play button and a progress bar). Lines come from ScriptScan.voice_lines().
#   Type to search · ↑/↓ choose · Enter or click play/stop · Tab / Shift+Tab (or LB/RB) switch character · Esc back
#   VoiceLinesUI.open(ui_canvas_layer)  →  await page.closed
class_name VoiceLinesUI
extends Control

signal closed

var lines: Array = []        # all
var shown: Array = []        # after tab + search
var tab := 0                 # 0 = All, then ScriptScan.CATS
var sel := 0
var playing := -1            # index into shown
var tabs: Array = []         # [label, count]
var tab_btns: Array = []
var search: LineEdit
var list: VBoxContainer
var scroll: ScrollContainer
var page: VBoxContainer
var count_lbl: Label
var player: AudioStreamPlayer
var _rows: Array = []
var _at := 0
var _bar: Control
var _play_btn: Button

static func open(parent: Node) -> VoiceLinesUI:
	var v := VoiceLinesUI.new()
	parent.add_child(v)
	v._build()
	return v

func _build() -> void:
	lines = ScriptScan.voice_lines()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	UITheme.fade_in(dim)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.offset_left = -520; p.offset_right = 520; p.offset_top = -320; p.offset_bottom = 320
	add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	var t := UITheme.lbl("LIBRARY  ·  VOICE LINES", 28, "accent", UITheme.head_font())
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	# character tabs
	tabs = [["All", lines.size()]]
	for c in ScriptScan.CATS + [["Others", []]]:
		var n := lines.filter(func(l): return l["cat"] == c[0]).size()
		if n > 0:
			tabs.append([c[0], n])
	var tb := HFlowContainer.new()
	tb.add_theme_constant_override("h_separation", 6)
	tb.add_theme_constant_override("v_separation", 6)
	tb.alignment = FlowContainer.ALIGNMENT_CENTER
	v.add_child(tb)
	for i in tabs.size():
		var b := UITheme.button("%s  %d" % tabs[i], 14)
		var idx := i
		b.pressed.connect(func(): _set_tab(idx))
		tb.add_child(b)
		tab_btns.append(b)
	# the two pages
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 18)
	v.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 440
	left.add_theme_constant_override("separation", 6)
	h.add_child(left)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 8)
	left.add_child(sh)
	search = LineEdit.new()
	search.placeholder_text = "Search any words from a line…"
	search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search.clear_button_enabled = true
	search.add_theme_font_size_override("font_size", UITheme.fs(16))
	var se := StyleBoxFlat.new()
	se.bg_color = Color(UITheme.c("bg2"), 0.9)
	se.border_color = UITheme.c("edge2")
	se.set_border_width_all(1)
	se.set_corner_radius_all(4)
	se.content_margin_left = 10; se.content_margin_right = 10; se.content_margin_top = 4; se.content_margin_bottom = 4
	search.add_theme_stylebox_override("normal", se)
	var sf: StyleBoxFlat = se.duplicate()
	sf.border_color = UITheme.c("accent")
	search.add_theme_stylebox_override("focus", sf)
	search.add_theme_color_override("font_color", UITheme.c("text"))
	search.add_theme_color_override("font_placeholder_color", UITheme.c("faint"))
	search.add_theme_color_override("caret_color", UITheme.c("accent"))
	search.text_changed.connect(func(_t): _filter())
	sh.add_child(search)
	count_lbl = UITheme.lbl("", 14, "dim")
	sh.add_child(count_lbl)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 1)
	scroll.add_child(list)
	var spine := ColorRect.new()
	spine.color = Color(UITheme.c("edge2"), 0.6)
	spine.custom_minimum_size.x = 2
	h.add_child(spine)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.custom_minimum_size.x = 500
	page.add_theme_constant_override("separation", 10)
	page.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(page)
	var hint := UITheme.lbl("Type to search  ·  ↑/↓ choose  ·  Enter or click: play / stop  ·  Tab: next character  ·  Esc back", 13, "faint")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(hint)
	player = AudioStreamPlayer.new()   # Master bus, like dialogue voice lines: Voice volume applies
	player.volume_db = linear_to_db(maxf(Game.voice_vol, 0.01))
	player.finished.connect(func(): playing = -1; _render())
	add_child(player)
	MenuUI.stack.append(self)
	_at = Engine.get_process_frames()
	UITheme.play("page")
	_filter()
	search.grab_focus.call_deferred()
	p.size = Vector2(1040, 640)
	UITheme.pop_in(p)

func _process(_d: float) -> void:
	if is_instance_valid(_bar) and playing >= 0:
		_bar.queue_redraw()

func _set_tab(i: int) -> void:
	tab = (i + tabs.size()) % tabs.size()
	UITheme.play("page")
	_filter()

func _color_of(l: Dictionary) -> Color:
	var c: Dictionary = Dialogue.CHARS.get(l.get("who", ""), {})
	return c.get("color", UITheme.c("accent")) if UITheme.c("outline").a > 0.05 else UITheme.c("accent")

func _filter() -> void:
	var q := search.text.strip_edges().to_lower()
	var words := q.split(" ", false)
	shown = lines.filter(func(l):
		if tab > 0 and l["cat"] != tabs[tab][0]:
			return false
		var hay: String = (l["text"] + " " + l["name"]).to_lower()
		for w in words:
			if not w in hay:
				return false
		return true)
	_stop()
	for c in list.get_children():
		c.queue_free()
	_rows = []
	for i in shown.size():
		var l: Dictionary = shown[i]
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_STOP
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hb)
		var ic := UITheme.Icon.new("play", 14)
		hb.add_child(ic)
		var nm := UITheme.lbl(l["name"], 14, _color_of(l), UITheme.row_font())
		nm.custom_minimum_size.x = 104
		nm.clip_text = true
		nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(nm)
		var tx := UITheme.lbl(l["text"], 15, "text")
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.clip_text = true
		tx.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tx)
		var idx := i
		row.gui_input.connect(func(ev):
			if UITheme.hover_moved(ev) and sel != idx:
				sel = idx
				UITheme.play("hover")
				_render()
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
				sel = idx
				_toggle())
		list.add_child(row)
		_rows.append({ "row": row, "icon": ic })
	sel = clampi(sel, 0, maxi(shown.size() - 1, 0))
	count_lbl.text = "%d line%s" % [shown.size(), "" if shown.size() == 1 else "s"]
	if shown.is_empty():
		var none := UITheme.lbl("No lines match. Try fewer words.", 16, "dim")
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		list.add_child(none)
	_render()

func _render() -> void:
	for i in tab_btns.size():
		var on := i == tab
		UITheme.style_button(tab_btns[i], 14)
		if on:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(UITheme.c("hi"), 0.45)
			sb.border_color = UITheme.c("accent")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 3; sb.content_margin_bottom = 3
			for st in ["normal", "hover", "pressed"]:
				tab_btns[i].add_theme_stylebox_override(st, sb)
			tab_btns[i].add_theme_color_override("font_color", UITheme.c("accent"))
	for i in _rows.size():
		_rows[i]["row"].add_theme_stylebox_override("panel", UITheme.row(i == sel))
		_rows[i]["icon"].set_kind("pause" if i == playing else "play", UITheme.c("accent") if i == sel or i == playing else UITheme.c("dim"))
	if sel < _rows.size():
		scroll.ensure_control_visible.call_deferred(_rows[sel]["row"])
	_render_page()

# The right page: who says it, the whole line, play/stop.
func _render_page() -> void:
	for c in page.get_children():
		c.queue_free()
	_bar = null
	if shown.is_empty():
		return
	var l: Dictionary = shown[clampi(sel, 0, shown.size() - 1)]
	var who: String = l.get("who", "")
	var pc: Dictionary = Dialogue.CHARS.get(who, {})
	var pkey: String = pc.get("portrait", who)
	var pp := "res://assets/portraits/%s.png" % pkey
	var frame := PanelContainer.new()
	frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(UITheme.c("bg2"), 0.9)
	fsb.border_color = _color_of(l)
	fsb.set_border_width_all(2)
	fsb.set_corner_radius_all(6)
	fsb.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", fsb)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(150, 150)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if pkey != "" and ResourceLoader.exists(pp):
		pic.texture = load(pp)
		frame.add_child(pic)
		page.add_child(frame)
	var nm := UITheme.lbl(l["name"], 24, _color_of(l), UITheme.head_font())
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(nm)
	var dv := UITheme.Divider.new(420)
	dv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	page.add_child(dv)
	var tx := UITheme.lbl("“%s”" % l["text"], 20, "text")
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tx.custom_minimum_size.x = 480
	page.add_child(tx)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	page.add_child(row)
	_play_btn = UITheme.button("■  Stop" if playing == sel else "▶  Play", 17)
	_play_btn.custom_minimum_size = Vector2(140, 38)
	_play_btn.pressed.connect(_toggle)
	row.add_child(_play_btn)
	_bar = Control.new()
	_bar.custom_minimum_size = Vector2(260, 38)
	var me := sel
	_bar.draw.connect(func():
		var y := 19.0
		_bar.draw_rect(Rect2(0, y - 3, _bar.size.x, 6), UITheme.c("track"))
		var f := 0.0
		if playing == me and player.stream:
			f = clampf(player.get_playback_position() / maxf(player.stream.get_length(), 0.01), 0.0, 1.0)
		_bar.draw_rect(Rect2(0, y - 3, _bar.size.x * f, 6), UITheme.c("accent"))
		_bar.draw_circle(Vector2(_bar.size.x * f, y), 6.0 if playing == me else 4.0, UITheme.c("accent")))
	row.add_child(_bar)
	var n := UITheme.lbl("Line %d of %d" % [sel + 1, shown.size()], 13, "faint")
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(n)

func _toggle() -> void:
	if sel >= shown.size():
		return
	if playing == sel:
		_stop()
	else:
		player.stream = load(shown[sel]["path"])
		player.play()
		playing = sel
	_render()

func _stop() -> void:
	if player:
		player.stop()
	playing = -1

func _input(ev: InputEvent) -> void:
	if MenuUI.stack.is_empty() or MenuUI.stack.back() != self or Engine.get_process_frames() - _at < 2:
		return
	var key := ev as InputEventKey
	var handled := true
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		_close()
	elif key and key.pressed and key.keycode in [KEY_UP, KEY_DOWN]:
		var ns := clampi(sel + (1 if key.keycode == KEY_DOWN else -1), 0, maxi(shown.size() - 1, 0))
		if ns != sel:
			sel = ns
			UITheme.key_nav(); UITheme.play("move"); _render()
	elif key and key.pressed and not key.echo and key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_toggle()
	elif key and key.pressed and not key.echo and key.keycode == KEY_TAB:
		_set_tab(tab + (-1 if key.shift_pressed else 1))
	elif key and key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
		_close()
	elif ev is InputEventJoypadButton and ev.pressed:
		match ev.button_index:
			JOY_BUTTON_DPAD_UP: sel = maxi(sel - 1, 0); UITheme.key_nav(); _render()
			JOY_BUTTON_DPAD_DOWN: sel = mini(sel + 1, maxi(shown.size() - 1, 0)); UITheme.key_nav(); _render()
			JOY_BUTTON_A: _toggle()
			JOY_BUTTON_B: _close()
			JOY_BUTTON_LEFT_SHOULDER: _set_tab(tab - 1)
			JOY_BUTTON_RIGHT_SHOULDER: _set_tab(tab + 1)
			_: handled = false
	else:
		handled = false   # everything else (letters) goes to the search box
	if handled:
		get_viewport().set_input_as_handled()

func _close() -> void:
	if has_meta("fading"):
		return
	_stop()
	UITheme.play("back")
	MenuUI.stack.erase(self)
	closed.emit()
	UITheme.fade_free(self)

func _exit_tree() -> void:
	MenuUI.stack.erase(self)
