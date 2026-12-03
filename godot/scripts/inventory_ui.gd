# Inventory window (Tab): a "Deloye Lore" parchment page in a smaller window, with the game still visible
# (blurred) around it. Ebain 11/28: the whole party on one page (each fighter's portrait, HP, stats and 7 gear
# slots side by side) over ONE shared bag (Game.bag()). Drag an item onto someone to equip/use it on them, drag
# gear between fighters, drag gear back into the bag to take it off. Quest page on J.
#
#   var inv := InventoryUI.open(level.hud, level)
#   await inv.closed
#
# Keys: WASD/arrows move · E/Enter/Space = pick who gets the item (or take gear off) · 1–4 = straight to that
# fighter · right-click = view / pick who · J = quests · Tab / Esc / B = close.
extends Control
class_name InventoryUI

const CombatD = preload("res://scripts/combat/combat_data.gd")

signal closed

const W := 1000.0
const H := 620.0
const BAG_COLS := 10
const BAG_ROWS := 3
const CELL := 50.0
const GAP := 2.0
const INK := Color("#2b1d10")
const INK_SOFT := Color("#5a4630")
const GOLD := Color("#e8b923")
const DARK := Color("#1d1814")

# where each gear slot sits on the page (top-left of a 78px slot; label goes under it)
const SLOT_POS := {
	"helmet": Vector2(278, 86), "armor": Vector2(278, 206),
	"shoes": Vector2(616, 86), "shield": Vector2(616, 206),
	"weapon": Vector2(66, 370),
	"trinket1": Vector2(826, 334), "trinket2": Vector2(826, 448),
}
const SLOT_SIZE := 78.0
const SLOT_SHORT := { "helmet": "HELM", "armor": "ARMOR", "shoes": "SHOES", "shield": "SHIELD", "weapon": "WEAPON", "trinket1": "TRINKET", "trinket2": "TRINKET" }

var lv: Node
var fighters: Array = []
var who := 0                    # index into fighters
var cells: Array = []           # [{ "kind": "slot"/"bag", "f"+"slot" / "i", "rect": Rect2, "node": Control }]
var zones: Array = []           # [{ "f", "node": Panel }]: each fighter's card, a drop target for "give/equip/use on them"
var sel := 0
var bag: Array = []             # [{ "id", "kind": "gear"/"use"/"key", "name", "desc", "count", "icon": Texture2D }]
var page := "gear"              # or "quests"
var note := ""                  # one-off message (e.g. "Equipped on Lykor")

var root: Control               # the window (parchment page lives inside)
var pagebox: Control            # everything that's redrawn
var info_lbl: Label             # description of what's selected (details card)
var info_name: Label
var info_hint: Label
var serif: SystemFont
var serif_bold: Font           # Cinzel (title + labels, like the mockup)
var script_font: Font          # Pinyon Script (the handwriting on the page + signature)
var coin_tex: Texture2D
var _opened_at := 0

static func open(parent: Node, level: Node) -> InventoryUI:
	var m := InventoryUI.new()
	m.lv = level
	parent.add_child(m)
	m._build()
	return m

func _build() -> void:
	_opened_at = Engine.get_process_frames()
	if lv and lv.has_method("play_sound"):
		lv.play_sound("ui_bag_open", -8.0)   # 11/27 sound batch 4: bag zip (was Ebain's sfx_cloth rummage, still used for taking gear off)
	MenuUI.stack.append(self)   # so no MenuUI underneath reacts to our keys
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	fighters = lv.party_ids_for_menu()
	if lv.leader and fighters.has(lv.leader.id):
		who = fighters.find(lv.leader.id)
	serif = SystemFont.new()
	serif.font_names = PackedStringArray(["Cinzel", "Trajan Pro", "Georgia", "Palatino Linotype", "Book Antiqua", "Times New Roman", "Liberation Serif", "DejaVu Serif", "serif"])
	var cz := FontVariation.new()
	cz.base_font = load("res://assets/fonts/Cinzel.ttf")
	cz.variation_opentype = { TextServerManager.get_primary_interface().name_to_tag("wght"): 700 }
	serif_bold = cz
	script_font = load("res://assets/fonts/PinyonScript-Regular.ttf")
	coin_tex = coin_texture()

	# the game behind us, blurred and dimmed (like Minecraft's inventory)
	var blur := ColorRect.new()
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = BLUR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blur.material = mat
	add_child(blur)
	UITheme.fade_in(blur)

	# iron frame
	root = Control.new()
	root.anchor_left = 0.5; root.anchor_right = 0.5; root.anchor_top = 0.5; root.anchor_bottom = 0.5
	root.offset_left = -W / 2; root.offset_right = W / 2; root.offset_top = -H / 2; root.offset_bottom = H / 2
	add_child(root)
	UITheme.pop_in(root)
	var frame := Panel.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("#2a2420"); fs.border_color = Color("#4d443b"); fs.set_border_width_all(4); fs.set_corner_radius_all(10)
	fs.shadow_color = Color(0, 0, 0, 0.6); fs.shadow_size = 24
	frame.add_theme_stylebox_override("panel", fs)
	root.add_child(frame)
	# parchment
	var parch := ColorRect.new()
	parch.position = Vector2(14, 14); parch.size = Vector2(W - 28, H - 28)
	parch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ps := Shader.new()
	ps.code = PARCHMENT_SHADER
	var pm := ShaderMaterial.new()
	pm.shader = ps
	parch.material = pm
	root.add_child(parch)
	var trim := Panel.new()   # thin gold line just inside the iron
	trim.position = Vector2(9, 9); trim.size = Vector2(W - 18, H - 18)
	trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ts := StyleBoxFlat.new()
	ts.draw_center = false; ts.border_color = Color(GOLD, 0.55); ts.set_border_width_all(2); ts.set_corner_radius_all(6)
	trim.add_theme_stylebox_override("panel", ts)
	root.add_child(trim)
	for c in [Vector2(2, 2), Vector2(W - 26, 2), Vector2(2, H - 26), Vector2(W - 26, H - 26)]:   # corner studs
		var stud := Panel.new()
		stud.position = c; stud.size = Vector2(24, 24)
		stud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ss := StyleBoxFlat.new()
		ss.bg_color = Color("#3b332c"); ss.border_color = GOLD; ss.set_border_width_all(2); ss.set_corner_radius_all(4)
		stud.add_theme_stylebox_override("panel", ss)
		stud.rotation = 0.0
		root.add_child(stud)

	pagebox = Control.new()
	pagebox.position = Vector2(14, 14); pagebox.size = Vector2(W - 28, H - 28)
	root.add_child(pagebox)
	_rebuild()

# ---------------------------------------------------------------- drawing

