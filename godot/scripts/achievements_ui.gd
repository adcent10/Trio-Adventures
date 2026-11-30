# AchievementsUI: 2-column card grid with filter tabs (All / Unlocked / Locked), progress bar,
# live count/all progress, and hidden ??? cards sorted to the bottom (Ebain 11/29).
class_name AchievementsUI
extends Control

signal closed

const W := 920.0
const H := 610.0

var _filter := "all"
var _cards_grid: GridContainer
var _scroll: ScrollContainer
var _tabs := {}
var _prog_lbl: Label
var _prog_fill: ColorRect
var _opened_at := 0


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

	var frame := PanelContainer.new()
	frame.anchor_left = 0.5; frame.anchor_right = 0.5; frame.anchor_top = 0.5; frame.anchor_bottom = 0.5
	frame.offset_left = -W / 2.0; frame.offset_right = W / 2.0
	frame.offset_top = -H / 2.0; frame.offset_bottom = H / 2.0
	frame.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	add_child(frame)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	frame.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	# Header
	var top := HBoxContainer.new()
	vb.add_child(top)
	var title := UITheme.lbl("ACHIEVEMENTS", 26, "accent", UITheme.head_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_btn := UITheme.button("Close [Esc]", 15.0)
	close_btn.pressed.connect(func(): close())
	top.add_child(close_btn)

	# Summary bar + filter tabs
	var bar_row := HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 14)
	vb.add_child(bar_row)

	var bar_bg := Panel.new()
	bar_bg.custom_minimum_size = Vector2(360, 26)
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = UITheme.c("track")
	bsb.border_color = UITheme.c("edge2")
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(5)
	bar_bg.add_theme_stylebox_override("panel", bsb)
	bar_row.add_child(bar_bg)

	_prog_fill = ColorRect.new()
	_prog_fill.color = UITheme.c("accent")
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
		btn.pressed.connect(func():
			UITheme.play("pick")
			_set_filter(tid))
		bar_row.add_child(btn)
		_tabs[tid] = btn

	# Card ScrollContainer (mouse_filter = PASS on cards so wheel scrolling works cleanly anywhere)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(_scroll)

	_cards_grid = GridContainer.new()
	_cards_grid.columns = 2
	_cards_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_grid.add_theme_constant_override("h_separation", 12)
	_cards_grid.add_theme_constant_override("v_separation", 10)
	_scroll.add_child(_cards_grid)

	_set_filter("all")


func _set_filter(f: String) -> void:
	_filter = f
	for k in _tabs:
		var on: bool = k == f
		var b: Button = _tabs[k]
		b.modulate = Color(1.15, 1.08, 0.9) if on else Color(0.72, 0.72, 0.76)
	_refresh()


func _refresh() -> void:
	var tot := Achievements.LIST.size()
	var got_n := Game.ach.count()
	var pct := roundi(100.0 * float(got_n) / maxf(1.0, float(tot)))
	_prog_lbl.text = "Unlocked %d / %d  (%d%%)" % [got_n, tot, pct]
	_prog_fill.size.x = 356.0 * (float(got_n) / maxf(1.0, float(tot)))

	for ch in _cards_grid.get_children():
		ch.queue_free()

	var rows := []
	for a in Achievements.LIST:
		var have: bool = Game.ach.got.has(a["id"])
		if _filter == "unlocked" and not have:
			continue
		if _filter == "locked" and have:
			continue
		var secret: bool = a.get("hidden", false) and not have
		var tier := 2 if secret else (0 if have else 1)
		rows.append({ "a": a, "have": have, "secret": secret, "tier": tier })

	rows.sort_custom(func(x, y): return int(x["tier"]) < int(y["tier"]))

	for r in rows:
		_cards_grid.add_child(_make_card(r["a"], r["have"], r["secret"]))


func _make_card(a: Dictionary, have: bool, secret: bool) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(400, 78)
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.c("hi"), 0.22) if have else Color(UITheme.c("bg2"), 0.85)
	sb.border_color = UITheme.c("accent") if have else UITheme.c("edge2")
	sb.set_border_width_all(2 if have else 1)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 14; sb.content_margin_right = 14
	sb.content_margin_top = 10; sb.content_margin_bottom = 10
	card.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 4)
	card.add_child(vb)

	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(top)
	var name_l := UITheme.lbl("???" if secret else String(a["name"]), 17, "accent" if have else "text", UITheme.row_font())
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(name_l)

	var badge_txt := "UNLOCKED" if have else _progress_tag(a, secret)
	var badge := UITheme.lbl(badge_txt, 13, Color("#7dff9a") if have else "dim", UITheme.row_font())
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(badge)

	var desc_l := UITheme.lbl("Hidden achievement." if secret else String(a["desc"]), 14, "note" if have else "dim")
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.custom_minimum_size.x = 370
	desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(desc_l)
	return card


func _progress_tag(a: Dictionary, secret: bool) -> String:
	if secret:
		return "HIDDEN"
	var w: String = a.get("when", "")
	if w.begins_with("count:"):
		var parts := w.split(":")
		if parts.size() >= 3:
			var cur: int = int(Game.ach.counts.get(parts[1], 0))
			return "%d / %s" % [mini(cur, int(parts[2])), parts[2]]
	elif w.begins_with("all:"):
		var ids := w.substr(4).split(",")
		var have_n := 0
		for id in ids:
			if Game.progress.has(id):
				have_n += 1
		return "%d / %d" % [have_n, ids.size()]
	elif w == "pct:100":
		var p_n: int = ProgressData.ITEMS.filter(func(it): return Game.progress.has(it[0])).size()
		return "%d%%" % roundi(100.0 * float(p_n) / maxf(1.0, float(ProgressData.ITEMS.size())))
	return "LOCKED"


func _input(ev: InputEvent) -> void:
	if Engine.get_process_frames() == _opened_at:
		return
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	UITheme.play("back")
	MenuUI.stack.erase(self)
	closed.emit()
	queue_free()
