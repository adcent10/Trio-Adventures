# CasinoGames: Rat Hawk Casino playable minigames + upgraded 3D Rat Race track + Fight Club spectator pit betting.
# Built modularly so cave.gd only builds props & delegates actions here (Step 3 + Step 4 + Arena expansion).
class_name CasinoGames
extends Node

const RACERS := [
	{ "id": "chinchilla", "name": "Chinchilla", "tex": "casino_race_chinchilla", "mult": 2.0, "spd": 1.08, "tag": "Velvet Favorite" },
	{ "id": "gerbil", "name": "Gerbil", "tex": "casino_race_gerbil", "mult": 3.0, "spd": 1.03, "tag": "Steady Runner" },
	{ "id": "mouse", "name": "Mouse", "tex": "casino_race_mouse", "mult": 3.0, "spd": 1.02, "tag": "Slippery Lane" },
	{ "id": "shrew", "name": "Shrew", "tex": "casino_race_shrew", "mult": 4.0, "spd": 0.99, "tag": "Angry Sprinter" },
	{ "id": "jerboa", "name": "Jerboa", "tex": "casino_race_jerboa", "mult": 5.0, "spd": 0.96, "tag": "Kangaroo Hops" },
	{ "id": "guinea_pig", "name": "Guinea Pig", "tex": "casino_race_guinea_pig", "mult": 6.0, "spd": 0.93, "tag": "Unit (Longshot)" },
]

const WHEEL_WEDGES := [
	{ "name": "10x BIG CHEESE", "mult": 10.0, "col": Color("#ffd36b") },
	{ "name": "BANKRUPT", "mult": 0.0, "col": Color("#8b2b2b") },
	{ "name": "2x Cheddar", "mult": 2.0, "col": Color("#d49b38") },
	{ "name": "1/2 Back", "mult": 0.5, "col": Color("#5c6b7a") },
	{ "name": "3x Aged Brie", "mult": 3.0, "col": Color("#c87de8") },
	{ "name": "Push (1x)", "mult": 1.0, "col": Color("#4f7a58") },
	{ "name": "5x Royal Gouda", "mult": 5.0, "col": Color("#ff9838") },
	{ "name": "BANKRUPT", "mult": 0.0, "col": Color("#8b2b2b") },
	{ "name": "2x Swiss", "mult": 2.0, "col": Color("#d49b38") },
	{ "name": "1/2 Back", "mult": 0.5, "col": Color("#5c6b7a") },
]

const SLOT_SYMS := [
	{ "id": "king", "label": "KING", "col": Color("#ffd36b"), "pay3": 15 },
	{ "id": "crown", "label": "CROWN", "col": Color("#ff9f43"), "pay3": 10 },
	{ "name": "gem", "label": "BRIE", "col": Color("#6fd6ff"), "pay3": 6 },
	{ "name": "cheese", "label": "SWISS", "col": Color("#f5d742"), "pay3": 4 },
	{ "id": "cherry", "label": "BERRY", "col": Color("#ff5c7c"), "pay3": 4 },
	{ "id": "chip", "label": "CHIP", "col": Color("#a29bfe"), "pay3": 3 },
]

const RED_NUMS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]

const PIT_TIERS := {
	"possum": 1, "hamster": 1,
	"mole_rat": 2, "squirrel": 2, "capybara": 2,
	"raccoon": 3, "beaver": 3,
	"big_back": 4,
}

# ================================================================ 3D Rat Race Track Builder
static func build_race_track(lv: Node, track_c: Vector3) -> void:
	var rx := 4.4
	var rz := 2.6
	var dirt := Models.mat("rough_linen", 1.2, Color(0.42, 0.30, 0.20))
	var curb_w := Util.mat(Color(0.92, 0.90, 0.86), 0.7)
	var gold := Util.mat(Color(0.92, 0.74, 0.25), 0.25)
	var green := Models.mat("rough_linen", 1.0, Color(0.14, 0.34, 0.16))
	var root := Node3D.new()
	root.name = "RatRaceTrack"
	lv.add_child(root)

	# Lush striped infield
	var inf_m := CylinderMesh.new()
	inf_m.top_radius = 1.0; inf_m.bottom_radius = 1.0; inf_m.height = 0.05
	var inf := MeshInstance3D.new()
	inf.mesh = inf_m
	inf.material_override = green
	inf.position = track_c + Vector3(0, 0.02, 0)
	inf.scale = Vector3(rx - 1.15, 1.0, rz - 1.05)
	root.add_child(inf)

	# Continuous smooth oval dirt segments + inner & outer rails
	var segs := 44
	for k in segs:
		var ang := k * TAU / float(segs)
		var next := (k + 1) * TAU / float(segs)
		var mid := (ang + next) * 0.5
		var p := track_c + Vector3(cos(mid) * rx, 0.03, sin(mid) * rz)
		var p0 := Vector3(cos(ang) * rx, 0, sin(ang) * rz)
		var p1 := Vector3(cos(next) * rx, 0, sin(next) * rz)
		var seg_len := p0.distance_to(p1) + 0.18
		var tan := (p1 - p0).normalized()
		var yaw := atan2(tan.x, tan.z)
		Models.block(root, p, Vector3(1.55, 0.04, seg_len), dirt, yaw)
		# Outer & inner fence rails + posts
		for rad in [[rx + 0.82, rz + 0.82], [rx - 0.85, rz - 0.85]]:
			var rp := track_c + Vector3(cos(mid) * rad[0], 0.34, sin(mid) * rad[1])
			var r0 := Vector3(cos(ang) * rad[0], 0, sin(ang) * rad[1])
			var r1 := Vector3(cos(next) * rad[0], 0, sin(next) * rad[1])
			var rtan := (r1 - r0).normalized()
			Models.block(root, rp, Vector3(0.05, 0.07, r0.distance_to(r1) + 0.06), curb_w, atan2(rtan.x, rtan.z))
			if k % 2 == 0:
				Models.block(root, track_c + Vector3(cos(ang) * rad[0], 0.20, sin(ang) * rad[1]), Vector3(0.06, 0.42, 0.06), gold if k % 4 == 0 else curb_w)

	# Finish line + Starting gate arch (at angle 0 = east side facing camera)
	var gate := track_c + Vector3(rx, 0, 0)
	for s in [-0.75, 0.75]:
		Models.block(root, gate + Vector3(s, 0.95, 0), Vector3(0.12, 1.9, 0.12), gold)
	Models.block(root, gate + Vector3(0, 1.9, 0), Vector3(1.75, 0.28, 0.18), Util.mat(Color(0.16, 0.08, 0.24)))
	for c in 8:
		var chk := Util.mat(Color.WHITE if c % 2 == 0 else Color.BLACK)
		Models.block(root, gate + Vector3(-0.7 + c * 0.2, 0.055, 0), Vector3(0.19, 0.01, 0.24), chk)

	var rl := Label3D.new()
	rl.text = "RAT HAWK DOWNS\n[RAT RACE]"
	rl.font_size = 44
	rl.pixel_size = 0.0062
	rl.outline_size = 10
	rl.modulate = Color("#ffd27a")
	rl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rl.position = track_c + Vector3(0, 2.25, 0)
	root.add_child(rl)

	if lv.has_method("_clight"):
		lv._clight(track_c + Vector3(0, 3.3, 0), Color(1.0, 0.88, 0.58), 2.0, 8.0, 6.0)

	# 6 Racer Sprites lined up at the starting line (idle bob; animated during live races)
	var sprites: Array = []
	for i in RACERS.size():
		var r: Dictionary = RACERS[i]
		var sp := Sprite3D.new()
		var tex_path := "res://assets/characters/%s.png" % r["tex"]
		if ResourceLoader.exists(tex_path):
			sp.texture = load(tex_path)
		sp.pixel_size = 0.0014
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.shaded = false
		var lane := -0.58 + float(i) * 0.23
		var pos := track_c + Vector3(rx + lane, 0.34, 0.35 + (i % 2) * 0.22)
		sp.position = pos
		root.add_child(sp)
		sprites.append({ "node": sp, "lane": lane, "home": pos, "data": r })
	lv.set_meta("race_sprites", sprites)
	lv.set_meta("race_center", track_c)


