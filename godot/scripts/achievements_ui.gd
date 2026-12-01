# AchievementsUI (Ebain 11/29; two-page layout 12/01 like the Bestiary): filter tabs (All / Unlocked / Locked) and the
# overall progress bar on top, the list on the left (trophy, name, progress), the picked one on the right (big trophy,
# status, description, live count/all progress). Hidden ones stay ??? at the bottom until unlocked.
# W/S or ↑/↓ pick · A/D or ←/→ switch filter · mouse hover/click · Esc back.
class_name AchievementsUI
extends Control

signal closed

const W := 1040.0
const H := 640.0
const GREEN := Color("#7dff9a")

var _filter := "all"
var _rows_data: Array = []     # [{ a, have, secret }]
var _rows: Array = []          # row PanelContainers
var _list: VBoxContainer
var _scroll: ScrollContainer
var _page: VBoxContainer
var _tabs := {}
var _prog_lbl: Label
var _prog_fill: ColorRect
var _opened_at := 0
var sel := 0


static func open(parent: Node) -> AchievementsUI:
	var ui := AchievementsUI.new()
	parent.add_child(ui)
	ui._build()
	return ui


func _build() -> void:
	_opened_at = Engine.get_process_frames()
	MenuUI.stack.append(self)
	UITheme.play("open")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	UITheme.fade_in(dim)

	var frame := PanelContainer.new()
	frame.anchor_left = 0.5; frame.anchor_right = 0.5; frame.anchor_top = 0.5; frame.anchor_bottom = 0.5
	frame.offset_left = -W / 2.0; frame.offset_right = W / 2.0
	frame.offset_top = -H / 2.0; frame.offset_bottom = H / 2.0
	frame.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	add_child(frame)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	frame.add_child(vb)

	var title := UITheme.lbl("ACHIEVEMENTS", 30, "accent", UITheme.head_font())
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	# progress bar + filter tabs
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 10)
	vb.add_child(bar_row)
	var bar_bg := Panel.new()
	bar_bg.custom_minimum_size = Vector2(380, 26)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = UITheme.c("track")
	bsb.border_color = UITheme.c("edge2")
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(5)
	bar_bg.add_theme_stylebox_override("panel", bsb)
	bar_row.add_child(bar_bg)
	_prog_fill = ColorRect.new()
	_prog_fill.color = Color(UITheme.c("accent"), 0.85)
	_prog_fill.position = Vector2(2, 2)
	_prog_fill.size = Vector2(0, 22)
	bar_bg.add_child(_prog_fill)
	_prog_lbl = UITheme.lbl("", 15, "text", UITheme.row_font())
	_prog_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_prog_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prog_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bar_bg.add_child(_prog_lbl)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar_row.add_child(spacer)
	for tab_id in [["all", "All"], ["unlocked", "Unlocked"], ["locked", "Locked"]]:
		var tid: String = tab_id[0]
		var btn := UITheme.button(tab_id[1], 15.0)
		btn.custom_minimum_size.x = 104
		btn.pressed.connect(func(): _set_filter(tid))
		bar_row.add_child(btn)
		_tabs[tid] = btn

	# the two pages
	var h := HBoxContainer.new()
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	h.add_theme_constant_override("separation", 18)
	vb.add_child(h)
	_scroll = ScrollContainer.new()
	_scroll.custom_minimum_size.x = 400
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 2)
	_scroll.add_child(_list)
	var spine := ColorRect.new()
	spine.color = Color(UITheme.c("edge2"), 0.6)
	spine.custom_minimum_size.x = 2
	h.add_child(spine)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.custom_minimum_size.x = 520
	_page.add_theme_constant_override("separation", 10)
	h.add_child(_page)

	var hint := UITheme.lbl("W/S or ↑/↓ choose  ·  A/D filter  ·  Esc back", 13, "faint")
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hint)

	_set_filter("all", false)
	UITheme.pop_in(frame)


func _set_filter(f: String, sound := true) -> void:
	if sound and f != _filter:
		UITheme.play("page")
	_filter = f
	for k in _tabs:
		var on: bool = k == f
		var b: Button = _tabs[k]
		UITheme.style_button(b, 15.0)
		if on:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(UITheme.c("hi"), 0.42)
			sb.border_color = UITheme.c("accent")
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(4)
			sb.content_margin_left = 12; sb.content_margin_right = 12; sb.content_margin_top = 3; sb.content_margin_bottom = 3
			for st in ["normal", "hover", "pressed"]:
				b.add_theme_stylebox_override(st, sb)
			b.add_theme_color_override("font_color", UITheme.c("accent"))
	sel = 0
	_refresh()