func _rebuild() -> void:
	for ch in pagebox.get_children():
		ch.queue_free()
	cells = []
	var pw: float = pagebox.size.x
	# old handwriting covering the page (Deloye Lore, in cursive) — behind everything else
	var hand := _txt(HANDWRITING + " " + HANDWRITING, Vector2(26, 64), 31, Color(0.22, 0.15, 0.08, 0.5 if page == "gear" else 0.22), script_font)
	hand.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hand.custom_minimum_size = Vector2(pw - 52, 0); hand.size = Vector2(pw - 52, pagebox.size.y - 70)
	hand.clip_text = true
	hand.add_theme_constant_override("line_spacing", -6)
	# title + flourish
	var title := _txt("DELOYE LORE", Vector2(0, 6), 46, INK, serif_bold)
	title.size = Vector2(pw, 56); title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_line(Vector2(pw / 2 - 170, 62), 340, Color(INK, 0.7))
	var dia := ColorRect.new(); dia.color = GOLD; dia.size = Vector2(9, 9); dia.position = Vector2(pw / 2 - 4.5, 58); dia.rotation_degrees = 45
	dia.pivot_offset = Vector2(4.5, 4.5); dia.mouse_filter = Control.MOUSE_FILTER_IGNORE; pagebox.add_child(dia)
	# page tabs (top left) and level (top right)
	_tab("GEAR", Vector2(22, 16), page == "gear", func(): _set_page("gear"))
	_tab("QUESTS  (J)", Vector2(92, 16), page == "quests", func(): _set_page("quests"))
	var lvl := _txt("Level %d   ·   XP %d%s" % [Game.level, Game.xp, ("   (%d to next)" % Game.xp_to_next()) if Game.xp_to_next() > 0 else ""], Vector2(pw - 330, 18), 15, INK_SOFT, serif)
	lvl.size = Vector2(310, 20); lvl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	# close button (top right of the window)
	var x := Button.new()
	x.text = "✕"; x.flat = false; x.focus_mode = Control.FOCUS_NONE
	x.position = Vector2(pw - 2, -26); x.size = Vector2(36, 32)
	x.add_theme_color_override("font_color", Color.WHITE)
	var xs := StyleBoxFlat.new(); xs.bg_color = Color("#8e1f17"); xs.border_color = GOLD; xs.set_border_width_all(2); xs.set_corner_radius_all(5)
	x.add_theme_stylebox_override("normal", xs); x.add_theme_stylebox_override("hover", xs); x.add_theme_stylebox_override("pressed", xs)
	x.pressed.connect(close)
	UITheme.hook_button(x, false)
	pagebox.add_child(x)
	# signature
	var sig := _txt("-signed xylo", Vector2(pw - 230, pagebox.size.y - 44), 34, INK, script_font)
	sig.size = Vector2(210, 40); sig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if page == "quests":
		_draw_quests()
	else:
		_draw_gear()
	sel = clampi(sel, 0, max(0, cells.size() - 1))
	_show_sel()

func _draw_gear() -> void:
	var pw: float = pagebox.size.x
	zones = []
	var n := fighters.size()
	var colw: float = (pw - 44.0 - (n - 1) * 14.0) / n
	var y0 := 76.0
	var colh := 262.0
	var ss: float = minf(56.0, floorf((colw - 24.0 - 3 * 6.0) / 4.0))   # gear slot size
	for fi in n:
		var fid: String = fighters[fi]
		var P: Dictionary = CombatD.PARTY[fid]
		var x := 22.0 + fi * (colw + 14.0)
		var card := _framed(Rect2(x, y0, colw, colh), Color(0.12, 0.10, 0.08, 0.92))
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var zi := zones.size()
		card.set_drag_forwarding(Callable(), func(_at, data): return _can_drop_zone(zi, data), func(_at, data): _drop_zone(zi, data))
		zones.append({ "f": fid, "node": card })
		var pf := Panel.new()   # portrait
		pf.position = Vector2(10, 10); pf.size = Vector2(84, 104)
		pf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pfs := StyleBoxFlat.new(); pfs.bg_color = Color(0.05, 0.04, 0.03, 0.95); pfs.border_color = Color("#6b5b45"); pfs.set_border_width_all(2); pfs.set_corner_radius_all(4)
		pf.add_theme_stylebox_override("panel", pfs)
		card.add_child(pf)
		var tex_path := "res://assets/characters/%s.png" % ("goblin_chief" if fid == "chief" else fid)
		if ResourceLoader.exists(tex_path):
			var t := TextureRect.new()
			t.texture = load(tex_path)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t.position = Vector2(4, 4); t.size = Vector2(76, 96)
			t.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pf.add_child(t)
		var S: Dictionary = Game.gear_stats(fid)
		var hp_now := Game.hp(fid)
		var hp_max := Game.max_hp(fid)
		var tw := colw - 112.0
		var nm := _txt(P["name"], Vector2(104, 8), 20, GOLD, serif_bold, card)
		nm.size = Vector2(tw, 26); nm.clip_text = true
		nm.add_theme_color_override("font_outline_color", Color.BLACK); nm.add_theme_constant_override("outline_size", 4)
		var low := hp_now <= hp_max * 0.3
		var hl := _txt("HP  %d / %d" % [hp_now, hp_max], Vector2(104, 38), 14, Color("#ff8a7a") if low else Color("#9fd0ff"), serif_bold, card)
		hl.size = Vector2(tw, 18)
		var bar := Panel.new()   # HP bar
		bar.position = Vector2(104, 58); bar.size = Vector2(tw, 8)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bs := StyleBoxFlat.new(); bs.bg_color = Color(1, 1, 1, 0.08); bs.set_corner_radius_all(4)
		bar.add_theme_stylebox_override("panel", bs)
		card.add_child(bar)
		var fill := Panel.new()
		fill.size = Vector2(maxf(4.0, tw * float(hp_now) / maxf(1.0, hp_max)), 8)
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fsb := StyleBoxFlat.new(); fsb.bg_color = Color("#ff6a5a") if low else Color("#5ab4ff"); fsb.set_corner_radius_all(4)
		fill.add_theme_stylebox_override("panel", fsb)
		bar.add_child(fill)
		var st := _txt("Armor %d   ·   Speed %d\nDamage +%d%%" % [S["armor"], P["spd"] + S["spd"], int(round(S["power"] * 100))], Vector2(104, 72), 13, Color("#eadbb8"), serif, card)
		st.size = Vector2(tw, 40); st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		# gear: 4 on top (helmet, armor, shoes, shield), weapon + 2 trinkets under
		var eq: Dictionary = Game.slots_of(fid)
		var row1 := ["helmet", "armor", "shoes", "shield"]
		var row2 := ["weapon", "trinket1", "trinket2"]
		var gy := y0 + 124.0
		for ri in 2:
			var row: Array = row1 if ri == 0 else row2
			var rw := row.size() * ss + (row.size() - 1) * 6.0
			var rx := x + (colw - rw) / 2.0
			for k in row.size():
				var sl: String = row[k]
				var r := Rect2(Vector2(rx + k * (ss + 6.0), gy + ri * (ss + 12.0)), Vector2(ss, ss))
				var box := _slot_box(r, eq.get(sl, ""), 0)
				if eq.get(sl, "") == "":
					var ph := _txt(SLOT_SHORT[sl], Vector2.ZERO, 10, Color(1, 1, 1, 0.3), serif_bold, box)
					ph.size = r.size; ph.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ph.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				cells.append({ "kind": "slot", "f": fid, "slot": sl, "rect": r, "node": box })
		var drop_hint := _txt("drop here to give / equip", Vector2(0, colh - 22), 11, Color(1, 1, 1, 0.0), serif, card)
		drop_hint.size = Vector2(colw, 16); drop_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zones[zi]["hint"] = drop_hint
	# the shared bag
	bag = _bag_items()
	var bw := BAG_COLS * CELL + (BAG_COLS - 1) * GAP
	var bx := 268.0
	var by := 392.0
	var banner := _framed(Rect2(bx + bw / 2 - 100, by - 34, 200, 26), Color("#2a2420"))
	var bt := _txt("SHARED BAG", Vector2(0, 2), 16, GOLD, serif_bold, banner)
	bt.size = Vector2(200, 22); bt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var well := Panel.new()   # dark tray behind the grid: dropping worn gear here takes it off
	well.position = Vector2(bx - 8, by - 8); well.size = Vector2(bw + 16, BAG_ROWS * CELL + (BAG_ROWS - 1) * GAP + 16)
	well.mouse_filter = Control.MOUSE_FILTER_STOP
	var wsb := StyleBoxFlat.new(); wsb.bg_color = Color(0.11, 0.09, 0.08, 0.92); wsb.border_color = Color("#4d443b"); wsb.set_border_width_all(3); wsb.set_corner_radius_all(6)
	well.add_theme_stylebox_override("panel", wsb)
	well.set_drag_forwarding(Callable(), func(_at, data): return _can_drop_bag(data), func(_at, data): _drop_bag(data))
	pagebox.add_child(well)
	bag_well = well
	for i in BAG_COLS * BAG_ROWS:
		var c := Vector2(bx + (i % BAG_COLS) * (CELL + GAP), by + (i / BAG_COLS) * (CELL + GAP))
		var r := Rect2(c, Vector2(CELL, CELL))
		var it: Dictionary = bag[i] if i < bag.size() else {}
		var box := _slot_box(r, "", 1, it)
		cells.append({ "kind": "bag", "i": i, "rect": r, "node": box })
	# right of the bag: gold, how full the bag is, how this works
	var rx2 := bx + bw + 22.0
	var coin := TextureRect.new()
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin.texture = coin_tex; coin.size = Vector2(26, 26); coin.position = Vector2(rx2, by - 2)
	pagebox.add_child(coin)
	var gl := _txt("%d Gold" % Game.gold, Vector2(rx2 + 32, by - 4), 20, GOLD, serif_bold)
	gl.size = Vector2(140, 28)
	gl.add_theme_color_override("font_outline_color", Color.BLACK); gl.add_theme_constant_override("outline_size", 4)
	var bc := _txt("Bag  %d / %d" % [bag.size(), BAG_COLS * BAG_ROWS], Vector2(rx2, by + 30), 15, INK_SOFT, serif)
	bc.size = Vector2(160, 20)
	var how := _txt("Drag an item onto someone to equip or use it. Drag gear back here to take it off. Keys 1–%d work too." % fighters.size(), Vector2(rx2, by + 56), 13, INK, serif)
	how.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	how.custom_minimum_size = Vector2(pw - rx2 - 16, 0); how.size = Vector2(pw - rx2 - 16, 90)
	# details card (left of the bag): what's selected + what E does
	var card2 := _framed(Rect2(22, by - 34, 228, 196), Color(0.16, 0.13, 0.1, 0.9))
	info_name = _txt("", Vector2(12, 8), 17, GOLD, serif_bold, card2)
	info_name.size = Vector2(204, 44); info_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_lbl = _txt("", Vector2(12, 52), 13, Color("#eadbb8"), serif, card2)
	info_lbl.size = Vector2(204, 92); info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; info_lbl.clip_text = true
	info_hint = _txt("", Vector2(12, 146), 13, Color("#ffd27a"), serif_bold, card2)
	info_hint.size = Vector2(204, 44); info_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