# ================================================================ Shared UI Chrome + Chips Helper
static func _check_chips_and_broke(lv: Node, spent: int) -> void:
	if spent > 0 and Game.chips <= 0:
		if Game.ach and Game.ach.find("broke_ahh_jit") != null:
			Game.achieve("broke_ahh_jit")
		if lv and lv.has_method("show_toast"):
			lv.show_toast("0 chips left! Head to The Cage if you want more.", 2.6)


static func _make_modal(lv: Node, title: String, size: Vector2) -> Dictionary:
	lv.busy = true
	lv.freeze_all(true)
	var layer := CanvasLayer.new()
	layer.layer = 14
	lv.add_child(layer)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.015, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = size
	panel.add_theme_stylebox_override("panel", UITheme.panel(0.97))
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var top := HBoxContainer.new()
	vb.add_child(top)
	var tl := UITheme.lbl(title, 24, "accent", UITheme.head_font())
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(tl)

	var chip_lbl := UITheme.lbl("Chips: %d" % Game.chips, 18, Color("#ffd36b"), UITheme.row_font())
	top.add_child(chip_lbl)

	var state := {
		"layer": layer,
		"vb": vb,
		"chip_lbl": chip_lbl,
		"locked": false,
		"closed": false,
	}
	var close_btn := UITheme.button("Close", 15.0)
	close_btn.pressed.connect(func():
		if not state["locked"]:
			state["closed"] = true)
	top.add_child(close_btn)
	state["close_btn"] = close_btn

	var refresh_cb := func(_v = 0):
		if is_instance_valid(chip_lbl):
			chip_lbl.text = "Chips: %d" % Game.chips
	Game.chips_changed.connect(refresh_cb)
	state["refresh_cb"] = refresh_cb
	return state


static func _wait_modal(lv: Node, state: Dictionary) -> void:
	while not state["closed"] and is_instance_valid(lv):
		if not state["locked"] and (Input.is_action_just_pressed("ui_cancel") or Input.is_action_just_pressed("pause")):
			UITheme.play("back")
			state["closed"] = true
			break
		await lv.get_tree().process_frame
	if Game.chips_changed.is_connected(state["refresh_cb"]):
		Game.chips_changed.disconnect(state["refresh_cb"])
	if is_instance_valid(state["layer"]):
		state["layer"].queue_free()
	if is_instance_valid(lv):
		lv.interact_cooldown = 0.35
		lv.freeze_all(false)
		lv.busy = false


static func _add_bet_row(vb: VBoxContainer, state: Dictionary, default_bet := 10) -> void:
	state["bet"] = clampi(default_bet, 1, maxi(1, Game.chips)) if Game.chips > 0 else 5
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	vb.add_child(row)
	var lbl := UITheme.lbl("Wager:", 17, "text", UITheme.row_font())
	row.add_child(lbl)
	var amt_lbl := UITheme.lbl("%d chips" % state["bet"], 18, "accent", UITheme.row_font())
	amt_lbl.custom_minimum_size.x = 120
	row.add_child(amt_lbl)
	for b in [5, 10, 25, 50]:
		var btn := UITheme.button(str(b), 15.0)
		var bv: int = b
		btn.pressed.connect(func():
			if state["locked"]:
				return
			UITheme.play("pick")
			state["bet"] = bv
			amt_lbl.text = "%d chips" % bv)
		row.add_child(btn)
	var all_btn := UITheme.button("All-In", 15.0)
	all_btn.pressed.connect(func():
		if state["locked"]:
			return
		UITheme.play("pick")
		state["bet"] = maxi(1, Game.chips)
		amt_lbl.text = "%d chips" % state["bet"])
	row.add_child(all_btn)
	state["amt_lbl"] = amt_lbl


static func _can_bet(lv: Node, bet: int, status_lbl: Label) -> bool:
	if Game.chips <= 0:
		status_lbl.text = "You're broke! Cash in gold at The Cage first."
		lv.play_sound("ui_back", -6.0)
		return false
	if bet <= 0 or bet > Game.chips:
		status_lbl.text = "Not enough chips (%d available)." % Game.chips
		lv.play_sound("ui_back", -6.0)
		return false
	return true


static func _set_locked(state: Dictionary, on: bool) -> void:
	state["locked"] = on
	if is_instance_valid(state.get("close_btn")):
		(state["close_btn"] as Button).disabled = on