func _refresh() -> void:
	var tot := Achievements.LIST.size()
	var got_n := Game.ach.count()
	var pct := roundi(100.0 * float(got_n) / maxf(1.0, float(tot)))
	_prog_lbl.text = "Unlocked %d / %d  (%d%%)" % [got_n, tot, pct]
	_prog_fill.size.x = 376.0 * (float(got_n) / maxf(1.0, float(tot)))

	for ch in _list.get_children():
		ch.queue_free()
	_rows = []
	_rows_data = []
	for a in Achievements.LIST:
		var have: bool = Game.ach.got.has(a["id"])
		if _filter == "unlocked" and not have:
			continue
		if _filter == "locked" and have:
			continue
		var secret: bool = a.get("hidden", false) and not have
		_rows_data.append({ "a": a, "have": have, "secret": secret, "tier": 2 if secret else (0 if have else 1) })
	_rows_data.sort_custom(func(x, y): return int(x["tier"]) < int(y["tier"]))
	var last := -1
	for i in _rows_data.size():
		var r: Dictionary = _rows_data[i]
		if r["tier"] != last:   # little section headings
			last = r["tier"]
			var hd := UITheme.lbl(["UNLOCKED", "LOCKED", "HIDDEN"][last], 14, "accent", UITheme.head_font())
			hd.custom_minimum_size.y = 28
			hd.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			_list.add_child(hd)
		_list.add_child(_make_row(i, r))
	if _rows_data.is_empty():
		_list.add_child(UITheme.lbl("Nothing here yet.", 16, "dim"))
	_render()