# Quests page (Batch 4, 11/30 overhaul): a scrolling list on the left (still going first, then done), the picked
# quest on a parchment card on the right. Up/Down or the mouse picks; rows pass the wheel to the scroll so it never jams.
var q_sel := 0
var _q_rows: Array = []      # PanelContainer per quest row
var _q_list: Array = []      # [{ title, note, state }] in row order
var _q_scroll: ScrollContainer
var _q_card: Control

func _quest_entries() -> Array:
	var act := []
	var done := []
	for q in Game.quests.values():
		(done if q["state"] == "done" else act).append(q)
	var pages := LostPages.quest_text()   # secret Deloye Lore library: only shows once you've found a page
	if pages != "":
		var lines := pages.strip_edges().split("\n")
		var note := ""
		for k in range(1, lines.size()):
			note += String(lines[k]).strip_edges() + "\n"
		act.append({ "title": String(lines[0]).strip_edges(), "note": note.strip_edges(), "state": "active" })
	return act + done

func _draw_quests() -> void:
	var pw: float = pagebox.size.x
	var ph: float = pagebox.size.y
	var P := UITheme.PARCHMENT
	_q_list = _quest_entries()
	_q_rows = []
	q_sel = clampi(q_sel, 0, maxi(0, _q_list.size() - 1))
	var n_act := _q_list.filter(func(q): return q["state"] != "done").size()
	var head := _txt("QUESTS", Vector2(0, 76), 26, INK, serif_bold)
	head.size = Vector2(pw, 32); head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _txt("%d on the list  ·  %d done" % [n_act, _q_list.size() - n_act], Vector2(0, 106), 14, INK_SOFT, serif)
	sub.size = Vector2(pw, 20); sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_lbl = null
	var back := _txt("Up/Down or the mouse picks  ·  J or GEAR goes back  ·  Tab closes", Vector2(40, ph - 34), 14, INK_SOFT, serif)
	back.size = Vector2(560, 24)
	if _q_list.is_empty():
		var none := _txt("No quests yet. Talk to people. Somebody always needs a spoon found.", Vector2(0, 250), 19, INK, serif)
		none.size = Vector2(pw, 30); none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		return
	# left: the list
	var lp := PanelContainer.new()
	lp.position = Vector2(52, 138); lp.size = Vector2(400, ph - 196)
	lp.add_theme_stylebox_override("panel", UITheme.panel(0.55, P))
	pagebox.add_child(lp)
	_q_scroll = ScrollContainer.new()
	_q_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_q_scroll.custom_minimum_size = lp.size - Vector2(28, 28)
	lp.add_child(_q_scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	_q_scroll.add_child(vb)
	var last_state := ""
	for i in _q_list.size():
		var q: Dictionary = _q_list[i]
		var st: String = "done" if q["state"] == "done" else "active"
		if st != last_state:
			last_state = st
			var gh := UITheme.lbl("ON THE LIST" if st == "active" else "DONE", 13, "accent", UITheme.head_font(), P)
			gh.mouse_filter = Control.MOUSE_FILTER_PASS
			vb.add_child(gh)
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS   # the wheel still scrolls the list
		row.custom_minimum_size = Vector2(0, 38)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(hb)
		var mark := UITheme.lbl("✓" if st == "done" else "•", 15, "dim" if st == "done" else "accent", null, P)
		mark.custom_minimum_size = Vector2(18, 0)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(mark)
		var tl := UITheme.lbl(String(q["title"]), 16, "dim" if st == "done" else "text", UITheme.row_font(), P)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(tl)
		var idx := i
		row.gui_input.connect(func(ev: InputEvent):
			if UITheme.hover_moved(ev) and q_sel != idx:
				q_sel = idx
				UITheme.play("move")
				_q_render(false)
			elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and q_sel != idx:
				q_sel = idx
				UITheme.play("pick")
				_q_render(false))
		vb.add_child(row)
		_q_rows.append(row)
	# right: the picked quest
	var cp := PanelContainer.new()
	cp.position = Vector2(476, 138); cp.size = Vector2(pw - 528, ph - 196)
	cp.add_theme_stylebox_override("panel", UITheme.panel(0.9, P))
	cp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagebox.add_child(cp)
	_q_card = VBoxContainer.new()
	_q_card.add_theme_constant_override("separation", 10)
	cp.add_child(_q_card)
	_q_render(true)
	_q_resettle([lp, cp], [lp.position, cp.position], [lp.size, cp.size])

# Containers grow to fit long text a frame later; put the two panels back where they belong so the list keeps
# scrolling instead of the panel stretching (like scrapbook_ui._resettle)
func _q_resettle(nodes: Array, pos: Array, sizes: Array) -> void:
	for k in 2:
		await get_tree().process_frame
	for i in nodes.size():
		var c: Control = nodes[i]
		if is_instance_valid(c):
			c.position = pos[i]
			c.size = sizes[i]

func _q_render(scroll_to: bool) -> void:
	var P := UITheme.PARCHMENT
	for i in _q_rows.size():
		(_q_rows[i] as Control).add_theme_stylebox_override("panel", UITheme.row(i == q_sel, P))
	if q_sel < _q_rows.size() and is_instance_valid(_q_scroll) and scroll_to:
		_q_follow.call_deferred()
	if not is_instance_valid(_q_card):
		return
	for c in _q_card.get_children():
		c.queue_free()
	if q_sel >= _q_list.size():
		return
	var q: Dictionary = _q_list[q_sel]
	var done: bool = q["state"] == "done"
	var t := UITheme.lbl(String(q["title"]), 22, "text", UITheme.head_font(), P)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_q_card.add_child(t)
	var chip := UITheme.lbl("COMPLETED" if done else "IN PROGRESS", 12, "dim" if done else "accent", UITheme.head_font(), P)
	_q_card.add_child(chip)
	var rule := ColorRect.new()
	rule.color = Color(UITheme.c("edge2", P), 0.7)
	rule.custom_minimum_size = Vector2(0, 2)
	_q_card.add_child(rule)
	var note: String = String(q.get("note", ""))
	if done:
		note = (note + "\n\n" if note != "" else "") + "Done and dusted. Xylo already wrote it down wrong in the lore."   # DRAFT
	var body := UITheme.lbl(note if note != "" else "No notes. Just vibes.", 17, "note", null, P)   # DRAFT
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(380, 0)
	_q_card.add_child(body)

func _q_follow() -> void:   # keep the picked row in view (by hand: ensure_control_visible missed it here)
	if not is_instance_valid(_q_scroll) or q_sel >= _q_rows.size():
		return
	var r: Control = _q_rows[q_sel]
	var top := r.position.y - 26.0   # room for a group header above it
	var bot := r.position.y + r.size.y + 6.0
	if top < _q_scroll.scroll_vertical:
		_q_scroll.scroll_vertical = int(maxf(0.0, top))
	elif bot > _q_scroll.scroll_vertical + _q_scroll.size.y:
		_q_scroll.scroll_vertical = int(bot - _q_scroll.size.y)

func _quest_move(d: int) -> void:
	if _q_list.is_empty():
		return
	var ns := clampi(q_sel + d, 0, _q_list.size() - 1)
	if ns != q_sel:
		q_sel = ns
		UITheme.key_nav()
		UITheme.play("move")
		_q_render(true)

# a gear slot or bag cell. style 0 = big gear slot, 1 = bag cell.
func _slot_box(r: Rect2, gear_id: String, style: int, item := {}) -> Panel:
	var box := Panel.new()
	box.position = r.position; box.size = r.size
	box.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#2b2621") if style == 0 else Color("#1c1815")
	sb.border_color = Color("#6b5b45") if style == 0 else Color("#3d352d")
	sb.set_border_width_all(3 if style == 0 else 2); sb.set_corner_radius_all(6 if style == 0 else 3)
	box.add_theme_stylebox_override("panel", sb)
	box.set_meta("sb", sb)
	pagebox.add_child(box)
	var id := gear_id if gear_id != "" else str(item.get("id", ""))
	var tex: Texture2D = lv.item_icon(id) if id != "" else null
	if tex:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var m := 7.0 if style == 0 else 4.0
		t.position = Vector2(m, m); t.size = r.size - Vector2(m, m) * 2
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(t)
	elif id != "":   # no picture yet: initials
		var nm: String = CombatD.GEAR.get(id, {}).get("name", item.get("name", id))
		var ini := ""
		for w in nm.split(" ", false):
			if ini.length() < 3 and w[0] == w[0].to_upper() and w[0] != "(":
				ini += w[0]
		var l := _txt(ini, Vector2.ZERO, 22 if style == 0 else 15, Color("#e8d9b5"), serif_bold, box)
		l.size = r.size; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if int(item.get("count", 0)) > 1:
		var cnt := Label.new()
		cnt.text = str(item["count"])
		cnt.add_theme_font_size_override("font_size", 13)
		cnt.add_theme_color_override("font_color", Color.WHITE)
		cnt.add_theme_color_override("font_outline_color", Color.BLACK); cnt.add_theme_constant_override("outline_size", 4)
		cnt.position = Vector2(r.size.x - 18, r.size.y - 19); cnt.size = Vector2(16, 16)
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cnt)
	var idx := cells.size()
	box.set_drag_forwarding(func(_at): return _drag_from(idx, box), func(_at, data): return _can_drop_cell(idx, data), func(_at, data): _drop_cell(idx, data))
	box.mouse_entered.connect(func(): sel = idx; _show_sel())
	box.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:   # select only: a press can be the start of a drag (the picker used to pop up here and eat the drop, Ebain 11/28)
			sel = idx
			_show_sel()
		elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_RIGHT:
			sel = idx
			_show_sel()
			_open_item_menu(idx, get_global_mouse_position()))
	return box