# ================================================================ 1. SQUEAKJACK (Blackjack)
static func play_squeakjack(lv: Node) -> void:
	var st := _make_modal(lv, "SQUEAKJACK", Vector2(620, 440))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 10)

	var dealer_lbl := UITheme.lbl("Dealer's Hand", 16, "dim", UITheme.row_font())
	vb.add_child(dealer_lbl)
	var dealer_cards := HBoxContainer.new()
	dealer_cards.add_theme_constant_override("separation", 8)
	dealer_cards.custom_minimum_size.y = 74
	vb.add_child(dealer_cards)

	var player_lbl := UITheme.lbl("Your Hand", 16, "dim", UITheme.row_font())
	vb.add_child(player_lbl)
	var player_cards := HBoxContainer.new()
	player_cards.add_theme_constant_override("separation", 8)
	player_cards.custom_minimum_size.y = 74
	vb.add_child(player_cards)

	var msg := UITheme.lbl("Pick a wager and hit Deal. Blackjack pays 3:2.", 16, "note")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 560
	vb.add_child(msg)

	var btns := HBoxContainer.new()
	btns.add_theme_constant_override("separation", 10)
	vb.add_child(btns)
	var deal_b := UITheme.button("Deal", 17.0)
	var hit_b := UITheme.button("Hit", 17.0)
	var stand_b := UITheme.button("Stand", 17.0)
	var dbl_b := UITheme.button("Double", 17.0)
	for b in [deal_b, hit_b, stand_b, dbl_b]:
		btns.add_child(b)

	var ctx := {
		"deck": [], "p_hand": [], "d_hand": [], "active": false, "wager": 0, "hide_d": true,
	}

	var sync_btns := func() -> void:
		deal_b.disabled = ctx["active"]
		hit_b.disabled = not ctx["active"]
		stand_b.disabled = not ctx["active"]
		dbl_b.disabled = not ctx["active"] or ctx["p_hand"].size() != 2 or Game.chips < ctx["wager"]

	var render := func() -> void:
		_render_cards(dealer_cards, ctx["d_hand"], ctx["hide_d"])
		_render_cards(player_cards, ctx["p_hand"], false)
		var dv := "?" if ctx["hide_d"] else str(_bj_total(ctx["d_hand"]))
		var pv := str(_bj_total(ctx["p_hand"])) if not ctx["p_hand"].is_empty() else "-"
		dealer_lbl.text = "Dealer's Hand  (%s)" % dv
		player_lbl.text = "Your Hand  (%s)" % pv
		sync_btns.call()

	var finish_hand := func(payout: int, text: String, win := false) -> void:
		ctx["active"] = false
		ctx["hide_d"] = false
		if payout > 0:
			Game.add_chips(payout)
		_check_chips_and_broke(lv, ctx["wager"])
		msg.text = text
		lv.play_sound("sfx_coins" if win else "ui_back", -4.0)
		_set_locked(st, false)
		render.call()

	var run_dealer := func() -> void:
		ctx["hide_d"] = false
		while _bj_total(ctx["d_hand"]) < 17:
			ctx["d_hand"].append(ctx["deck"].pop_back())
		var pt := _bj_total(ctx["p_hand"])
		var dt := _bj_total(ctx["d_hand"])
		var w: int = ctx["wager"]
		if dt > 21 or pt > dt:
			finish_hand.call(w * 2, "Dealer %d vs Your %d — YOU WIN +%d chips!" % [dt, pt, w], true)
		elif pt == dt:
			finish_hand.call(w, "Push (%d vs %d). Wager returned." % [pt, dt], true)
		else:
			finish_hand.call(0, "Dealer %d beats %d. House takes %d chips." % [dt, pt, w], false)

	deal_b.pressed.connect(func():
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		Game.add_chips(-bet)
		lv.play_sound("ui_pick", -4.0)
		var deck := _new_deck()
		ctx["deck"] = deck
		ctx["wager"] = bet
		ctx["p_hand"] = [deck.pop_back(), deck.pop_back()]
		ctx["d_hand"] = [deck.pop_back(), deck.pop_back()]
		ctx["active"] = true
		ctx["hide_d"] = true
		_set_locked(st, true)
		var pt := _bj_total(ctx["p_hand"])
		var dt := _bj_total(ctx["d_hand"])
		if pt == 21 or dt == 21:
			if pt == 21 and dt == 21:
				finish_hand.call(bet, "Double Blackjack! Push — wager returned.", true)
			elif pt == 21:
				var tot := bet + ceili(bet * 1.5)
				finish_hand.call(tot, "SQUEAKJACK! Natural 21 pays +%d chips!" % (tot - bet), true)
			else:
				finish_hand.call(0, "Dealer has Blackjack (%d). House takes %d chips." % [dt, bet], false)
			return
		msg.text = "Hit, Stand, or Double Down."
		render.call())

	hit_b.pressed.connect(func():
		ctx["p_hand"].append(ctx["deck"].pop_back())
		lv.play_sound("sfx_page_flip", -4.0)
		var pt := _bj_total(ctx["p_hand"])
		if pt > 21:
			finish_hand.call(0, "BUST (%d)! House keeps %d chips." % [pt, ctx["wager"]], false)
		elif pt == 21:
			run_dealer.call()
		else:
			render.call())

	stand_b.pressed.connect(func():
		lv.play_sound("ui_pick", -4.0)
		run_dealer.call())

	dbl_b.pressed.connect(func():
		var w: int = ctx["wager"]
		if Game.chips < w:
			return
		Game.add_chips(-w)
		ctx["wager"] = w * 2
		ctx["p_hand"].append(ctx["deck"].pop_back())
		lv.play_sound("sfx_coins", -6.0)
		var pt := _bj_total(ctx["p_hand"])
		if pt > 21:
			finish_hand.call(0, "Doubled & BUSTED (%d)! Lost %d chips." % [pt, ctx["wager"]], false)
		else:
			run_dealer.call())

	render.call()
	await _wait_modal(lv, st)


static func _new_deck() -> Array:
	var deck := []
	for s in ["S", "H", "D", "C"]:
		for r in range(1, 14):
			deck.append([r, s])
	deck.shuffle()
	return deck


static func _bj_total(hand: Array) -> int:
	var tot := 0
	var aces := 0
	for c in hand:
		var r: int = c[0]
		if r == 1:
			aces += 1
			tot += 11
		elif r >= 10:
			tot += 10
		else:
			tot += r
	while tot > 21 and aces > 0:
		tot -= 10
		aces -= 1
	return tot