func _make_row(i: int, r: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(hb)
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(24, 24)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.draw.connect(func(): _trophy(icon, Vector2(12, 12), 9.0, r["have"], r["secret"]))
	hb.add_child(icon)
	var a: Dictionary = r["a"]
	var nm := UITheme.lbl("? ? ?" if r["secret"] else String(a["name"]), 16, "text" if r["have"] else ("faint" if r["secret"] else "dim"), UITheme.row_font())
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nm.clip_text = true
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(nm)
	if not r["have"] and not r["secret"]:
		var tag := _progress_tag(a)
		if tag != "":
			var tl := UITheme.lbl(tag, 13, "dim", UITheme.row_font())
			tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(tl)
	row.gui_input.connect(func(ev):
		if UITheme.hover_moved(ev) and sel != i:
			sel = i
			UITheme.play("hover")
			_render()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and sel != i:
			sel = i
			UITheme.play("move")
			_render())
	_rows.append(row)
	return row


# A drawn trophy: gold when unlocked, an outline when locked, a "?" when hidden.
static func _trophy(c: CanvasItem, at: Vector2, s: float, have: bool, secret: bool) -> void:
	var gold := Color("#e8b923")
	var col: Color = gold if have else Color(UITheme.c("dim"), 0.55)
	var cup := PackedVector2Array([at + Vector2(-s, -s * 0.9), at + Vector2(s, -s * 0.9), at + Vector2(s * 0.7, s * 0.1), at + Vector2(s * 0.25, s * 0.35), at + Vector2(-s * 0.25, s * 0.35), at + Vector2(-s * 0.7, s * 0.1)])
	if have:
		c.draw_circle(at, s * 1.5, Color(gold, 0.16))
		c.draw_colored_polygon(cup, gold)
		c.draw_rect(Rect2(at + Vector2(-s * 0.12, s * 0.3), Vector2(s * 0.24, s * 0.45)), gold)
		c.draw_rect(Rect2(at + Vector2(-s * 0.55, s * 0.72), Vector2(s * 1.1, s * 0.22)), gold)
		c.draw_arc(at + Vector2(-s, -s * 0.45), s * 0.38, PI * 0.5, PI * 1.5, 10, gold, maxf(1.5, s * 0.14), true)
		c.draw_arc(at + Vector2(s, -s * 0.45), s * 0.38, -PI * 0.5, PI * 0.5, 10, gold, maxf(1.5, s * 0.14), true)
		c.draw_line(at + Vector2(-s * 0.45, -s * 0.6), at + Vector2(-s * 0.3, -s * 0.05), Color(1, 1, 1, 0.55), maxf(1.0, s * 0.12), true)
	elif secret:
		c.draw_arc(at, s * 1.05, 0, TAU, 24, col, maxf(1.2, s * 0.12), true)
		var f := UITheme.head_font()
		var fz := int(s * 1.5)
		c.draw_string(f, at + Vector2(-s, fz * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, s * 2.0, fz, col)
	else:
		var loop := cup.duplicate()
		loop.append(cup[0])
		c.draw_polyline(loop, col, maxf(1.2, s * 0.12), true)
		c.draw_line(at + Vector2(0, s * 0.35), at + Vector2(0, s * 0.75), col, maxf(1.2, s * 0.12))
		c.draw_line(at + Vector2(-s * 0.55, s * 0.82), at + Vector2(s * 0.55, s * 0.82), col, maxf(1.2, s * 0.12))


func _render() -> void:
	for i in _rows.size():
		_rows[i].add_theme_stylebox_override("panel", UITheme.row(i == sel))
	if sel < _rows.size():
		_scroll.ensure_control_visible.call_deferred(_rows[sel])
	for c in _page.get_children():
		c.queue_free()
	if _rows_data.is_empty():
		return
	var r: Dictionary = _rows_data[clampi(sel, 0, _rows_data.size() - 1)]
	var a: Dictionary = r["a"]
	var have: bool = r["have"]
	var secret: bool = r["secret"]
	var pad := Control.new()
	pad.custom_minimum_size.y = 8
	_page.add_child(pad)
	var big := Control.new()   # big trophy medallion
	big.custom_minimum_size = Vector2(0, 120)
	big.draw.connect(func():
		var mid := Vector2(big.size.x * 0.5, 60)
		big.draw_circle(mid, 54, Color(UITheme.c("bg2"), 0.8))
		big.draw_arc(mid, 54, 0, TAU, 64, UITheme.c("accent") if have else UITheme.c("edge2"), 3.0, true)
		big.draw_arc(mid, 48, 0, TAU, 64, Color(UITheme.c("edge2"), 0.6), 1.0, true)
		_trophy(big, mid + Vector2(0, -4), 30.0, have, secret))
	_page.add_child(big)
	var nm := UITheme.lbl("? ? ?" if secret else String(a["name"]), 26, "accent" if have else "text", UITheme.head_font())
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nm.custom_minimum_size.x = 500
	_page.add_child(nm)
	var st := UITheme.lbl("UNLOCKED" if have else ("HIDDEN ACHIEVEMENT" if secret else "LOCKED"), 15, GREEN if have else "dim", UITheme.row_font())
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_page.add_child(st)
	var dv := UITheme.Divider.new(460)
	dv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_page.add_child(dv)
	var desc := UITheme.lbl("Keep playing. This one shows itself when you've earned it." if secret else String(a["desc"]), 18, "note" if have else "text")
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size.x = 500
	_page.add_child(desc)
	if not have and not secret:
		var p := _progress(a)
		if p.y > 0:
			var bar := Control.new()
			bar.custom_minimum_size = Vector2(0, 30)
			bar.draw.connect(func():
				var w := 320.0
				var x0 := (bar.size.x - w) * 0.5
				bar.draw_rect(Rect2(x0, 8, w, 14), UITheme.c("track"))
				bar.draw_rect(Rect2(x0, 8, w * clampf(p.x / p.y, 0.0, 1.0), 14), Color(UITheme.c("accent"), 0.85))
				bar.draw_rect(Rect2(x0, 8, w, 14), UITheme.c("edge2"), false, 1.0))
			_page.add_child(bar)
			var pl := UITheme.lbl(_progress_tag(a), 15, "dim", UITheme.row_font())
			pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_page.add_child(pl)


# [current, goal] for achievements that count something; goal 0 = no bar.
func _progress(a: Dictionary) -> Vector2:
	var w: String = a.get("when", "")
	if w.begins_with("count:"):
		var parts := w.split(":")
		if parts.size() >= 3:
			return Vector2(mini(int(Game.ach.counts.get(parts[1], 0)), int(parts[2])), int(parts[2]))
	elif w.begins_with("all:"):
		var ids := w.substr(4).split(",")
		var have_n := 0
		for id in ids:
			if Game.progress.has(id):
				have_n += 1
		return Vector2(have_n, ids.size())
	elif w == "pct:100":
		var p_n: int = ProgressData.ITEMS.filter(func(it): return Game.progress.has(it[0])).size()
		return Vector2(p_n, ProgressData.ITEMS.size())
	return Vector2.ZERO


func _progress_tag(a: Dictionary) -> String:
	var p := _progress(a)
	if p.y <= 0:
		return ""
	if a.get("when", "") == "pct:100":
		return "%d%%" % roundi(100.0 * p.x / maxf(1.0, p.y))
	return "%d / %d" % [int(p.x), int(p.y)]


func _input(ev: InputEvent) -> void:
	if MenuUI.stack.is_empty() or MenuUI.stack.back() != self or Engine.get_process_frames() - _opened_at < 2:
		return
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
		get_viewport().set_input_as_handled()
		close()
		return
	if not (ev is InputEventKey or ev is InputEventJoypadButton or ev is InputEventJoypadMotion) or not ev.is_pressed() or ev.is_echo() and not (ev.is_action("ui_up") or ev.is_action("ui_down")):
		return
	var handled := true
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pause") or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B):
		close()
	elif ev.is_action_pressed("ui_up") or ev.is_action_pressed("move_forward"):
		if sel > 0:
			sel -= 1; UITheme.key_nav(); UITheme.play("move"); _render()
	elif ev.is_action_pressed("ui_down") or ev.is_action_pressed("move_back"):
		if sel < _rows_data.size() - 1:
			sel += 1; UITheme.key_nav(); UITheme.play("move"); _render()
	elif ev.is_action_pressed("ui_left") or ev.is_action_pressed("move_left") or ev.is_action_pressed("ui_right") or ev.is_action_pressed("move_right"):
		var order := ["all", "unlocked", "locked"]
		var right: bool = ev.is_action_pressed("ui_right") or ev.is_action_pressed("move_right")
		_set_filter(order[posmod(order.find(_filter) + (1 if right else -1), 3)])
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()


func close() -> void:
	if has_meta("fading"):
		return
	UITheme.play("back")
	MenuUI.stack.erase(self)
	closed.emit()
	UITheme.fade_free(self)