# everything in the shared bag, in a stable order
func _bag_items() -> Array:
	var out := []
	for k in ["beer", "bowl", "mouthwash", "bubble", "energy"]:
		if Game.count(k) > 0:
			out.append({ "id": k, "kind": "use", "name": CombatD.ITEMS[k]["name"], "desc": CombatD.ITEMS[k]["desc"], "count": Game.count(k) })
	for k in CombatD.BOOSTS:
		if Game.count(k) > 0:
			var B: Dictionary = CombatD.BOOSTS[k]
			out.append({ "id": k, "kind": "boost", "name": B["name"], "desc": B["desc"], "count": Game.count(k) })
	for g in Game.gear_in_bag():
		if CombatD.GEAR.has(g):
			var G: Dictionary = CombatD.GEAR[g]
			out.append({ "id": g, "kind": "gear", "name": G.get("name", g), "desc": G.get("desc", ""), "count": 1 })
	if Game.count("joint") > 0:   # fight-only (Battle: the whole party is Faded)
		out.append({ "id": "joint", "kind": "key", "name": CombatD.ITEMS["joint"]["name"], "desc": CombatD.ITEMS["joint"]["desc"], "count": Game.count("joint") })
	if Game.flag("hasMap"):
		out.append({ "id": "metocy_map", "kind": "key", "name": "Metocy Map (firestarter)", "desc": "The map to the metocy. Lykor packed it. Skorn has other plans for it.", "count": 1 })
	if Game.flag("hasMidtocy"):
		out.append({ "id": "midtocy", "kind": "key", "name": "Midtocy", "desc": "The fake metocy. Skorn swears it's fine. It is not fine.", "count": 1 })
	if Game.flag("luckySpoonFound") and Game.quest_state("lucky_spoon") == "active":
		out.append({ "id": "lucky_spoon", "kind": "key", "name": "Grubnik's Lucky Spoon", "desc": "Covered in patrol grease. Grubnik misses it.", "count": 1 })
	if Game.flag("vaultKey") and not Game.flag("vaultDone"):   # (Ebain 12/02) from the chest in the Hills
		out.append({ "id": "vault_key", "kind": "key", "name": "Royal Cheese Vault Key", "desc": "A big gold key shaped like a wedge of cheese. Opens the vault in Rat Hawk Casino.", "count": 1 }) # DRAFT (desc)
	for it in F80.bag_items():   # Charis's questline parts (Ebain 11/28)
		out.append({ "id": it["id"], "kind": "key", "name": it["name"], "desc": it["desc"], "count": 1 })
	return out