static func _render_cards(box: HBoxContainer, hand: Array, hide_second: bool) -> void:
	for ch in box.get_children():
		ch.queue_free()
	for i in hand.size():
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(56, 72)
		var sb := StyleBoxFlat.new()
		var hidden := hide_second and i == 1
		sb.bg_color = Color("#3a2356") if hidden else Color("#f7f1e1")
		sb.border_color = Color("#ffd36b") if hidden else Color("#5a4a34")
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(6)
		card.add_theme_stylebox_override("panel", sb)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", UITheme.fs(18))
		if hidden:
			lbl.text = "?"
			lbl.add_theme_color_override("font_color", Color("#ffd36b"))
		else:
			var r: int = hand[i][0]
			var s: String = hand[i][1]
			var rn: String = { 1: "A", 11: "J", 12: "Q", 13: "K" }.get(r, str(r))
			var sn: String = { "S": "♠", "H": "♥", "D": "♦", "C": "♣" }[s]
			lbl.text = "%s\n%s" % [rn, sn]
			lbl.add_theme_color_override("font_color", Color("#b82020") if (s == "H" or s == "D") else Color("#1c1922"))
		card.add_child(lbl)
		box.add_child(card)


# ================================================================ 2. BRIE-CARAT (Baccarat)
static func play_briecarat(lv: Node) -> void:
	var st := _make_modal(lv, "BRIE-CARAT", Vector2(600, 420))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 10)
	st["pick"] = "player"

	var side_row := HBoxContainer.new()
	side_row.add_theme_constant_override("separation", 10)
	vb.add_child(side_row)
	var pick_lbl := UITheme.lbl("Betting on: PLAYER (2x)", 16, "accent", UITheme.row_font())
	for opt in [["player", "Player (2x)"], ["banker", "Banker (2x)"], ["tie", "Tie (8x)"]]:
		var btn := UITheme.button(opt[1], 15.0)
		var o: Array = opt
		btn.pressed.connect(func():
			if st["locked"]:
				return
			UITheme.play("pick")
			st["pick"] = o[0]
			pick_lbl.text = "Betting on: %s" % o[1])
		side_row.add_child(btn)
	vb.add_child(pick_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.add_theme_constant_override("separation", 30)
	vb.add_child(cards_row)
	var p_col := VBoxContainer.new(); cards_row.add_child(p_col)
	var p_lbl := UITheme.lbl("Player: -", 17, "text", UITheme.row_font()); p_col.add_child(p_lbl)
	var p_box := HBoxContainer.new(); p_box.custom_minimum_size.y = 74; p_col.add_child(p_box)
	var b_col := VBoxContainer.new(); cards_row.add_child(b_col)
	var b_lbl := UITheme.lbl("Banker: -", 17, "text", UITheme.row_font()); b_col.add_child(b_lbl)
	var b_box := HBoxContainer.new(); b_box.custom_minimum_size.y = 74; b_col.add_child(b_box)

	var msg := UITheme.lbl("Closest hand to 9 wins. Pick a side and Deal.", 16, "note")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 540
	vb.add_child(msg)

	var deal_btn := UITheme.button("Deal Hand", 18.0)
	vb.add_child(deal_btn)

	deal_btn.pressed.connect(func():
		if st["locked"]:
			return
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		_set_locked(st, true)
		deal_btn.disabled = true
		Game.add_chips(-bet)
		lv.play_sound("sfx_page_flip", -4.0)
		var deck := _new_deck()
		var ph := [deck.pop_back(), deck.pop_back()]
		var bh := [deck.pop_back(), deck.pop_back()]
		var pt := _bac_tot(ph)
		var bt := _bac_tot(bh)
		if pt < 8 and bt < 8:
			if pt <= 5:
				ph.append(deck.pop_back())
				pt = _bac_tot(ph)
			if bt <= 5:
				bh.append(deck.pop_back())
				bt = _bac_tot(bh)
		_render_cards(p_box, ph, false)
		_render_cards(b_box, bh, false)
		p_lbl.text = "Player: %d" % pt
		b_lbl.text = "Banker: %d" % bt
		var winner := "tie" if pt == bt else ("player" if pt > bt else "banker")
		var pick: String = st["pick"]
		if winner == pick:
			var pay := bet * (8 if pick == "tie" else 2)
			Game.add_chips(pay)
			lv.play_sound("sfx_coins", -2.0)
			msg.text = "%s wins (%d vs %d)! Returned %d chips!" % [winner.capitalize(), pt, bt, pay]
		elif winner == "tie" and pick != "tie":
			Game.add_chips(bet)
			lv.play_sound("ui_pick", -4.0)
			msg.text = "Tie (%d vs %d)! Wager pushed back." % [pt, bt]
		else:
			lv.play_sound("ui_back", -4.0)
			msg.text = "%s wins (%d vs %d). Lost %d chips." % [winner.capitalize(), pt, bt, bet]
		_check_chips_and_broke(lv, bet)
		_set_locked(st, false)
		deal_btn.disabled = false)

	await _wait_modal(lv, st)


static func _bac_tot(hand: Array) -> int:
	var s := 0
	for c in hand:
		var r: int = c[0]
		s += 0 if r >= 10 else r
	return s % 10


# ================================================================ 3. RAT-OULETTE
static func play_roulette(lv: Node) -> void:
	var st := _make_modal(lv, "RAT-OULETTE", Vector2(640, 440))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 10)
	st["mode"] = "red"
	st["num"] = 7

	var pick_lbl := UITheme.lbl("Bet: RED (2x)", 17, "accent", UITheme.row_font())
	vb.add_child(pick_lbl)

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for opt in [
		["red", "Red (2x)"], ["black", "Black (2x)"], ["even", "Even (2x)"], ["odd", "Odd (2x)"],
		["d1", "1-12 (3x)"], ["d2", "13-24 (3x)"], ["d3", "25-36 (3x)"], ["zero", "0 Green (18x)"],
	]:
		var btn := UITheme.button(opt[1], 14.0)
		var o: Array = opt
		btn.pressed.connect(func():
			if st["locked"]:
				return
			UITheme.play("pick")
			st["mode"] = o[0]
			pick_lbl.text = "Bet: %s" % o[1])
		grid.add_child(btn)

	# Lucky exact number selector row
	var num_row := HBoxContainer.new()
	num_row.add_theme_constant_override("separation", 8)
	vb.add_child(num_row)
	var num_btn := UITheme.button("Exact Number #7 (18x)", 14.0)
	var minus_b := UITheme.button("-", 14.0)
	var plus_b := UITheme.button("+", 14.0)
	for b in [minus_b, num_btn, plus_b]:
		num_row.add_child(b)
	var set_num := func(d: int) -> void:
		if st["locked"]:
			return
		UITheme.play("pick")
		st["num"] = clampi(int(st["num"]) + d, 1, 36)
		num_btn.text = "Exact Number #%d (18x)" % st["num"]
		st["mode"] = "exact"
		pick_lbl.text = "Bet: Exact #%d (18x)" % st["num"]
	minus_b.pressed.connect(func(): set_num.call(-1))
	plus_b.pressed.connect(func(): set_num.call(1))
	num_btn.pressed.connect(func(): set_num.call(0))

	var dial := PanelContainer.new()
	dial.custom_minimum_size = Vector2(220, 62)
	dial.add_theme_stylebox_override("panel", UITheme.row(true))
	vb.add_child(dial)
	var dial_lbl := UITheme.lbl("-- READY --", 24, "accent", UITheme.head_font())
	dial_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dial.add_child(dial_lbl)

	var msg := UITheme.lbl("Place a chip bet and spin the wheel.", 16, "note")
	vb.add_child(msg)
	var spin_btn := UITheme.button("Spin Rat-oulette!", 18.0)
	vb.add_child(spin_btn)

	spin_btn.pressed.connect(func():
		if st["locked"]:
			return
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		_set_locked(st, true)
		spin_btn.disabled = true
		Game.add_chips(-bet)
		lv.play_sound("sfx_dice", -2.0)
		var win_n := randi() % 37
		for k in 16:
			var f := randi() % 37
			dial_lbl.text = "%d  (%s)" % [f, _roulette_col(f)]
			await lv.get_tree().create_timer(0.04 + k * 0.012).timeout
			if not is_instance_valid(lv) or st["closed"]:
				return
		var rcol := _roulette_col(win_n)
		dial_lbl.text = "%d  %s" % [win_n, rcol]
		var mult := 0
		var mode: String = st["mode"]
		match mode:
			"red": mult = 2 if rcol == "RED" else 0
			"black": mult = 2 if rcol == "BLACK" else 0
			"even": mult = 2 if (win_n > 0 and win_n % 2 == 0) else 0
			"odd": mult = 2 if (win_n > 0 and win_n % 2 == 1) else 0
			"d1": mult = 3 if (win_n >= 1 and win_n <= 12) else 0
			"d2": mult = 3 if (win_n >= 13 and win_n <= 24) else 0
			"d3": mult = 3 if (win_n >= 25 and win_n <= 36) else 0
			"zero": mult = 18 if win_n == 0 else 0
			"exact": mult = 18 if win_n == int(st["num"]) else 0
		if mult > 0:
			var pay := bet * mult
			Game.add_chips(pay)
			lv.play_sound("sting_quest" if mult >= 18 else "sfx_coins", -2.0)
			msg.text = "Landed on %d %s — WINNER! +%d chips returned!" % [win_n, rcol, pay]
		else:
			lv.play_sound("sfx_pop", -4.0)
			msg.text = "Landed on %d %s. House takes %d chips." % [win_n, rcol, bet]
		_check_chips_and_broke(lv, bet)
		_set_locked(st, false)
		spin_btn.disabled = false)

	await _wait_modal(lv, st)