# ---------------------------------------------------------------- selection + actions

func _show_sel() -> void:
	for i in cells.size():
		var sb: StyleBoxFlat = cells[i]["node"].get_meta("sb")
		var on := i == sel
		var base := Color("#6b5b45") if cells[i]["kind"] == "slot" else Color("#3d352d")
		sb.border_color = GOLD if on else base
	if info_lbl == null or page != "gear":
		return
	var d := _describe(sel)
	info_name.text = d[0]; info_lbl.text = d[1]; info_hint.text = note if note != "" else d[2]

func _fname(fid: String) -> String:
	return CombatD.PARTY[fid]["name"]

func _keys_hint() -> String:   # "1 Skorn · 2 Lykor · 3 Xylo"
	var parts := []
	for i in fighters.size():
		parts.append("%d %s" % [i + 1, _fname(fighters[i])])
	return "  ·  ".join(parts)

func _describe(i: int) -> Array:   # [name, description, what E does]
	if i < 0 or i >= cells.size():
		return ["", "", ""]
	var c: Dictionary = cells[i]
	if c["kind"] == "slot":
		var sname: String = Game.SLOT_NAMES[c["slot"]]
		var g: String = Game.slots_of(c["f"]).get(c["slot"], "")
		if g == "":
			return ["%s's %s (empty)" % [_fname(c["f"]), sname], "Drag something from the bag that fits this slot onto it.", ""]
		var G: Dictionary = CombatD.GEAR.get(g, { "name": g, "desc": "" })
		return [G["name"], "%s · worn by %s\n%s\n%s" % [sname, _fname(c["f"]), G["desc"], ", ".join(gear_stat_lines(G))], "[E] Take off  ·  drag to someone else"]
	if c["i"] >= bag.size():
		return ["Empty", "An empty spot in the bag.", ""]
	var it: Dictionary = bag[c["i"]]
	var cnt := (" ×%d" % it["count"]) if int(it["count"]) > 1 else ""
	match it["kind"]:
		"gear":
			var G: Dictionary = CombatD.GEAR[it["id"]]
			return [it["name"], "%s\n%s\n%s" % [Game.gear_type(it["id"]).capitalize(), it["desc"], ", ".join(gear_stat_lines(G))], "Drag onto someone to equip  ·  " + _keys_hint()]
		"use":
			var heal_n := int(CombatD.ITEMS.get(it["id"], {}).get("heal", 0))
			if heal_n > 0:
				return [it["name"] + cnt, it["desc"] + "\nHeals %d outside fights too." % heal_n, "Drag onto someone to heal them  ·  " + _keys_hint()]
			return [it["name"] + cnt, it["desc"] + "\nUse it during fights (Items). Anyone can.", ""]
		"boost":
			return [it["name"] + cnt, it["desc"], "Drag onto someone to use it (permanent)  ·  " + _keys_hint()]
		_:
			return [it["name"] + cnt, it["desc"], ""]

# What happens if the item in cell `from` goes to fighter `to` (into `slot`, or "" = wherever it fits).
# Returns "" if it can't (with nothing changed when dry), else the note to show.
func _apply(from: int, to: String, slot := "", dry := false) -> String:
	var it := _item_at(from)
	if it.is_empty():
		return ""
	var c: Dictionary = cells[from]
	match it["kind"]:
		"gear":
			if slot != "" and Game.slot_type(slot) != Game.gear_type(it["id"]):
				return ""
			if c["kind"] == "slot" and c["f"] == to and (slot == "" or slot == c["slot"]):
				return ""   # already there
			if dry:
				return "ok"
			var was: String = c["f"] if c["kind"] == "slot" else ""
			var used := Game.equip(to, it["id"], slot)
			if used == "":
				return ""
			if Game.slots_of(to).size() >= Game.GEAR_SLOTS.size():
				Game.achieve("overdressed")
			if lv and lv.has_method("play_sound"): lv.play_sound("ui_equip_metal" if _metal(it["id"]) else "ui_equip_cloth", -6.0)   # 11/27: clink vs cloth
			if was != "" and was != to:
				return "%s handed %s to %s." % [_fname(was), it["name"], _fname(to)]
			return "%s equipped %s (%s)." % [_fname(to), it["name"], Game.SLOT_NAMES[used]]
		"use":
			if int(CombatD.ITEMS.get(it["id"], {}).get("heal", 0)) <= 0 or slot != "":
				return ""
			if dry:
				return "ok"
			_heal_with(to, it)
			return note
		"boost":
			if slot != "":
				return ""
			if dry:
				return "ok"
			if Game.use_boost(to, it["id"]):
				return "%s used %s. %s" % [_fname(to), it["name"], ", ".join(gear_stat_lines(CombatD.BOOSTS[it["id"]]))]
			return ""
	return ""

func _give_to(from: int, to: String, slot := "") -> void:
	if from < 0:
		return
	note = _apply(from, to, slot)
	if note != "":
		_click()
	_rebuild()
	note = ""