static func _roulette_col(n: int) -> String:
	if n == 0:
		return "GREEN"
	return "RED" if n in RED_NUMS else "BLACK"


# ================================================================ 4. CHEDDAR SLOTS
static func play_slots(lv: Node) -> void:
	var st := _make_modal(lv, "CHEDDAR SLOTS", Vector2(560, 390))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 5)

	var reels_box := HBoxContainer.new()
	reels_box.add_theme_constant_override("separation", 16)
	reels_box.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(reels_box)

	var reel_lbls: Array = []
	var reel_styles: Array = []
	for i in 3:
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(138, 96)
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color("#1d1629")
		sb.border_color = Color("#ffd36b")
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(8)
		p.add_theme_stylebox_override("panel", sb)
		var l := UITheme.lbl("CHEDDAR", 20, Color("#ffd36b"), UITheme.head_font())
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		reels_box.add_child(p)
		reel_lbls.append(l)
		reel_styles.append(sb)

	var paytable := UITheme.lbl("3x KING=15x · 3x CROWN=10x · 3x BRIE=6x · 3x Other=3-4x · 2 Match=1.5x", 13, "dim")
	paytable.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(paytable)

	var msg := UITheme.lbl("Pull the lever to spin the cheddar reels.", 16, "note")
	vb.add_child(msg)
	var spin_btn := UITheme.button("PULL LEVER", 19.0)
	vb.add_child(spin_btn)

	spin_btn.pressed.connect(func():
		if st["locked"]:
			return
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		_set_locked(st, true)
		spin_btn.disabled = true
		Game.add_chips(-bet)
		lv.play_sound("ui_open", -4.0)

		var picks := [randi() % SLOT_SYMS.size(), randi() % SLOT_SYMS.size(), randi() % SLOT_SYMS.size()]
		for step in 18:
			for r in 3:
				if step < 8 + r * 5:
					var sym: Dictionary = SLOT_SYMS[(randi() + step) % SLOT_SYMS.size()]
					reel_lbls[r].text = sym["label"]
					reel_lbls[r].add_theme_color_override("font_color", sym["col"])
					reel_styles[r].border_color = sym["col"]
				elif step == 8 + r * 5:
					var final_s: Dictionary = SLOT_SYMS[picks[r]]
					reel_lbls[r].text = final_s["label"]
					reel_lbls[r].add_theme_color_override("font_color", final_s["col"])
					reel_styles[r].border_color = final_s["col"]
					lv.play_sound("ui_pick", -4.0)
			await lv.get_tree().create_timer(0.06).timeout
			if not is_instance_valid(lv) or st["closed"]:
				return
		for r in 3:
			var final_s: Dictionary = SLOT_SYMS[picks[r]]
			reel_lbls[r].text = final_s["label"]
			reel_lbls[r].add_theme_color_override("font_color", final_s["col"])
			reel_styles[r].border_color = final_s["col"]

		var a: int = picks[0]; var b_i: int = picks[1]; var c_i: int = picks[2]
		if a == b_i and b_i == c_i:
			var mult: int = SLOT_SYMS[a]["pay3"]
			var pay := bet * mult
			Game.add_chips(pay)
			lv.play_sound("sting_quest", -2.0)
			msg.text = "JACKPOT! Triple %s pays %dx (%d chips)!" % [SLOT_SYMS[a]["label"], mult, pay]
		elif a == b_i or b_i == c_i or a == c_i:
			var pay := ceili(bet * 1.5)
			Game.add_chips(pay)
			lv.play_sound("sfx_coins", -4.0)
			msg.text = "Pair match! Returned %d chips." % pay
		else:
			lv.play_sound("ui_back", -6.0)
			msg.text = "No cheddar this spin. (-%d chips)" % bet
		_check_chips_and_broke(lv, bet)
		_set_locked(st, false)
		spin_btn.disabled = false)

	await _wait_modal(lv, st)


# ================================================================ 5. CHEESE WHEEL OF FORTUNE (spins real 3D wheel!)
static func play_wheel(lv: Node) -> void:
	var st := _make_modal(lv, "CHEESE WHEEL OF FORTUNE", Vector2(540, 350))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 10)

	var wedge_card := PanelContainer.new()
	wedge_card.custom_minimum_size = Vector2(360, 68)
	wedge_card.add_theme_stylebox_override("panel", UITheme.row(true))
	vb.add_child(wedge_card)
	var wedge_lbl := UITheme.lbl("SPIN THE BIG CHEESE WHEEL", 20, "accent", UITheme.head_font())
	wedge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wedge_card.add_child(wedge_lbl)

	var msg := UITheme.lbl("Wedges: 10x Big Cheese, 5x Gouda, 3x Brie, 2x, Push, 1/2, or BANKRUPT!", 15, "note")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 480
	vb.add_child(msg)

	var spin_btn := UITheme.button("SPIN THE WHEEL!", 19.0)
	vb.add_child(spin_btn)

	spin_btn.pressed.connect(func():
		if st["locked"]:
			return
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		_set_locked(st, true)
		spin_btn.disabled = true
		Game.add_chips(-bet)
		lv.play_sound("sfx_dice", -2.0)

		var pick := randi() % WHEEL_WEDGES.size()
		var wheel_node: Node3D = lv.get_meta("cheese_wheel") if lv.has_meta("cheese_wheel") else null
		if wheel_node and is_instance_valid(wheel_node):
			var start_z := wheel_node.rotation.z
			var end_z := start_z + TAU * 3.0 + float(pick) * (TAU / float(WHEEL_WEDGES.size()))
			var tw := lv.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(wheel_node, "rotation:z", end_z, 2.2)

		for k in 20:
			var w_preview: Dictionary = WHEEL_WEDGES[(pick + k) % WHEEL_WEDGES.size()]
			wedge_lbl.text = w_preview["name"]
			wedge_lbl.add_theme_color_override("font_color", w_preview["col"])
			await lv.get_tree().create_timer(0.06 + k * 0.008).timeout
			if not is_instance_valid(lv) or st["closed"]:
				return

		var res: Dictionary = WHEEL_WEDGES[pick]
		wedge_lbl.text = res["name"]
		wedge_lbl.add_theme_color_override("font_color", res["col"])
		var m: float = res["mult"]
		var pay := int(round(bet * m))
		if pay > 0:
			Game.add_chips(pay)
		if m >= 5.0:
			lv.play_sound("sting_quest", -2.0)
			msg.text = "%s! Massive wheel win: %d chips!" % [res["name"], pay]
		elif m >= 1.0:
			lv.play_sound("sfx_coins", -3.0)
			msg.text = "Landed on %s! Returned %d chips." % [res["name"], pay]
		elif pay > 0:
			lv.play_sound("sfx_pop", -4.0)
			msg.text = "Nibbled! Got %d chips back." % pay
		else:
			lv.play_sound("sfx_boing", -2.0)
			msg.text = "BANKRUPT! Rat wheel ate your %d chips." % bet
		_check_chips_and_broke(lv, bet)
		_set_locked(st, false)
		spin_btn.disabled = false)

	await _wait_modal(lv, st)


# ================================================================ 6. RAT RACE (Bet -> Watch Live 3D Sprint!)
static func play_rat_race(lv: Node) -> void:
	var st := _make_modal(lv, "RAT HAWK DOWNS — RAT RACE", Vector2(640, 470))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 10)
	st["racer"] = 0

	var sel_lbl := UITheme.lbl("Picked: Chinchilla (2x)", 18, "accent", UITheme.row_font())
	vb.add_child(sel_lbl)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for i in RACERS.size():
		var r: Dictionary = RACERS[i]
		var btn := UITheme.button("%s (%dx) — %s" % [r["name"], int(r["mult"]), r["tag"]], 15.0)
		var idx := i
		btn.pressed.connect(func():
			UITheme.play("pick")
			st["racer"] = idx
			sel_lbl.text = "Picked: %s (%dx)" % [RACERS[idx]["name"], int(RACERS[idx]["mult"])])
		grid.add_child(btn)

	var msg := UITheme.lbl("Pick your rodent, place a bet, and watch the live 3D race!", 16, "note")
	vb.add_child(msg)

	var go := { "start": false }
	var race_btn := UITheme.button("START RACE!", 19.0)
	vb.add_child(race_btn)
	race_btn.pressed.connect(func():
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		Game.add_chips(-bet)
		go["start"] = true
		st["closed"] = true)

	await _wait_modal(lv, st)
	if not go["start"] or not is_instance_valid(lv):
		return

	# Live 3D race phase on the track
	var bet: int = st["bet"]
	var pick_idx: int = st["racer"]
	await _run_live_race(lv, bet, pick_idx)