func _take_off(i: int) -> void:
	if i < 0 or i >= cells.size() or cells[i]["kind"] != "slot":
		return
	var c: Dictionary = cells[i]
	var g: String = Game.slots_of(c["f"]).get(c["slot"], "")
	if g == "":
		return
	Game.unequip(c["f"], c["slot"])
	note = "%s took off %s." % [_fname(c["f"]), CombatD.GEAR.get(g, {}).get("name", g)]
	_click()
	if lv and lv.has_method("play_sound"): lv.play_sound("sfx_cloth", -7.0, 0.9)
	_rebuild()
	note = ""

func _activate() -> void:   # E / Enter
	if page != "gear" or sel >= cells.size():
		return
	var c: Dictionary = cells[sel]
	if c["kind"] == "slot":
		_take_off(sel)
	elif not _item_at(sel).is_empty():
		var r: Rect2 = c["rect"]
		_open_item_menu(sel, pagebox.global_position + r.position + Vector2(r.size.x, 0))

# ---------------------------------------------------------------- drag & drop
var bag_well: Control

func _drag_from(i: int, box: Control) -> Variant:
	var it := _item_at(i)
	if page != "gear" or it.is_empty():
		return null
	_close_popup()   # a picker/viewer left open would sit over every drop target
	sel = i
	_show_sel()
	var pv := Control.new()   # the icon under the cursor
	var tex: Texture2D = lv.item_icon(it["id"]) if lv else null
	if tex:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(56, 56); t.position = Vector2(-28, -28)
		t.modulate = Color(1, 1, 1, 0.85)
		pv.add_child(t)
	else:
		var l := Label.new()
		l.text = it["name"]
		l.add_theme_font_override("font", serif_bold); l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_color", GOLD)
		l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 5)
		l.position = Vector2(-20, -12)
		pv.add_child(l)
	box.set_drag_preview(pv)
	_dragging = true
	for z in zones:   # every card that would take it lights up
		var ok := _apply(i, z["f"], "", true) != ""
		z["hint"].add_theme_color_override("font_color", Color("#ffd27a") if ok else Color(1, 1, 1, 0.0))
	return { "inv_cell": i }

func _src(data) -> int:
	return int(data["inv_cell"]) if data is Dictionary and data.has("inv_cell") and int(data["inv_cell"]) < cells.size() else -1

func _hl(node: Control, on: bool) -> void:
	var sb = node.get_theme_stylebox("panel")
	if sb is StyleBoxFlat:
		sb.border_color = GOLD if on else Color("#b8913a")
		sb.set_border_width_all(4 if on else 2)

func _clear_hl() -> void:
	for z in zones:
		if is_instance_valid(z["node"]):
			_hl(z["node"], false)

func _can_drop_zone(zi: int, data) -> bool:
	var i := _src(data)
	var ok := i >= 0 and _apply(i, zones[zi]["f"], "", true) != ""
	_clear_hl()
	if ok:
		_hl(zones[zi]["node"], true)
	return ok

func _drop_zone(zi: int, data) -> void:
	_clear_hl()
	_give_to(_src(data), zones[zi]["f"])

func _can_drop_cell(target: int, data) -> bool:
	var i := _src(data)
	if i < 0 or i == target:
		return false
	var c: Dictionary = cells[target]
	_clear_hl()
	if c["kind"] == "slot":   # straight into that slot (the old piece goes back in the bag)
		var ok := _apply(i, c["f"], c["slot"], true) != ""
		if ok:
			for z in zones:
				if z["f"] == c["f"]:
					_hl(z["node"], true)
		return ok
	return cells[i]["kind"] == "slot"   # worn gear onto the bag = take it off

func _drop_cell(target: int, data) -> void:
	_clear_hl()
	var i := _src(data)
	var c: Dictionary = cells[target]
	if c["kind"] == "slot":
		_give_to(i, c["f"], c["slot"])
	elif cells[i]["kind"] == "slot":
		_take_off(i)

func _can_drop_bag(data) -> bool:
	_clear_hl()
	var i := _src(data)
	return i >= 0 and cells[i]["kind"] == "slot"

func _drop_bag(data) -> void:
	_take_off(_src(data))

var _dragging := false
func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_END and _dragging:
		_dragging = false
		_clear_hl()
		for z in zones:
			if is_instance_valid(z["hint"]):
				z["hint"].add_theme_color_override("font_color", Color(1, 1, 1, 0.0))

func _heal_verb(id: String) -> String:
	return "Drink" if id == "beer" else "Eat"

func _heal_with(fid: String, it: Dictionary) -> void:
	var fname: String = CombatD.PARTY[fid]["name"]
	var got := Game.use_heal_item(fid, it["id"])
	if got > 0:
		Game.ach.bump(it["id"])   # Crunk (3 beezy) / Slopbowl Consumer (3 bowls)
		note = "%s %s %s. +%d HP (%d/%d)." % [fname, "drank a" if it["id"] == "beer" else "ate a", it["name"], got, Game.hp(fid), Game.max_hp(fid)]
		_click()
	else:
		note = "%s is already at full HP." % fname

func _set_page(p: String) -> void:
	page = p
	_click()
	_rebuild()

func _move(dir: Vector2) -> void:
	if cells.is_empty():
		return
	var from: Vector2 = cells[sel]["rect"].get_center()
	var best := -1
	var best_score := INF
	for i in cells.size():
		if i == sel:
			continue
		var d: Vector2 = cells[i]["rect"].get_center() - from
		var along := d.dot(dir)
		if along <= 4.0:
			continue
		var side := absf(d.dot(Vector2(dir.y, dir.x)))
		var score := along + side * 2.5
		if score < best_score:
			best_score = score
			best = i
	if best >= 0:
		sel = best
		_show_sel()

func _click() -> void:
	if lv and lv.get("ui_sfx"):
		lv.ui_sfx.play()

func _input(ev: InputEvent) -> void:
	if MenuUI.stack.is_empty() or MenuUI.stack.back() != self:
		return
	if Engine.get_process_frames() - _opened_at < 2:   # the key press that opened us
		return
	if popup_layer:   # right-click menu or the big picture is open: any back/confirm key closes it, nothing else gets through
		if ev.is_pressed() and not ev.is_echo() and not ev is InputEventMouse:
			if ev is InputEventKey and popup_view_idx >= 0 and ev.physical_keycode >= KEY_1 and ev.physical_keycode < KEY_1 + fighters.size():
				var pi := popup_view_idx   # the picker is open: 1–4 picks who gets it
				_close_popup()
				_give_to(pi, fighters[ev.physical_keycode - KEY_1])
			elif ev.is_action_pressed("interact") or ev.is_action_pressed("ui_accept"):
				if popup_view_idx >= 0:
					var i := popup_view_idx
					_close_popup()
					_view_item(i)
				else:
					_close_popup()
			elif ev.is_action_pressed("party_menu") or ev.is_action_pressed("pause") or ev.is_action_pressed("ui_cancel") or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B):
				_close_popup()
			get_viewport().set_input_as_handled()
		return
	var handled := true
	if ev is InputEventJoypadButton and ev.pressed and ev.button_index in [JOY_BUTTON_B]:
		close()
	elif ev.is_action_pressed("party_menu") or ev.is_action_pressed("pause") or ev.is_action_pressed("ui_cancel"):
		close()
	elif ev is InputEventKey and ev.pressed and not ev.echo and page == "gear" and ev.physical_keycode >= KEY_1 and ev.physical_keycode < KEY_1 + fighters.size():
		if sel < cells.size():
			_give_to(sel, fighters[ev.physical_keycode - KEY_1])
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.physical_keycode == KEY_J:
		_set_page("quests" if page == "gear" else "gear")
	elif page == "quests" and (ev.is_action_pressed("move_forward") or ev.is_action_pressed("ui_up")):
		_quest_move(-1)
	elif page == "quests" and (ev.is_action_pressed("move_back") or ev.is_action_pressed("ui_down")):
		_quest_move(1)
	elif ev.is_action_pressed("move_forward") or ev.is_action_pressed("ui_up"):
		_move(Vector2.UP)
	elif ev.is_action_pressed("move_back") or ev.is_action_pressed("ui_down"):
		_move(Vector2.DOWN)
	elif ev.is_action_pressed("move_left") or ev.is_action_pressed("ui_left"):
		_move(Vector2.LEFT)
	elif ev.is_action_pressed("move_right") or ev.is_action_pressed("ui_right"):
		_move(Vector2.RIGHT)
	elif ev.is_action_pressed("interact") or ev.is_action_pressed("ui_accept"):
		_activate()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()