static func _run_live_race(lv: Node, bet: int, pick_idx: int) -> void:
	lv.busy = true
	lv.freeze_all(true)
	var track_c: Vector3 = lv.get_meta("race_center") if lv.has_meta("race_center") else Vector3(12.0, 0, -29.5)
	var sprites: Array = lv.get_meta("race_sprites") if lv.has_meta("race_sprites") else []
	var old_focus = lv.focus_override
	var old_zoom: float = lv.zoom
	lv.focus_override = track_c
	lv.zoom = 9.0

	var hud_layer := CanvasLayer.new()
	hud_layer.layer = 14
	lv.add_child(hud_layer)
	var bar := PanelContainer.new()
	bar.anchor_left = 0.15; bar.anchor_right = 0.85; bar.anchor_top = 0.78; bar.anchor_bottom = 0.95
	bar.add_theme_stylebox_override("panel", UITheme.panel(0.92))
	hud_layer.add_child(bar)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	bar.add_child(vb)
	var lead_lbl := UITheme.lbl("AND THEY'RE OFF! Your pick: %s  |  [SPACE] Cheer once for a speed burst!" % RACERS[pick_idx]["name"], 17, "accent", UITheme.row_font())
	lead_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lead_lbl)
	var order_lbl := UITheme.lbl("1st: ...  2nd: ...  3rd: ...", 16, "text")
	order_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(order_lbl)

	lv.play_sound("sfx_bell", -2.0)
	var prog := []
	var vel := []
	for i in RACERS.size():
		prog.append(0.0)
		vel.append(float(RACERS[i]["spd"]) * randf_range(0.9, 1.08))

	var cheered := false
	var winner := -1
	var rx := 4.4
	var rz := 2.6
	var race_t := 0.0
	while winner < 0 and race_t < 14.0 and is_instance_valid(lv):
		var dt := lv.get_process_delta_time()
		race_t += dt
		if not cheered and Input.is_action_just_pressed("ui_accept"):
			cheered = true
			vel[pick_idx] += 0.28
			lv.play_sound("sfx_rat_squeak", -2.0)
			lead_lbl.text = "CHEER BOOST! %s surges ahead!" % RACERS[pick_idx]["name"]
		for i in RACERS.size():
			vel[i] = clampf(vel[i] + randf_range(-0.6, 0.65) * dt, 0.72, 1.45)
			prog[i] += vel[i] * dt * 0.155
			if prog[i] >= 1.0 and winner < 0:
				winner = i
			if i < sprites.size():
				var ang: float = float(prog[i]) * TAU
				var lane: float = sprites[i]["lane"]
				var sp: Sprite3D = sprites[i]["node"]
				sp.position = track_c + Vector3(cos(ang) * (rx + lane), 0.34 + absf(sin(race_t * 18.0 + i)) * 0.08, sin(ang) * (rz + lane))
		var order := [0, 1, 2, 3, 4, 5]
		order.sort_custom(func(a, b): return prog[a] > prog[b])
		order_lbl.text = "1st: %s   ·   2nd: %s   ·   3rd: %s" % [RACERS[order[0]]["name"], RACERS[order[1]]["name"], RACERS[order[2]]["name"]]
		await lv.get_tree().process_frame

	if winner < 0:
		winner = 0
	var win_r: Dictionary = RACERS[winner]
	if winner == pick_idx:
		var pay := int(round(bet * float(win_r["mult"])))
		Game.add_chips(pay)
		lv.play_sound("sting_quest", -2.0)
		lead_lbl.text = "%s WINS! YOU WON %d CHIPS!" % [win_r["name"].to_upper(), pay]
		lv.show_toast("Rat Race winner: %s (+%d chips!)" % [win_r["name"], pay], 3.0)
	else:
		lv.play_sound("sfx_rat_squeak2", -3.0)
		lead_lbl.text = "%s won the race! Better luck next heat." % win_r["name"]
		lv.show_toast("%s won! (-%d chips)" % [win_r["name"], bet], 2.5)
	_check_chips_and_broke(lv, bet)
	await lv.wait(2.0)

	# Reset sprites home
	for s in sprites:
		(s["node"] as Sprite3D).position = s["home"]
	if is_instance_valid(hud_layer):
		hud_layer.queue_free()
	lv.focus_override = old_focus
	lv.zoom = old_zoom
	lv.interact_cooldown = 0.35
	lv.freeze_all(false)
	lv.busy = false


# ================================================================ 7. FIGHTING ARENA — Pit Betting (Rat vs. Rat) + Rematch
static func open_arena_menu(lv: Node) -> void:
	var st := _make_modal(lv, "RAT HAWK FIGHT CLUB — PIT & WAGERS", Vector2(650, 460))
	var vb: VBoxContainer = st["vb"]
	_add_bet_row(vb, st, 15)

	var keys: Array = lv.fighters.keys()
	keys.sort()
	if keys.size() < 2:
		vb.add_child(UITheme.lbl("No fighters available right now.", 16, "bad"))
		await _wait_modal(lv, st)
		return

	st["red_i"] = 0
	st["blue_i"] = mini(keys.size() - 1, 7)
	st["corner"] = "red"

	var match_lbl := UITheme.lbl("", 18, "accent", UITheme.head_font())
	vb.add_child(match_lbl)
	var odds_lbl := UITheme.lbl("", 15, "dim")
	vb.add_child(odds_lbl)

	var pick_row := HBoxContainer.new()
	pick_row.add_theme_constant_override("separation", 10)
	vb.add_child(pick_row)
	var red_btn := UITheme.button("Bet Red Corner", 15.0)
	var blue_btn := UITheme.button("Bet Blue Corner", 15.0)
	var swap_btn := UITheme.button("New Matchup", 15.0)
	for b in [red_btn, blue_btn, swap_btn]:
		pick_row.add_child(b)

	var calc_odds := func() -> Array:
		var rk: String = keys[st["red_i"]]
		var bk: String = keys[st["blue_i"]]
		var tr: int = PIT_TIERS.get(rk, 2)
		var tb: int = PIT_TIERS.get(bk, 2)
		var diff := tr - tb
		var rm := clampf(2.0 - diff * 0.4, 1.5, 4.0)
		var bm := clampf(2.0 + diff * 0.4, 1.5, 4.0)
		return [snappedf(rm, 0.5), snappedf(bm, 0.5)]

	var refresh_match := func() -> void:
		var ru: Unit = lv.fighters[keys[st["red_i"]]]
		var bu: Unit = lv.fighters[keys[st["blue_i"]]]
		var od: Array = calc_odds.call()
		match_lbl.text = "[RED] %s   VS   [BLUE] %s" % [ru.display_name, bu.display_name]
		var picked_name := ru.display_name if st["corner"] == "red" else bu.display_name
		var picked_m: float = od[0] if st["corner"] == "red" else od[1]
		odds_lbl.text = "Odds: Red %.1fx | Blue %.1fx  —  Backed: %s (%.1fx)" % [od[0], od[1], picked_name, picked_m]

	red_btn.pressed.connect(func():
		UITheme.play("pick")
		st["corner"] = "red"
		refresh_match.call())
	blue_btn.pressed.connect(func():
		UITheme.play("pick")
		st["corner"] = "blue"
		refresh_match.call())
	swap_btn.pressed.connect(func():
		UITheme.play("pick")
		var i0 := randi() % keys.size()
		var i1 := (i0 + 1 + randi() % (keys.size() - 1)) % keys.size()
		st["red_i"] = i0
		st["blue_i"] = i1
		refresh_match.call())

	refresh_match.call()

	var msg := UITheme.lbl("Watch two Rat Club pros brawl in the pit, or challenge the 4-round Gauntlet yourself!", 15, "note")
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size.x = 580
	vb.add_child(msg)

	var go := { "mode": "" }
	var act_row := HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 12)
	vb.add_child(act_row)
	var watch_btn := UITheme.button("Start Pit Fight (Bet Chips!)", 17.0)
	var brawl_btn := UITheme.button("Fight Club Rematch (+75 Chips)", 17.0)
	act_row.add_child(watch_btn)
	act_row.add_child(brawl_btn)

	watch_btn.pressed.connect(func():
		var bet: int = st["bet"]
		if not _can_bet(lv, bet, msg):
			return
		Game.add_chips(-bet)
		go["mode"] = "pit"
		st["closed"] = true)

	brawl_btn.pressed.connect(func():
		go["mode"] = "rematch"
		st["closed"] = true)

	await _wait_modal(lv, st)
	if not is_instance_valid(lv) or go["mode"] == "":
		return
	if go["mode"] == "rematch":
		await _play_rematch_gauntlet(lv)
		return

	var od: Array = calc_odds.call()
	var picked_corner: String = st["corner"]
	var mult: float = od[0] if picked_corner == "red" else od[1]
	await _run_pit_match(lv, keys[st["red_i"]], keys[st["blue_i"]], picked_corner, int(st["bet"]), mult)