# ---------------------------------------------------------------- right-click menu + big picture

var popup_layer: Control          # right-click menu or picture viewer (only one at a time)
var popup_view_idx := -1          # which cell the open right-click menu is for (-1 = viewer is open instead)

# What's in a cell: { id, name, kind, count } or {} if it's empty
func _item_at(i: int) -> Dictionary:
	if i < 0 or i >= cells.size():
		return {}
	var c: Dictionary = cells[i]
	if c["kind"] == "slot":
		var g: String = Game.slots_of(c["f"]).get(c["slot"], "")
		return { "id": g, "name": CombatD.GEAR.get(g, {}).get("name", g), "count": 1, "kind": "gear" } if g != "" else {}
	if c["i"] < bag.size():
		return bag[c["i"]]
	return {}

func _popup_base(dim: float) -> Control:
	_close_popup()
	popup_layer = Control.new()
	popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, dim)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	popup_layer.add_child(shade)
	popup_layer.gui_input.connect(func(ev):   # click outside = close
		if ev is InputEventMouseButton and ev.pressed:
			_close_popup())
	add_child(popup_layer)
	return popup_layer

func _close_popup() -> void:
	if popup_layer:
		popup_layer.queue_free()
		popup_layer = null
	popup_view_idx = -1

func _open_item_menu(i: int, at: Vector2) -> void:   # right-click / E: View + one row per fighter
	if page != "gear" or _item_at(i).is_empty():
		return
	var layer := _popup_base(0.0)
	popup_view_idx = i
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1d1814"); sb.border_color = GOLD; sb.set_border_width_all(2); sb.set_corner_radius_all(5)
	sb.content_margin_left = 4; sb.content_margin_right = 4; sb.content_margin_top = 4; sb.content_margin_bottom = 4
	box.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	box.add_child(col)
	col.add_child(_menu_button("View", func():
		_close_popup()
		_view_item(i)))
	var it := _item_at(i)
	var c: Dictionary = cells[i]
	if c["kind"] == "slot":
		col.add_child(_menu_button("Take off", func():
			_close_popup()
			_take_off(i)))
	var heal_n := int(CombatD.ITEMS.get(it.get("id", ""), {}).get("heal", 0))
	for k in fighters.size():
		var to: String = fighters[k]
		if _apply(i, to, "", true) == "":
			continue
		var label := ""
		match it["kind"]:
			"gear": label = ("Give to %s" if c["kind"] == "slot" else "Equip on %s") % _fname(to)
			"use": label = "%s: %s (+%d HP)" % [_fname(to), _heal_verb(it["id"]), heal_n]
			"boost": label = "Use on %s" % _fname(to)
		var bt := _menu_button("%d  %s" % [k + 1, label], func():
			_close_popup()
			_give_to(i, to))
		if it["kind"] == "use" and Game.hp(to) >= Game.max_hp(to):
			bt.text = "%d  %s (full HP)" % [k + 1, _fname(to)]; bt.disabled = true
		col.add_child(bt)
	layer.add_child(box)
	box.reset_size()
	var vp := get_viewport_rect().size
	box.position = (at - global_position + Vector2(4, 4)).clamp(Vector2(8, 8), vp - box.size - Vector2(8, 8))   # stay on screen
	_click()

func _menu_button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text; b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(190, 32)
	b.add_theme_font_override("font", serif_bold); b.add_theme_font_size_override("font_size", 16)
	b.add_theme_color_override("font_color", Color("#f3e3b0")); b.add_theme_color_override("font_hover_color", GOLD)
	var bs := StyleBoxFlat.new(); bs.bg_color = Color(0, 0, 0, 0); bs.content_margin_left = 8
	var bh := StyleBoxFlat.new(); bh.bg_color = Color(1, 1, 1, 0.08); bh.content_margin_left = 8
	b.add_theme_stylebox_override("normal", bs); b.add_theme_stylebox_override("hover", bh); b.add_theme_stylebox_override("pressed", bh)
	b.pressed.connect(cb)
	UITheme.hook_button(b)
	return b

# The item's picture, big, over everything. Click / Esc / E / Tab closes it.
func _view_item(i: int) -> void:
	var it := _item_at(i)
	if it.is_empty():
		return
	var layer := _popup_base(0.72)
	popup_view_idx = -1
	var vp := get_viewport_rect().size
	var frame := Panel.new()
	var fs := StyleBoxFlat.new()
	fs.bg_color = Color("#1d1814"); fs.border_color = GOLD; fs.set_border_width_all(3); fs.set_corner_radius_all(10)
	fs.shadow_color = Color(0, 0, 0, 0.6); fs.shadow_size = 20
	frame.add_theme_stylebox_override("panel", fs)
	frame.size = Vector2(560, 600)
	frame.position = (vp - frame.size) / 2.0
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(frame)
	var tex: Texture2D = lv.item_icon(it["id"])
	if tex:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(24, 24); t.size = Vector2(512, 480)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_child(t)
	else:
		var none := _txt("(no picture yet)", Vector2(0, 230), 22, Color(1, 1, 1, 0.5), serif, frame)
		none.size = Vector2(560, 30); none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var nm := _txt(it["name"], Vector2(0, 514), 26, GOLD, serif_bold, frame)
	nm.size = Vector2(560, 34); nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var hint := _txt("Click anywhere or press Esc to close", Vector2(0, 554), 14, Color(1, 1, 1, 0.5), serif, frame)
	hint.size = Vector2(560, 20); hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_click()

func close() -> void:
	if not is_inside_tree():
		return
	MenuUI.stack.erase(self)
	closed.emit()
	UITheme.fade_free(self)

func _exit_tree() -> void:
	MenuUI.stack.erase(self)

# ---------------------------------------------------------------- little helpers