static func _run_pit_match(lv: Node, red_k: String, blue_k: String, pick_corner: String, bet: int, mult: float) -> void:
	lv.busy = true
	lv.fighters_busy = true
	lv.freeze_all(true)
	var rc := Vector3(200.0, -3.6 + 0.5, -31.0)
	var ru: Unit = lv.fighters[red_k]
	var bu: Unit = lv.fighters[blue_k]

	await lv.fade_out(0.35)
	lv.unknock(ru); lv.unknock(bu)
	var r_spot := rc + Vector3(-1.8, 0.05, 0)
	var b_spot := rc + Vector3(1.8, 0.05, 0)
	ru.global_position = r_spot
	bu.global_position = b_spot
	ru.visible = true; bu.visible = true
	var old_focus = lv.focus_override
	var old_zoom: float = lv.zoom
	lv.focus_override = rc
	lv.zoom = 8.5
	lv.set_meta("fc_cheer", true)
	await lv.wait(0.2)
	lv.fade_in(0.35)

	var layer := CanvasLayer.new()
	layer.layer = 14
	lv.add_child(layer)
	var bar := PanelContainer.new()
	bar.anchor_left = 0.14; bar.anchor_right = 0.86; bar.anchor_top = 0.78; bar.anchor_bottom = 0.95
	bar.add_theme_stylebox_override("panel", UITheme.panel(0.92))
	layer.add_child(bar)
	var vb := VBoxContainer.new()
	bar.add_child(vb)
	var title_l := UITheme.lbl("[RED] %s  vs  [BLUE] %s" % [ru.display_name, bu.display_name], 18, "accent", UITheme.head_font())
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title_l)
	var hp_l := UITheme.lbl("", 17, "text", UITheme.row_font())
	hp_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(hp_l)

	var rhp: int = 60 + int(PIT_TIERS.get(red_k, 2)) * 20
	var bhp: int = 60 + int(PIT_TIERS.get(blue_k, 2)) * 20
	var rmax: int = rhp
	var bmax: int = bhp
	hp_l.text = "%s: %d HP   |   %s: %d HP" % [ru.display_name, rhp, bu.display_name, bhp]
	lv.play_sound("sfx_bell", -2.0)
	await lv.wait(0.6)

	while rhp > 0 and bhp > 0 and is_instance_valid(lv):
		# Red strikes Blue
		var dmg_r: int = randi_range(12, 24) + int(PIT_TIERS.get(red_k, 2)) * 3
		lv.hop(ru, 0.35)
		await lv.wait(0.18)
		lv.play_sound("sfx_punch" if dmg_r < 24 else "sfx_tiger_roar", -3.0)
		bhp = maxi(0, bhp - dmg_r)
		lv.char_label(bu, "-%d" % dmg_r, 0.9, 1.8, Color("#ff6e6e"))
		lv.shake = 0.18
		hp_l.text = "%s: %d/%d   |   %s: %d/%d" % [ru.display_name, rhp, rmax, bu.display_name, bhp, bmax]
		if bhp <= 0:
			break
		await lv.wait(0.45)

		# Blue strikes Red
		var dmg_b: int = randi_range(12, 24) + int(PIT_TIERS.get(blue_k, 2)) * 3
		lv.hop(bu, 0.35)
		await lv.wait(0.18)
		lv.play_sound("sfx_punch" if dmg_b < 24 else "sfx_rat_squeak", -3.0)
		rhp = maxi(0, rhp - dmg_b)
		lv.char_label(ru, "-%d" % dmg_b, 0.9, 1.8, Color("#ff6e6e"))
		lv.shake = 0.18
		hp_l.text = "%s: %d/%d   |   %s: %d/%d" % [ru.display_name, rhp, rmax, bu.display_name, bhp, bmax]
		await lv.wait(0.45)

	var win_corner := "red" if rhp > 0 else "blue"
	var winner_u := ru if win_corner == "red" else bu
	var loser_u := bu if win_corner == "red" else ru
	lv.knock(loser_u)
	lv.hop(winner_u, 0.5)
	if win_corner == pick_corner:
		var pay := int(round(bet * mult))
		Game.add_chips(pay)
		lv.play_sound("sting_quest", -2.0)
		title_l.text = "%s WINS THE PIT FIGHT! YOU WON %d CHIPS!" % [winner_u.display_name.to_upper(), pay]
		lv.show_toast("Pit win! +%d chips." % pay, 3.0)
	else:
		lv.play_sound("ui_back", -4.0)
		title_l.text = "%s WINS! Better luck next bout." % winner_u.display_name.to_upper()
		lv.show_toast("%s won (-%d chips)." % [winner_u.display_name, bet], 2.5)
	_check_chips_and_broke(lv, bet)
	await lv.wait(1.8)

	await lv.fade_out(0.35)
	if is_instance_valid(layer):
		layer.queue_free()
	lv.unknock(ru); lv.unknock(bu)
	ru.global_position = ru.get_meta("home") + Vector3(0, 0.05, 0)
	bu.global_position = bu.get_meta("home") + Vector3(0, 0.05, 0)
	lv.focus_override = old_focus
	lv.zoom = old_zoom
	lv.set_meta("fc_cheer", false)
	lv.fighters_busy = false
	lv.fade_in(0.35)
	lv.interact_cooldown = 0.35
	lv.freeze_all(false)
	lv.busy = false


static func _play_rematch_gauntlet(lv: Node) -> void:
	await lv._fight_club(true)