func _txt(t: String, pos: Vector2, size: int, color: Color, font: Font, parent: Node = null) -> Label:
	var l := Label.new()
	l.text = t
	l.position = pos
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if parent == null and font != script_font and (color == INK or color == INK_SOFT):   # stay readable over the handwriting
		l.add_theme_color_override("font_outline_color", Color(0.88, 0.8, 0.63, 0.9))
		l.add_theme_constant_override("outline_size", 6)
	(parent if parent else pagebox).add_child(l)
	return l

func _line(pos: Vector2, w: float, color: Color) -> void:
	var r := ColorRect.new()
	r.color = color; r.position = pos; r.size = Vector2(w, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pagebox.add_child(r)

func _framed(r: Rect2, bg: Color) -> Panel:
	var p := Panel.new()
	p.position = r.position; p.size = r.size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg; sb.border_color = Color("#b8913a"); sb.set_border_width_all(2); sb.set_corner_radius_all(5)
	p.add_theme_stylebox_override("panel", sb)
	pagebox.add_child(p)
	return p

func _tab(t: String, pos: Vector2, on: bool, cb: Callable) -> void:
	var b := Button.new()
	b.text = t; b.focus_mode = Control.FOCUS_NONE
	b.position = pos; b.add_theme_font_override("font", serif_bold); b.add_theme_font_size_override("font_size", 14)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#2a2420") if on else Color(0, 0, 0, 0.08); sb.border_color = Color("#b8913a"); sb.set_border_width_all(1); sb.set_corner_radius_all(4)
	sb.content_margin_left = 8; sb.content_margin_right = 8; sb.content_margin_top = 2; sb.content_margin_bottom = 2
	for s in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(s, sb)
	b.add_theme_color_override("font_color", GOLD if on else INK)
	b.add_theme_color_override("font_hover_color", GOLD if on else INK_SOFT)
	b.pressed.connect(cb)
	UITheme.hook_button(b)
	pagebox.add_child(b)

func _arrow(t: String, pos: Vector2, cb: Callable) -> void:
	var b := Button.new()
	b.text = t; b.flat = true; b.focus_mode = Control.FOCUS_NONE
	b.position = pos; b.add_theme_font_size_override("font_size", 18)
	b.add_theme_color_override("font_color", INK); b.add_theme_color_override("font_hover_color", Color("#8a5a10"))
	b.pressed.connect(cb)
	UITheme.hook_button(b)
	pagebox.add_child(b)

# The gold coin icon (inventory, victory screen). Made once, shared.
static var _coin: Texture2D
static func coin_texture() -> Texture2D:
	if _coin == null:
		_coin = _make_coin()
	return _coin

# A gear piece's numbers as short lines ("+25 max HP", "+10% damage"...)
static func gear_stat_lines(G: Dictionary) -> Array:
	var out := []
	if G.get("armor", 0): out.append("+%d armor (each hit does %d less)" % [G["armor"], G["armor"]])
	if G.get("hp", 0): out.append("+%d max HP" % G["hp"])
	if G.get("power", 0.0): out.append("+%d%% damage" % int(round(G["power"] * 100)))
	if G.get("spd", 0): out.append("+%d speed" % G["spd"])
	if G.get("meter", 1.0) != 1.0: out.append("+%d%% meter gain" % int(round((G["meter"] - 1.0) * 100)))
	if G.get("start", 0): out.append("Start fights with %d meter" % G["start"])
	if G.get("no_ones", false): out.append("Crash Out dice never roll a 1")
	if G.get("gouge_proof", false): out.append("Immune to Price Gouged")
	if G.get("dodge", 0.0): out.append("%d%% chance to dodge a hit" % int(round(G["dodge"] * 100)))
	if G.get("foresee", false): out.append("Shows what the next enemy is about to do")
	return out

static func _make_coin() -> Texture2D:
	var n := 40
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n / 2.0 - 0.5, n / 2.0 - 0.5)
	for y in n:
		for x in n:
			var d := Vector2(x, y).distance_to(c) / (n / 2.0)
			if d > 1.0:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				var shade := 1.0 - 0.35 * clampf((x + y) / float(n * 2), 0.0, 1.0)
				var col := Color("#f5c842") * shade if d < 0.78 else Color("#a87a12")
				if d > 0.62 and d < 0.7:
					col = Color("#c99a1e")
				col.a = clampf((1.0 - d) * n / 2.0, 0.0, 1.0)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

# DRAFT: filler "lore" in cursive behind the page. Mostly unreadable on purpose (Deloye Lore has little to no lore).
const HANDWRITING := "In the year of the Third Spoon the Mogging Elf did walk upon the Pass, and the giant did sleep, for it was a Tuesday. Chapter eight thousand seven hundred eighty four, Section B twelve, sayeth that the metocy groweth only where no one is looking, and that the dragon who readeth this shall be called a nerd by the orc. Here endeth nothing, for nothing was ever begun. And lo, the goblins were between jobs, and the demon did sell capsules with no refunds, and the elf did condition his hair most thoroughly. Of the lore there is little, and of the little there is less. Volume nine is signed by nobody. In the year of the Fourth Spoon the orc did burn the map, and the map was the lore, and the lore was gone, and the dragon wept upon his book. Chapter eight thousand seven hundred eighty five is blank. It is the best chapter. Here endeth the chapter, and here beginneth the same chapter again, for the scribe had forgotten he had written it. In the year of the Third Spoon the Mogging Elf did walk upon the Pass, and the giant did sleep, for it was a Tuesday, and verily it was still a Tuesday."

const BLUR_SHADER := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * 2.5;
	vec3 c = vec3(0.0);
	float w = 0.0;
	for (int x = -4; x <= 4; x++) {
		for (int y = -4; y <= 4; y++) {
			float k = exp(-float(x * x + y * y) / 10.0);
			c += texture(screen_tex, SCREEN_UV + vec2(float(x), float(y)) * px).rgb * k;
			w += k;
		}
	}
	COLOR = vec4(c / w * 0.72, 1.0);
}
"""

const PARCHMENT_SHADER := """
shader_type canvas_item;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { float v = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { v += a * noise(p); p *= 2.03; a *= 0.5; } return v; }
void fragment() {
	vec2 uv = UV;
	vec3 base = vec3(0.87, 0.79, 0.62);
	float n = fbm(uv * vec2(9.0, 6.0));
	float stains = smoothstep(0.55, 0.85, fbm(uv * 3.0 + 7.3));
	vec3 col = base * (0.86 + 0.22 * n) - vec3(0.10, 0.10, 0.08) * stains;
	vec2 e = min(uv, 1.0 - uv);
	float edge = smoothstep(0.0, 0.10, min(e.x * 0.62, e.y));
	col = mix(vec3(0.42, 0.29, 0.15), col, 0.45 + 0.55 * edge);
	COLOR = vec4(col, 1.0);
}
"""

# 11/27 sound batch 4: does equipping this gear clink (metal) or rustle (cloth)?
const METAL_WORDS := ["mail", "helm", "lid", "can_", "ladle", "spoon", "chain", "crown", "bottlecap", "thimble", "badge", "neuralink", "scepter"]
static func _metal(id: String) -> bool:
	for w in METAL_WORDS:
		if w in id:
			return true
	return false
