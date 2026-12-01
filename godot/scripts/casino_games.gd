extends Control
class_name CasinoGames

# The Rat Hawk Casino games (Asar 11/29, casino steps 3 + 4): one full-screen table per game, played with chips.
#   await CasinoGames.play(level, "squeakjack")   (also "baccarat", "roulette", "slots", "wheel", "race")
# Every game shares the frame: wood + gold rim, felt in the game's color, a neon title, the dealer's portrait and
# quip, your chips top-right (counts up/down), a chip rack to build your bet, the game's buttons, and a big
# win/lose banner with confetti. Cards, wheels, reels and racers are all drawn here in code (no art needed).
# Esc leaves (not mid-round). Payouts return your bet plus the win; the bet is taken when the round starts.
# All dealer lines and racer names are # DRAFT.

signal closed

const W := 1120.0
const H := 660.0
const STAGE := Rect2(40, 118, 1040, 384)    # where each game draws (inside the felt)
const GOLD := Color("#f2c14e")
const GOLD_D := Color("#8a6420")
const INK := Color("#fff4d6")
const RED := Color("#d8332f")
const BLK := Color("#1d1b22")
const CHIP_VALUES := [5, 10, 25, 50, 100]
const CHIP_COLORS := { 5: Color("#d8332f"), 10: Color("#2f6fd8"), 25: Color("#2fa65a"), 50: Color("#e08a1e"), 100: Color("#22222a") }
# the bet rack grows with your stack (Batch 4, 11/30): richer rats get bigger chips
const CHIP_TIERS := [[0, [5, 10, 25, 50, 100]], [500, [10, 50, 100, 250, 500]], [5000, [100, 500, 1000, 2500, 5000]],
	[50000, [1000, 5000, 10000, 25000, 50000]]]
const TIER_COLORS := [Color("#d8332f"), Color("#2f6fd8"), Color("#2fa65a"), Color("#e08a1e"), Color("#22222a")]

const GAMES := {
	"squeakjack": { "title": "SQUEAKJACK", "felt": Color("#1d6b45"), "dealer": "casino_staff_dealer", "who": "Rat (Dealer)",
		"hi": "Twenty-one wins. Twenty-two is a cry for help.", "rules": "Beat the dealer without going over 21. Squeakjack pays 3 to 2. Split pairs up to 4 times; double after splits." },
	"baccarat": { "title": "BRIE-CARAT", "felt": Color("#6b1d2c"), "dealer": "casino_staff_croupier", "who": "Rat (Croupier)",
		"hi": "Pick a side. Closest to nine wins. Nobody knows why.", "rules": "Bet Player (1:1), Banker (1:1, 5% squeak tax) or Tie (8:1). Closest to 9 wins." },
	"roulette": { "title": "RAT-OULETTE", "felt": Color("#183f6b"), "dealer": "casino_staff_croupier", "who": "Rat (Croupier)",
		"hi": "Round and round the cheese goes. Where it stops, nobody knows.", "rules": "Pick a bet, then spin. Colors / odd-even / halves pay 1:1, dozens 2:1, a single number 35:1." },
	"slots": { "title": "CHEDDAR SLOTS", "felt": Color("#4a1d6b"), "dealer": "casino_staff_lost_it_all", "who": "Rat (Lost It All)",
		"hi": "Pull the lever, my guy. The machine can smell fear.", "rules": "Three of a kind on the middle line pays big. Any two midtocy pays 2x. Three Dulbmeethus = JACKPOT." },
	"wheel": { "title": "CHEESE WHEEL OF FORTUNE", "felt": Color("#6b4a12"), "dealer": "casino_staff_wheel_host", "who": "Rat (Wheel Host)",
		"hi": "Spin the Cheese Wheel! Every wedge a winner! (Except the moldy ones.)", "rules": "Spin and win your bet times the wedge. Moldy wedges lose. The golden wedge pays 25x." },
	"race": { "title": "RAT RACE", "felt": Color("#2b5a1d"), "dealer": "casino_staff_high_roller", "who": "Rat (High Roller)",
		"hi": "Six racers. One winner. Zero refunds.", "rules": "Pick a racer and bet. Longer odds pay more. Photo finishes are final." },
}
const QUIPS_WIN := ["Ugh. Fine. Take it.", "The house remembers this.", "Beginner's luck. Statistically.", "Don't get used to it.", "Somebody check his sleeves."]   # DRAFT
const QUIPS_LOSE := ["The house thanks you.", "Tragic. Anyway.", "Your chips are in a better place now.", "Again? Again.", "Bold strategy."]   # DRAFT
const QUIPS_PUSH := ["A tie. Nobody's happy.", "Push. Keep your chips."]   # DRAFT

var lv: Node
var game := "squeakjack"
var bet := 10
var round_on := false       # mid-round: no leaving, no bet changes
var _opened_at := 0
var _font: Font
var _num_font: Font
var t := 0.0
var shown_chips := 0.0     # the chip counter counts toward Game.chips

var root: Control
var stage: Control          # the game's drawing area (draw.connect(_draw_stage))
var title_lbl: Label
var quip_lbl: Label
var chips_lbl: Label
var bet_lbl: Label
var info_lbl: Label         # one line above the buttons (totals, picks, odds)
var actions: HBoxContainer  # the game's buttons
var rack: HBoxContainer     # the chip buttons
var banner: Label
var banner_sub: Label
var banner_t := 0.0
var confetti: CPUParticles2D

# ---- game state
var cards: Array = []       # drawn cards: { c, p, tgt, up, f }  (c = { r: 1..13, s: 0..3 })
var shoe: Array = []
var hands := { "p": [], "d": [] }
var bac_side := "player"
var rou_bet := "red"        # red black odd even low high d1 d2 d3, or "n<number>"
var rou_wheel := 0.0        # wheel angle
var rou_ball := 0.0         # ball angle (relative to the wheel)
var rou_ball_r := 1.0       # 1 = on the rim, 0 = in a pocket
var rou_result := -1
var rou_spin := false
var rou_buttons := {}
var slot_off := [0.0, 0.0, 0.0]   # reel scroll, in cells
var slot_res := [0, 0, 0]
var slot_spinning := false
var slot_lever := 0.0
var wheel_ang := 0.0
var wheel_res := -1
var race_pick := 0
var race_x := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var race_on := false
var race_winner := -1
var race_buttons: Array = []
var race_lead := -1
var flash := 0.0            # a white flash on big wins
var bolt_t := 0.0           # (Ebain 11/30) triple-Dulbmeethus jackpot: purple-blue lightning for this long

# Rat-oulette: European wheel order, and the reds
const ROU_ORDER := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const ROU_RED := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
# Cheddar Slots: symbols [name, weight, 3-of-a-kind pays x bet]
const SLOT_SYMS := [["MIDTOCY", 30, 5], ["DULBERS", 22, 8], ["METOCY", 18, 10], ["XYLO", 12, 15], ["MATTIAS", 7, 40], ["DULBMEETHUS", 3, 100]]   # faces: Ebain 11/30 (were cherry / bell / 7)
const SLOT_ART := {
	"MIDTOCY": "res://assets/items/midtocy.png",
	"METOCY": "res://assets/items/metocy.png",
	"DULBMEETHUS": "res://assets/items/dulbmeethus_slot.png",
	"DULBERS": "res://assets/items/dulbers_slot.png",
	"XYLO": "res://assets/items/xylo_slot.png",
	"MATTIAS": "res://assets/items/mattias_slot.png",
}
var slot_tex := {}
# Cheese Wheel: 16 wedges (0 = moldy, lose)
const WHEEL_VALUES := [2, 0, 1, 3, 0, 1, 5, 2, 0, 1, 10, 2, 0, 3, 1, 25]
# Rat Race: [name, art, odds]   (names are the racers' species: # DRAFT)
const RACERS := [["Mouse", "casino_race_mouse", 3], ["Gerbil", "casino_race_gerbil", 4], ["Shrew", "casino_race_shrew", 5],
	["Jerboa", "casino_race_jerboa", 6], ["Chinchilla", "casino_race_chinchilla", 8], ["Guinea Pig", "casino_race_guinea_pig", 10]]
const RACER_COLORS := [Color("#e8483c"), Color("#f08a24"), Color("#f2d33a"), Color("#3cc25a"), Color("#3c8ee8"), Color("#e85ac8")]
var racer_tex: Array = []

static func play(level: Node, id: String) -> void:
	level.busy = true
	level.freeze_all(true)
	level.dialogue.hide_box()
	if Game.chips <= 0 and not level.shots_mode:
		level.show_toast("You need chips to play. The Cage sells them (1 gold = 1 chip).", 2.8)   # DRAFT
		await level.wait(0.3)
		level.freeze_all(false)
		level.busy = false
		return
	var ui := CasinoGames.new()
	ui.lv = level
	ui.game = id
	level.hud.add_child(ui)
	ui._build()
	if level.shots_mode:
		await ui._auto()
	else:
		await ui.closed
	level.freeze_all(false)
	level.busy = false

# ======================================================================== the frame
func _build() -> void:
	_opened_at = Engine.get_process_frames()
	MenuUI.stack.append(self)
	UITheme.play("open")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cz := FontVariation.new()
	cz.base_font = load("res://assets/fonts/Cinzel.ttf")
	cz.variation_embolden = 0.7
	_font = cz
	_num_font = ThemeDB.fallback_font
	var g: Dictionary = GAMES[game]
	bet = clampi(10, 1, maxi(1, Game.chips))
	shown_chips = Game.chips
	for r in RACERS:
		var p := "res://assets/portraits/%s.png" % r[1]
		if not ResourceLoader.exists(p):
			p = "res://assets/characters/%s.png" % r[1]
		racer_tex.append(load(p) if ResourceLoader.exists(p) else null)
	slot_tex.clear()
	for sym_name in SLOT_ART:
		var sp: String = SLOT_ART[sym_name]
		slot_tex[sym_name] = load(sp) if ResourceLoader.exists(sp) else null
	var blur := ColorRect.new()
	blur.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = InventoryUI.BLUR_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	blur.material = mat
	add_child(blur)
	root = Control.new()
	root.anchor_left = 0.5; root.anchor_right = 0.5; root.anchor_top = 0.5; root.anchor_bottom = 0.5
	root.offset_left = -W / 2; root.offset_right = W / 2; root.offset_top = -H / 2; root.offset_bottom = H / 2
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.pivot_offset = Vector2(W, H) * 0.5
	add_child(root)
	# the table: wood rim, gold piping, felt with a soft spotlight, marquee bulbs around the edge
	var table := Control.new()
	table.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	table.mouse_filter = Control.MOUSE_FILTER_IGNORE
	table.draw.connect(_draw_table.bind(table))
	root.add_child(table)
	# header: dealer portrait + name + quip (left), neon title (middle), chips (right)
	var pt := TextureRect.new()
	var pp := "res://assets/portraits/%s.png" % g["dealer"]
	if ResourceLoader.exists(pp):
		pt.texture = load(pp)
	pt.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pt.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pt.position = Vector2(34, 22); pt.size = Vector2(76, 76)
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pt)
	var who := _lbl(g["who"], 15, GOLD, _font, 5)
	who.position = Vector2(118, 26); who.size = Vector2(300, 22)
	root.add_child(who)
	quip_lbl = _lbl(g["hi"], 15, INK, null, 5)   # DRAFT
	quip_lbl.position = Vector2(118, 46); quip_lbl.size = Vector2(250, 56)
	quip_lbl.clip_text = false
	quip_lbl.custom_minimum_size = Vector2(250, 0)
	quip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(quip_lbl)
	title_lbl = _lbl(g["title"], 40 if g["title"].length() < 14 else 32, Color("#fff1c9"), _font, 0)
	title_lbl.position = Vector2(370, 30); title_lbl.size = Vector2(W - 740, 60)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_color_override("font_outline_color", Color(1.0, 0.35, 0.75, 0.85))
	title_lbl.add_theme_constant_override("outline_size", 14)
	title_lbl.add_theme_color_override("font_shadow_color", Color(1.0, 0.2, 0.6, 0.55))
	title_lbl.add_theme_constant_override("shadow_outline_size", 26)
	title_lbl.add_theme_constant_override("shadow_offset_x", 0)
	title_lbl.add_theme_constant_override("shadow_offset_y", 0)
	root.add_child(title_lbl)
	var pill := Panel.new()
	pill.position = Vector2(W - 270, 34); pill.size = Vector2(230, 50)
	pill.add_theme_stylebox_override("panel", _box(Color(0, 0, 0, 0.55), GOLD, 2, 25))
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pill)
	var pchip := Control.new()
	pchip.position = Vector2(W - 255, 43); pchip.size = Vector2(32, 32)
	pchip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pchip.draw.connect(func(): _draw_chip(pchip, Vector2(16, 16), 15.0, GOLD, ""))
	root.add_child(pchip)
	chips_lbl = _lbl("", 24, GOLD, _font, 5)
	chips_lbl.position = Vector2(W - 215, 42); chips_lbl.size = Vector2(170, 34)
	chips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(chips_lbl)
	# the game's stage
	stage = Control.new()
	stage.position = STAGE.position; stage.size = STAGE.size
	stage.mouse_filter = Control.MOUSE_FILTER_PASS
	stage.clip_contents = true
	stage.draw.connect(_draw_stage)
	root.add_child(stage)
	# bottom bar: info line, chip rack + bet, game buttons, leave
	info_lbl = _lbl(g["rules"], 16, Color(1, 1, 1, 0.82), null, 5)
	info_lbl.position = Vector2(40, 508); info_lbl.size = Vector2(W - 80, 24)
	info_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(info_lbl)
	var rack_lbl := _lbl("BET", 15, GOLD, _font, 4)
	rack_lbl.position = Vector2(46, 556); rack_lbl.size = Vector2(60, 24)
	root.add_child(rack_lbl)
	rack = HBoxContainer.new()
	rack.position = Vector2(96, 540); rack.size = Vector2(330, 60)
	rack.add_theme_constant_override("separation", 6)
	root.add_child(rack)
	_build_rack()
	bet_lbl = _lbl("", 22, INK, _font, 5)
	bet_lbl.position = Vector2(46, 600); bet_lbl.size = Vector2(380, 30)
	root.add_child(bet_lbl)
	actions = HBoxContainer.new()
	actions.position = Vector2(450, 548); actions.size = Vector2(500, 64)
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	root.add_child(actions)
	var leave := _btn("LEAVE", Color("#3a2a2a"), 15)
	leave.position = Vector2(W - 150, 556); leave.size = Vector2(110, 48)
	leave.pressed.connect(func(): if not round_on: close())
	root.add_child(leave)
	# win banner + confetti
	banner = _lbl("", 64, GOLD, _font, 0)
	banner.position = Vector2(0, 230); banner.size = Vector2(W, 90)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.pivot_offset = Vector2(W / 2, 45)
	banner.add_theme_color_override("font_outline_color", Color(0.25, 0.1, 0, 1))
	banner.add_theme_constant_override("outline_size", 18)
	banner.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	banner.add_theme_constant_override("shadow_offset_y", 6)
	banner.modulate.a = 0.0
	root.add_child(banner)
	banner_sub = _lbl("", 22, INK, null, 6)
	banner_sub.position = Vector2(0, 318); banner_sub.size = Vector2(W, 34)
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub.modulate.a = 0.0
	root.add_child(banner_sub)
	confetti = CPUParticles2D.new()
	confetti.position = Vector2(W / 2, 120)
	confetti.emitting = false
	confetti.one_shot = true
	confetti.amount = 140
	confetti.lifetime = 2.4
	confetti.explosiveness = 0.95
	confetti.direction = Vector2(0, -1)
	confetti.spread = 80.0
	confetti.initial_velocity_min = 260.0
	confetti.initial_velocity_max = 560.0
	confetti.gravity = Vector2(0, 520)
	confetti.angular_velocity_min = -400.0
	confetti.angular_velocity_max = 400.0
	confetti.scale_amount_min = 5.0
	confetti.scale_amount_max = 9.0
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
	grad.colors = PackedColorArray([GOLD, Color("#ff5aa0"), Color("#5ad2ff"), Color("#7dff6a")])
	confetti.color_initial_ramp = grad
	root.add_child(confetti)
	_setup_game()
	_refresh()
	UITheme.pop_in(root)

func _setup_game() -> void:
	for c in actions.get_children():
		c.queue_free()
	match game:
		"squeakjack":
			_add_action("DEAL", Color("#c0392b"), _sj_deal, "deal")
			_add_action("HIT", Color("#2f6fd8"), _sj_hit, "hit")
			_add_action("STAND", Color("#2fa65a"), _sj_stand, "stand")
			_add_action("DOUBLE", Color("#e08a1e"), _sj_double, "double")
			_add_action("SPLIT", Color("#8a3ad8"), _sj_split, "split")
		"baccarat":
			_add_action("PLAYER", Color("#2f6fd8"), func(): _bac_pick("player"), "player")
			_add_action("BANKER", Color("#c0392b"), func(): _bac_pick("banker"), "banker")
			_add_action("TIE", Color("#2fa65a"), func(): _bac_pick("tie"), "tie")
			_add_action("DEAL", Color("#b8862a"), _bac_deal, "deal")
		"roulette":
			_rou_board()
			_add_action("SPIN", Color("#c0392b"), _rou_spin, "spin")
		"slots":
			_add_action("SPIN", Color("#c0392b"), _slot_spin, "spin")
		"wheel":
			_add_action("SPIN THE WHEEL", Color("#c0392b"), _wheel_spin, "spin")
		"race":
			_race_board()
			_add_action("START RACE", Color("#c0392b"), _race_start, "start")

func _add_action(text: String, col: Color, fn: Callable, key: String) -> void:
	var b := _btn(text, col, 17)
	b.custom_minimum_size = Vector2(maxf(104.0, text.length() * 13.0 + 30.0), 52)
	b.set_meta("key", key)
	b.pressed.connect(func(): UITheme.squash(b); fn.call())
	actions.add_child(b)

func _action(key: String) -> Button:
	for b in actions.get_children():
		if b.get_meta("key", "") == key and not b.is_queued_for_deletion():
			return b
	return null

func _show_actions(keys: Array) -> void:
	for b in actions.get_children():
		b.visible = b.get_meta("key", "") in keys

func _refresh() -> void:
	bet = clampi(bet, 0, Game.chips) if not round_on else bet
	if not round_on and _chip_tier() != _rack_tier:
		_build_rack()
	bet_lbl.text = "Bet: %d chips" % bet + ("  (ALL IN)" if bet > 0 and bet == Game.chips and not round_on else "")
	for b in rack.get_children():
		if b is Button:
			b.disabled = round_on
		else:
			for bb in b.get_children():
				bb.disabled = round_on
	match game:
		"squeakjack":
			if round_on:
				_show_actions(["hit", "stand"] + (["double"] if _sj_can_double() else []) + (["split"] if _sj_can_split() else []))
			else:
				_show_actions(["deal"])
		"baccarat":
			for k in ["player", "banker", "tie"]:
				var b := _action(k)
				if b:
					b.modulate = Color(1, 1, 1) if bac_side == k else Color(0.55, 0.55, 0.6)
					b.text = k.to_upper()
			_show_actions([] if round_on else ["player", "banker", "tie", "deal"])
		"roulette":
			_show_actions([] if round_on else ["spin"])
			for k in rou_buttons:
				(rou_buttons[k] as Button).modulate = Color(1.25, 1.2, 0.8) if k == rou_bet else Color(1, 1, 1, 0.85)
				(rou_buttons[k] as Button).disabled = round_on
			info_lbl.text = "Your bet: %s  ·  pays %s" % [_rou_name(rou_bet), _rou_pays_text(rou_bet)]
		"slots", "wheel":
			_show_actions([] if round_on else ["spin"])
		"race":
			_show_actions([] if round_on else ["start"])
			for i in race_buttons.size():
				var rb: Button = race_buttons[i]
				rb.modulate = Color(1.2, 1.15, 0.85) if i == race_pick else Color(0.7, 0.7, 0.75)
				rb.disabled = round_on
			info_lbl.text = "Your racer: %s  ·  pays %d to 1" % [RACERS[race_pick][0], RACERS[race_pick][2]]
	for b in actions.get_children():
		if b.get_meta("key", "") in ["deal", "spin", "start"]:
			b.disabled = bet <= 0
	stage.queue_redraw()

func _process(delta: float) -> void:
	t += delta
	shown_chips = move_toward(shown_chips, float(Game.chips), maxf(30.0, absf(Game.chips - shown_chips) * 4.0) * delta)
	if chips_lbl:
		chips_lbl.text = "%d chips" % int(round(shown_chips))
	if title_lbl:   # neon flicker
		var fl := 1.0 if fmod(t, 6.3) > 0.18 or fmod(t * 31.0, 1.0) > 0.5 else 0.55
		title_lbl.modulate = Color(fl, fl, fl)
	if banner_t > 0.0:
		banner_t -= delta
		var a := clampf(banner_t / 0.5, 0.0, 1.0)
		banner.modulate.a = a
		banner_sub.modulate.a = a
		banner.scale = Vector2.ONE * (1.0 + 0.06 * sin(t * 6.0))
	flash = maxf(0.0, flash - delta * 2.5)
	bolt_t = maxf(0.0, bolt_t - delta)
	for c in cards:
		c["p"] = (c["p"] as Vector2).lerp(c["tgt"], 1.0 - exp(-14.0 * delta))
		c["f"] = move_toward(c["f"], 1.0 if c["up"] else 0.0, delta * 4.0)
	if game == "roulette" and not rou_spin:
		rou_wheel += delta * 0.25
	if game == "slots":
		slot_lever = move_toward(slot_lever, 0.0, delta * 2.5)
	if game == "race" and race_on:
		_race_commentary()
	stage.queue_redraw()
	(root.get_child(0) as Control).queue_redraw()

# ======================================================================== shared helpers
func _take_bet(amount: int) -> bool:
	if amount <= 0 or Game.chips < amount:
		_say("Chips, my guy. You need %d." % amount)   # DRAFT
		return false
	Game.add_chips(-amount)
	UITheme.play("pick", 0.8)
	return true

func _pay(amount: int, total_bet: int, line := "") -> void:
	# amount = what goes back to the player (0 = lost the bet, total_bet = push)
	if amount > 0:
		Game.add_chips(amount)
	var net := amount - total_bet
	if net > 0:
		_banner("YOU WIN!", "+%d chips" % net, GOLD)
		confetti.restart()
		confetti.emitting = true
		if net >= total_bet * 5:
			flash = 1.0
			_banner("BIG WIN!!", "+%d chips" % net, Color("#ffe066"))
		_say(line if line != "" else QUIPS_WIN.pick_random())
		UITheme.play("open", 1.3)
	elif net == 0:
		_banner("PUSH", "Your %d chips come back" % total_bet, INK)
		_say(line if line != "" else QUIPS_PUSH.pick_random())
		UITheme.play("page")
	else:
		_banner("HOUSE WINS", "-%d chips" % (total_bet - amount), Color("#ff7a6a"))
		_say(line if line != "" else QUIPS_LOSE.pick_random())
		UITheme.play("back", 0.7)
	round_on = false
	bet = mini(bet, Game.chips)
	if Game.chips <= 0:
		_say("You're out of chips. The Cage is right there. Just saying.")   # DRAFT
		if total_bet > 0 and not lv.shots_mode:
			Game.achieve("broke_ahh_jit")   # Ebain: lost all your chips
	_refresh()

func _banner(big: String, small: String, col: Color) -> void:
	banner.text = big
	banner.add_theme_color_override("font_color", col)
	banner_sub.text = small
	banner_t = 2.6
	banner.scale = Vector2.ONE * 0.4
	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2.ONE * 1.08, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.12)

func _say(line: String) -> void:
	quip_lbl.text = line
	quip_lbl.modulate.a = 0.0
	create_tween().tween_property(quip_lbl, "modulate:a", 1.0, 0.25)

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _input(ev: InputEvent) -> void:
	if MenuUI.stack.is_empty() or MenuUI.stack.back() != self:
		return
	if Engine.get_process_frames() - _opened_at < 2:
		return
	if not ev.is_pressed() or ev.is_echo() or ev is InputEventMouse:
		return
	if ev.is_action_pressed("pause") or ev.is_action_pressed("ui_cancel") or (ev is InputEventJoypadButton and ev.button_index == JOY_BUTTON_B):
		if not round_on:
			close()
		get_viewport().set_input_as_handled()
	elif ev.is_action_pressed("interact"):   # E = the main button (deal / spin / start / stand)
		for k in ["deal", "spin", "start", "stand"]:
			var b := _action(k)
			if b and b.visible and not b.disabled:
				b.pressed.emit()
				break
		get_viewport().set_input_as_handled()

func close() -> void:
	if not is_inside_tree():
		return
	MenuUI.stack.erase(self)
	UITheme.play("back")
	closed.emit()
	queue_free()

func _exit_tree() -> void:
	MenuUI.stack.erase(self)

func _lbl(text: String, size: int, color: Color, font: Font, outline: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _box(bg: Color, border: Color, w: int, radius: int, shadow := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = true
	if shadow:
		sb.shadow_color = Color(0, 0, 0, 0.55); sb.shadow_size = 8; sb.shadow_offset = Vector2(0, 4)
	return sb

func _btn(text: String, col: Color, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	b.add_theme_constant_override("outline_size", 4)
	var n := _box(col.darkened(0.15), GOLD, 2, 12, true)
	n.border_width_bottom = 5
	n.border_color = col.darkened(0.55)
	n.content_margin_left = 14; n.content_margin_right = 14
	var hv := n.duplicate() as StyleBoxFlat
	hv.bg_color = col.lightened(0.12)
	hv.border_color = GOLD
	var pr := n.duplicate() as StyleBoxFlat
	pr.bg_color = col.darkened(0.3)
	pr.border_width_bottom = 2
	pr.content_margin_top = 3
	var ds := n.duplicate() as StyleBoxFlat
	ds.bg_color = Color(0.2, 0.2, 0.22, 0.8)
	ds.border_color = Color(0, 0, 0, 0.5)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", pr)
	b.add_theme_stylebox_override("disabled", ds)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_entered.connect(func(): if not b.disabled: UITheme.play("move"); UITheme.bounce(b, 0.04))
	return b

var _rack_tier := -1
func _chip_tier() -> int:
	var ti := 0
	for i in CHIP_TIERS.size():
		if Game.chips >= int(CHIP_TIERS[i][0]):
			ti = i
	return ti

func _build_rack() -> void:
	for c in rack.get_children():
		rack.remove_child(c)
		c.queue_free()
	_rack_tier = _chip_tier()
	var vals: Array = CHIP_TIERS[_rack_tier][1]
	for v in vals:
		rack.add_child(_chip_button(v))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	rack.add_child(col)
	var allin := _btn("ALL IN", Color("#8a1d1d"), 12)
	allin.custom_minimum_size = Vector2(62, 22)
	allin.set_meta("allin", true)
	allin.pressed.connect(func():
		if round_on:
			return
		bet = Game.chips
		UITheme.play("open", 0.8)
		_say(["ALL of it?! Respect.", "Big Back energy. Every chip's on it.", "Pushing it all in. The rats are WATCHING."].pick_random())   # DRAFT
		_refresh())
	col.add_child(allin)
	var clr := _btn("CLEAR", Color("#5a4a3a"), 12)
	clr.custom_minimum_size = Vector2(62, 22)
	clr.pressed.connect(func(): if not round_on: bet = 0; _refresh(); UITheme.play("back"))
	col.add_child(clr)

func _chip_col(v: int) -> Color:
	var vals: Array = CHIP_TIERS[maxi(_rack_tier, 0)][1]
	var i := vals.find(v)
	if i == -1:
		return CHIP_COLORS.get(v, Color("#22222a"))
	return TIER_COLORS[i]

func _chip_text(v: int) -> String:
	return "%dK" % (v / 1000) if v >= 1000 and v % 1000 == 0 else ("%.1fK" % (v / 1000.0) if v >= 1000 else str(v))

func _chip_button(v: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(48, 48)
	b.focus_mode = Control.FOCUS_NONE
	b.flat = true
	b.tooltip_text = "+%d" % v
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.draw.connect(func():
		var hov := b.is_hovered() and not b.disabled
		var c: Color = _chip_col(v)
		if b.disabled:
			c = c.darkened(0.5)
		_draw_chip(b, Vector2(24, 24 - (3.0 if hov else 0.0)), 22.0, c, _chip_text(v)))
	b.mouse_entered.connect(func(): b.queue_redraw(); UITheme.play("move", 1.2))
	b.mouse_exited.connect(b.queue_redraw)
	b.pressed.connect(func():
		if round_on:
			return
		bet = mini(bet + v, Game.chips)
		UITheme.play("pick", 1.0 + maxi(0, (CHIP_TIERS[_rack_tier][1] as Array).find(v)) * 0.08)
		_refresh())
	return b

# a poker chip: rim with 8 notches, inner ring, value in the middle
func _draw_chip(ci: CanvasItem, c: Vector2, r: float, col: Color, text: String) -> void:
	ci.draw_circle(c + Vector2(0, 3), r, Color(0, 0, 0, 0.35))
	ci.draw_circle(c, r, col)
	for i in 8:
		var a := i * TAU / 8.0
		var pts := PackedVector2Array()
		for k in 5:
			var aa := a - 0.17 + k * 0.085
			pts.append(c + Vector2(cos(aa), sin(aa)) * r)
		for k in 5:
			var aa := a + 0.17 - k * 0.085
			pts.append(c + Vector2(cos(aa), sin(aa)) * r * 0.74)
		ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.9))
	ci.draw_circle(c, r * 0.66, col.lightened(0.08))
	ci.draw_arc(c, r * 0.66, 0, TAU, 32, Color(1, 1, 1, 0.75), 1.5, true)
	ci.draw_arc(c, r, 0, TAU, 40, col.darkened(0.4), 1.5, true)
	if text != "":
		var fs := int(r * (0.8 if text.length() < 3 else 0.62))
		var w := _num_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		ci.draw_string_outline(_num_font, c + Vector2(-w / 2, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 3, Color(0, 0, 0, 0.7))
		ci.draw_string(_num_font, c + Vector2(-w / 2, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color.WHITE)

func _text(ci: CanvasItem, p: Vector2, s: String, size: int, col: Color, center := true, font: Font = null, outline := 4) -> void:
	var f := font if font else _num_font
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var at := p - Vector2(w / 2.0 if center else 0.0, -size * 0.35)
	if outline > 0:
		ci.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, Color(0, 0, 0, 0.8))
	ci.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

func _draw_table(ci: Control) -> void:
	var g: Dictionary = GAMES[game]
	var felt: Color = g["felt"]
	var outer := Rect2(Vector2.ZERO, Vector2(W, H))
	ci.draw_style_box(_box(Color("#3a1f0e"), Color("#1c0e05"), 4, 28, true), outer)
	ci.draw_style_box(_box(Color(0, 0, 0, 0), GOLD_D, 3, 24), outer.grow(-9))
	ci.draw_style_box(_box(felt, GOLD, 3, 20), outer.grow(-16))
	# spotlight: soft lighter ellipse in the middle, darker toward the edges
	for i in 10:
		var k := 1.0 - i / 10.0
		var rr := Vector2(W * 0.48, H * 0.42) * k
		var pts := PackedVector2Array()
		for a in 48:
			var an := a * TAU / 48.0
			pts.append(Vector2(W / 2, H * 0.46) + Vector2(cos(an) * rr.x, sin(an) * rr.y))
		ci.draw_colored_polygon(pts, Color(1, 1, 1, 0.022))
	# felt pattern: faint diamonds
	for x in range(40, int(W) - 30, 56):
		for y in range(110, int(H) - 140, 56):
			var p := Vector2(x + (28 if (y / 56) % 2 == 0 else 0), y)
			ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -5), p + Vector2(5, 0), p + Vector2(0, 5), p + Vector2(-5, 0)]), Color(0, 0, 0, 0.07))
	# header + footer bands
	ci.draw_rect(Rect2(16, 16, W - 32, 92), Color(0, 0, 0, 0.32))
	ci.draw_line(Vector2(24, 108), Vector2(W - 24, 108), GOLD, 2.0, true)
	ci.draw_rect(Rect2(16, 530, W - 32, H - 546), Color(0, 0, 0, 0.36))
	ci.draw_line(Vector2(24, 530), Vector2(W - 24, 530), GOLD, 2.0, true)
	# marquee bulbs along the rim (chasing)
	var n := 46
	for i in n:
		var u := float(i) / n
		var p: Vector2
		if u < 0.5:
			p = Vector2(lerpf(40, W - 40, u * 2.0), 8)
		else:
			p = Vector2(lerpf(W - 40, 40, (u - 0.5) * 2.0), H - 8)
		var on := int(t * 8.0 + i) % 3 == 0
		ci.draw_circle(p, 4.0, Color("#fff3b0") if on else Color("#7a5a20"))
		if on:
			ci.draw_circle(p, 8.0, Color(1, 0.9, 0.5, 0.18))
	if flash > 0.0:
		ci.draw_rect(outer, Color(1, 1, 0.85, flash * 0.35))
	if bolt_t > 0.0:   # Dulbmeethus' lightning: jagged bolts top to bottom, new ones every frame, a purple-blue wash
		var a := clampf(bolt_t / 0.4, 0.0, 1.0)
		ci.draw_rect(outer, Color(0.45, 0.3, 1.0, 0.18 * a))
		for b in 3:
			var x := randf_range(80, W - 80)
			var pts := PackedVector2Array([Vector2(x, 0)])
			var y := 0.0
			while y < H:
				y += randf_range(30, 70)
				x += randf_range(-45, 45)
				pts.append(Vector2(x, minf(y, H)))
			var col := Color("#8a6cff") if b % 2 == 0 else Color("#5ce1ff")
			ci.draw_polyline(pts, Color(col, 0.35 * a), 14.0, true)
			ci.draw_polyline(pts, Color(1, 1, 1, 0.9 * a), 3.0, true)

func _draw_stage() -> void:
	match game:
		"squeakjack": _sj_draw()
		"baccarat": _bac_draw()
		"roulette": _rou_draw()
		"slots": _slot_draw()
		"wheel": _wheel_draw()
		"race": _race_draw()

# ======================================================================== cards
const CARD := Vector2(78, 110)
const SHOE_POS := Vector2(960, 20)

func _new_shoe() -> void:
	shoe.clear()
	for d in 4:
		for s in 4:
			for r in range(1, 14):
				shoe.append({ "r": r, "s": s })
	shoe.shuffle()

func _draw_from_shoe() -> Dictionary:
	if shoe.size() < 20:
		_new_shoe()
	return shoe.pop_back()

func _deal_card(hand: String, slot: int, base: Vector2, up := true) -> Dictionary:
	var c := _draw_from_shoe()
	var sp := { "c": c, "p": SHOE_POS, "tgt": base + Vector2(slot * (CARD.x * 0.62), slot * -4.0), "up": up, "f": 0.0 }
	cards.append(sp)
	(hands[hand] as Array).append(sp)
	UITheme.play("move", 1.4)
	await _wait(0.32)
	return sp

func _clear_cards() -> void:
	cards.clear()
	hands = { "p": [], "d": [] }
	sj_hands = []

func _rank_text(r: int) -> String:
	return { 1: "A", 11: "J", 12: "Q", 13: "K" }.get(r, str(r))

func _suit_col(s: int) -> Color:
	return [RED, RED, Color("#c98a10"), BLK][s]

# 4 suits: heart, diamond, cheese (wedge with holes), paw
func _draw_suit(ci: CanvasItem, c: Vector2, sz: float, s: int) -> void:
	var col := _suit_col(s)
	match s:
		0:
			ci.draw_circle(c + Vector2(-sz * 0.26, -sz * 0.12), sz * 0.3, col)
			ci.draw_circle(c + Vector2(sz * 0.26, -sz * 0.12), sz * 0.3, col)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-sz * 0.55, -sz * 0.02), c + Vector2(sz * 0.55, -sz * 0.02), c + Vector2(0, sz * 0.58)]), col)
		1:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -sz * 0.58), c + Vector2(sz * 0.42, 0), c + Vector2(0, sz * 0.58), c + Vector2(-sz * 0.42, 0)]), col)
		2:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-sz * 0.55, sz * 0.38), c + Vector2(sz * 0.55, sz * 0.38), c + Vector2(sz * 0.55, -sz * 0.05), c + Vector2(-sz * 0.4, -sz * 0.45)]), Color("#f2c230"))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-sz * 0.4, -sz * 0.45), c + Vector2(sz * 0.55, -sz * 0.05), c + Vector2(sz * 0.62, -sz * 0.16), c + Vector2(-sz * 0.3, -sz * 0.55)]), Color("#ffe27a"))
			ci.draw_circle(c + Vector2(-sz * 0.12, sz * 0.12), sz * 0.11, col)
			ci.draw_circle(c + Vector2(sz * 0.28, sz * 0.2), sz * 0.08, col)
			ci.draw_circle(c + Vector2(sz * 0.18, -sz * 0.02), sz * 0.06, col)
		3:
			ci.draw_circle(c + Vector2(0, sz * 0.18), sz * 0.3, col)
			for k in 4:
				var a := lerpf(-2.5, -0.64, k / 3.0)
				ci.draw_circle(c + Vector2(cos(a), sin(a)) * sz * 0.42 + Vector2(0, sz * 0.12), sz * 0.13, col)

func _draw_card(ci: CanvasItem, sp: Dictionary, glow := false) -> void:
	var f: float = sp["f"]
	var xs := absf(f * 2.0 - 1.0)
	var p: Vector2 = sp["p"]
	var w := CARD.x * maxf(xs, 0.04)
	var r := Rect2(p + Vector2((CARD.x - w) / 2.0, 0), Vector2(w, CARD.y))
	ci.draw_rect(Rect2(r.position + Vector2(3, 5), r.size), Color(0, 0, 0, 0.3))
	if glow:
		ci.draw_style_box(_box(Color(0, 0, 0, 0), Color(1, 0.85, 0.3, 0.8), 4, 10), r.grow(4))
	if f < 0.5:   # back: red with a gold frame and a cheese in the middle
		ci.draw_style_box(_box(Color("#a8231f"), Color.WHITE, 3, 8), r)
		ci.draw_style_box(_box(Color(0, 0, 0, 0), GOLD, 2, 5), r.grow(-6))
		if xs > 0.3:
			for yy in range(int(r.position.y) + 14, int(r.end.y) - 8, 12):
				ci.draw_line(Vector2(r.position.x + 9, yy), Vector2(r.end.x - 9, yy), Color(1, 1, 1, 0.08), 2.0)
			_draw_suit(ci, r.get_center(), 26.0 * xs, 2)
		return
	ci.draw_style_box(_box(Color("#fbf7ee"), Color("#c9c0aa"), 1, 8), r)
	if xs < 0.3:
		return
	var c: Dictionary = sp["c"]
	var col := _suit_col(c["s"])
	var rt := _rank_text(c["r"])
	var x0 := r.position.x
	_text(ci, Vector2(x0 + 8 * xs, r.position.y + 16), rt, int(20 * xs), col, false, _font, 0)
	_draw_suit(ci, Vector2(x0 + 15 * xs, r.position.y + 38), 15.0 * xs, c["s"])
	_draw_suit(ci, r.get_center() + Vector2(0, 10), 40.0 * xs, c["s"])
	if c["r"] >= 11:   # face cards get a little crown
		var cc := r.get_center() + Vector2(0, -24)
		ci.draw_colored_polygon(PackedVector2Array([cc + Vector2(-14, 6) * xs, cc + Vector2(-14, -6) * xs, cc + Vector2(-7, 0) * xs, cc + Vector2(0, -9) * xs,
			cc + Vector2(7, 0) * xs, cc + Vector2(14, -6) * xs, cc + Vector2(14, 6) * xs]), GOLD)

func _draw_shoe(ci: CanvasItem) -> void:
	var r := Rect2(SHOE_POS + Vector2(-8, -8), CARD + Vector2(26, 16))
	ci.draw_style_box(_box(Color("#2a1608"), GOLD_D, 2, 8, true), r)
	ci.draw_style_box(_box(Color("#a8231f"), Color.WHITE, 2, 6), Rect2(SHOE_POS, CARD))
	_text(ci, SHOE_POS + Vector2(CARD.x / 2, CARD.y + 22), "SHOE", 12, Color(1, 1, 1, 0.6))

# ======================================================================== Squeakjack (blackjack)
# Splits (Asar 11/29): split any pair (same value, so K + 10 counts) up to 4 times (5 hands), double after a split
# is fine. A split hand that makes 21 is just 21, not a Squeakjack. Hands play left to right; the dealer plays once.
const SJ_MAX_SPLITS := 4
const SJ_Y := 232.0          # player cards' top
const SJ_X0 := 236.0         # player hands area (left of it: the betting circle)
const SJ_X1 := 1010.0
var sj_bet := 0              # all the chips on the table this round (every hand)
var sj_hands: Array = []     # { cards: [sp], bet: int, done: bool, res: "" }
var sj_active := 0

func _sj_total(hand: Array, hidden_ok := false) -> int:
	var total := 0
	var aces := 0
	for sp in hand:
		if not sp["up"] and not hidden_ok:
			continue
		var r: int = sp["c"]["r"]
		total += 11 if r == 1 else mini(r, 10)
		aces += 1 if r == 1 else 0
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return total

func _sj_val(sp: Dictionary) -> int:
	return mini(int(sp["c"]["r"]), 10)

func _sj_layout() -> void:
	var n := maxi(1, sj_hands.size())
	var slot := (SJ_X1 - SJ_X0) / n
	for i in sj_hands.size():
		var hc: Array = sj_hands[i]["cards"]
		var k := hc.size()
		var dx := CARD.x * 0.62 if k <= 1 else clampf((slot - 14.0 - CARD.x) / (k - 1), 16.0, CARD.x * 0.62)
		var w := CARD.x + dx * (k - 1)
		var x0 := SJ_X0 + slot * i + (slot - w) / 2.0
		for j in k:
			hc[j]["tgt"] = Vector2(x0 + dx * j, SJ_Y + j * -3.0 - (10.0 if i == sj_active and round_on and sj_hands.size() > 1 else 0.0))

func _sj_hand_center(i: int) -> float:
	var slot := (SJ_X1 - SJ_X0) / maxi(1, sj_hands.size())
	return SJ_X0 + slot * (i + 0.5)

func _sj_give(i: int) -> Dictionary:
	var sp := { "c": _draw_from_shoe(), "p": SHOE_POS, "tgt": SHOE_POS, "up": true, "f": 0.0 }
	cards.append(sp)
	(sj_hands[i]["cards"] as Array).append(sp)
	_sj_layout()
	UITheme.play("move", 1.4)
	await _wait(0.32)
	return sp

func _sj_cur() -> Array:
	return sj_hands[sj_active]["cards"] if sj_active < sj_hands.size() else []

func _sj_deal() -> void:
	if round_on or not _take_bet(bet):
		return
	round_on = true
	sj_bet = bet
	_clear_cards()
	sj_hands = [{ "cards": [], "bet": bet, "done": false, "res": "" }]
	sj_active = 0
	_refresh()
	_show_actions([])
	var db := Vector2(400, 40)
	await _sj_give(0)
	await _deal_card("d", 0, db)
	await _sj_give(0)
	await _deal_card("d", 1, db, false)
	var pt := _sj_total(_sj_cur())
	var dt := _sj_total(hands["d"], true)
	if pt == 21 or dt == 21:
		await _sj_reveal()
		if pt == 21 and dt == 21:
			sj_hands[0]["res"] = "PUSH"
			_pay(sj_bet, sj_bet)
		elif pt == 21:
			sj_hands[0]["res"] = "SQUEAKJACK"
			_pay(sj_bet + int(sj_bet * 1.5), sj_bet, "SQUEAKJACK! ...I hate this job.")   # DRAFT
			_banner("SQUEAKJACK!", "+%d chips" % int(sj_bet * 1.5), GOLD)
		else:
			sj_hands[0]["res"] = "LOSE"
			_pay(0, sj_bet, "Dealer squeakjack. Sorry. Not sorry.")   # DRAFT
		return
	_refresh()

func _sj_can_split() -> bool:
	var hc := _sj_cur()
	return round_on and hc.size() == 2 and _sj_val(hc[0]) == _sj_val(hc[1]) and sj_hands.size() <= SJ_MAX_SPLITS \
		and Game.chips >= int(sj_hands[sj_active]["bet"])

func _sj_can_double() -> bool:
	return round_on and _sj_cur().size() == 2 and Game.chips >= int(sj_hands[sj_active]["bet"])

func _sj_split() -> void:
	if not _sj_can_split():
		return
	var hb: int = sj_hands[sj_active]["bet"]
	if not _take_bet(hb):
		return
	sj_bet += hb
	_show_actions([])
	var moved: Dictionary = (sj_hands[sj_active]["cards"] as Array).pop_back()
	sj_hands.insert(sj_active + 1, { "cards": [moved], "bet": hb, "done": false, "res": "" })
	_sj_layout()
	_say(["Splitting? Bold.", "Two hands. Twice the regret.", "Fine. More cards. More work for me."].pick_random())   # DRAFT
	await _wait(0.3)
	await _sj_give(sj_active)
	await _sj_after_card()

func _sj_hit() -> void:
	if not round_on:
		return
	_show_actions([])
	await _sj_give(sj_active)
	await _sj_after_card()

func _sj_double() -> void:
	if not _sj_can_double():
		return
	var hb: int = sj_hands[sj_active]["bet"]
	if not _take_bet(hb):
		return
	sj_hands[sj_active]["bet"] = hb * 2
	sj_bet += hb
	_show_actions([])
	await _sj_give(sj_active)
	var t2 := _sj_total(_sj_cur())
	sj_hands[sj_active]["res"] = "BUST" if t2 > 21 else ""
	await _sj_next_hand()

# after a card lands on the active hand: bust or 21 ends it, otherwise wait for the player
func _sj_after_card() -> void:
	var pt := _sj_total(_sj_cur())
	if pt > 21:
		sj_hands[sj_active]["res"] = "BUST"
		if sj_hands.size() == 1:
			_say("Bust! Twenty-%d. Ambitious." % (pt - 20))   # DRAFT
		await _wait(0.35)
		await _sj_next_hand()
	elif pt == 21:
		await _wait(0.2)
		await _sj_next_hand()
	else:
		_refresh()

func _sj_stand() -> void:
	if not round_on:
		return
	_show_actions([])
	await _sj_next_hand()

# the active hand is finished: move to the next one (it gets its second card), or let the dealer play
func _sj_next_hand() -> void:
	sj_hands[sj_active]["done"] = true
	sj_active += 1
	if sj_active < sj_hands.size():
		_sj_layout()
		UITheme.play("page", 1.3)
		if _sj_cur().size() < 2:
			await _sj_give(sj_active)
		await _sj_after_card()
		return
	sj_active = sj_hands.size()
	_sj_layout()
	await _sj_dealer()

func _sj_reveal() -> void:
	for sp in hands["d"]:
		sp["up"] = true
	UITheme.play("page", 1.2)
	await _wait(0.45)

func _sj_dealer() -> void:
	await _sj_reveal()
	var live := sj_hands.any(func(h): return h["res"] != "BUST")
	if live:
		while _sj_total(hands["d"]) < 17:
			await _deal_card("d", (hands["d"] as Array).size(), Vector2(400, 40))
			await _wait(0.2)
	var dt := _sj_total(hands["d"])
	await _wait(0.25)
	var back := 0
	for h in sj_hands:
		var pt := _sj_total(h["cards"])
		var hb: int = h["bet"]
		if pt > 21:
			h["res"] = "BUST"
		elif dt > 21 or pt > dt:
			h["res"] = "WIN"
			back += hb * 2
		elif pt == dt:
			h["res"] = "PUSH"
			back += hb
		else:
			h["res"] = "LOSE"
	var line := ""
	if sj_hands.size() == 1:
		if sj_hands[0]["res"] == "BUST":
			line = "Bust! The house thanks you."   # DRAFT
		elif dt > 21:
			line = "Dealer busts. The cheese gods have spoken."   # DRAFT
	else:
		var wins := sj_hands.filter(func(h): return h["res"] == "WIN").size()
		line = "%d of %d hands won." % [wins, sj_hands.size()]   # DRAFT
	_pay(back, sj_bet, line)

func _sj_draw() -> void:
	_draw_shoe(stage)
	_text(stage, Vector2(300, 95), "DEALER", 16, GOLD, true, _font)
	if not (hands["d"] as Array).is_empty():
		_badge(Vector2(300, 120), str(_sj_total(hands["d"])) + ("+?" if (hands["d"] as Array).any(func(s): return not s["up"]) else ""), _sj_total(hands["d"]) > 21)
	# the betting circle
	stage.draw_arc(Vector2(130, 290), 46, 0, TAU, 48, Color(1, 1, 1, 0.35), 3.0, true)
	_text(stage, Vector2(130, 352), "BET", 12, Color(1, 1, 1, 0.5), true, _font)
	_chip_stack(Vector2(130, 290), sj_bet if round_on or not sj_hands.is_empty() else bet)
	_text(stage, Vector2(560, 188), "SQUEAKJACK PAYS 3 TO 2  ·  DEALER STANDS ON 17  ·  SPLIT UP TO 4 TIMES", 12, Color(1, 1, 0.8, 0.35), true, _font, 0)
	if sj_hands.is_empty():
		_text(stage, Vector2(620, 290), "YOU", 16, GOLD, true, _font)
	for i in sj_hands.size():
		var h: Dictionary = sj_hands[i]
		var cx := _sj_hand_center(i)
		var hc: Array = h["cards"]
		if hc.is_empty():
			continue
		var on := round_on and i == sj_active and sj_hands.size() > 1
		if on:   # the hand you're playing: a gold glow under it
			stage.draw_style_box(_box(Color(1, 0.85, 0.3, 0.12), Color(1, 0.85, 0.3, 0.6 + 0.3 * sin(t * 6.0)), 2, 12),
				Rect2(Vector2(cx - (SJ_X1 - SJ_X0) / sj_hands.size() / 2.0 + 4, SJ_Y - 20), Vector2((SJ_X1 - SJ_X0) / sj_hands.size() - 8, CARD.y + 34)))
		var pt := _sj_total(hc)
		# under each hand: its total, then a chip with what's bet on it ("BET 20")
		var by := SJ_Y + CARD.y + 18
		_badge(Vector2(cx - 34, by), str(pt), pt > 21)
		var hb: int = h["bet"]
		var bc: Color = CHIP_COLORS[100] if hb >= 100 else (CHIP_COLORS[50] if hb >= 50 else (CHIP_COLORS[25] if hb >= 25 else (CHIP_COLORS[10] if hb >= 10 else CHIP_COLORS[5])))
		_text(stage, Vector2(cx + 2, by), "BET", 11, GOLD, false, _font, 3)
		_draw_chip(stage, Vector2(cx + 50, by), 15.0, bc, str(hb))
		var res: String = h["res"]
		if res != "":
			var col := { "WIN": GOLD, "SQUEAKJACK": GOLD, "PUSH": INK, "LOSE": Color("#ff7a6a"), "BUST": Color("#ff7a6a") }.get(res, INK) as Color
			_text(stage, Vector2(cx, SJ_Y - 30), res, 16, col, true, _font, 4)
		elif on:
			_text(stage, Vector2(cx, SJ_Y - 30), "HAND %d" % (i + 1), 14, GOLD, true, _font, 4)
	for sp in cards:
		_draw_card(stage, sp)

func _badge(c: Vector2, s: String, bad := false) -> void:
	var w := maxf(44.0, s.length() * 13.0 + 18.0)
	stage.draw_style_box(_box(Color("#7a1d1d") if bad else Color(0, 0, 0, 0.65), GOLD, 2, 14), Rect2(c - Vector2(w / 2, 14), Vector2(w, 28)))
	_text(stage, c, s, 18, Color.WHITE)

# a stack of chips showing an amount (biggest chips at the bottom)
func _chip_stack(c: Vector2, amount: int) -> void:
	var left := amount
	var k := 0
	var vals := CHIP_VALUES.duplicate()
	vals.reverse()
	for v in vals:
		while left >= v and k < 14:
			_draw_chip(stage, c + Vector2(0, -k * 4.0), 20.0, CHIP_COLORS[v], str(v) if left - v < v and (left - v) < 5 else "")
			left -= v
			k += 1
	if amount > 0:
		_text(stage, c + Vector2(0, 34), "%d" % amount, 15, Color.WHITE)

# ======================================================================== Brie-carat (baccarat)
var bac_bet := 0
var bac_result := ""

func _bac_pick(side: String) -> void:
	if round_on:
		return
	bac_side = side
	UITheme.play("pick")
	_refresh()

func _bac_val(hand: Array) -> int:
	var v := 0
	for sp in hand:
		var r: int = sp["c"]["r"]
		v += 0 if r >= 10 else r
	return v % 10

func _bac_deal() -> void:
	if round_on or not _take_bet(bet):
		return
	round_on = true
	bac_bet = bet
	bac_result = ""
	_clear_cards()
	_refresh()
	var pb := Vector2(170, 150)
	var bb := Vector2(640, 150)
	await _deal_card("p", 0, pb)
	await _deal_card("d", 0, bb)
	await _deal_card("p", 1, pb)
	await _deal_card("d", 1, bb)
	var pv := _bac_val(hands["p"])
	var bv := _bac_val(hands["d"])
	if pv < 8 and bv < 8:
		var p3 := -1
		if pv <= 5:
			var sp: Dictionary = await _deal_card("p", 2, pb)
			var r: int = sp["c"]["r"]
			p3 = 0 if r >= 10 else r
		bv = _bac_val(hands["d"])
		var banker_draws := false
		if p3 < 0:
			banker_draws = bv <= 5
		else:
			match bv:
				0, 1, 2: banker_draws = true
				3: banker_draws = p3 != 8
				4: banker_draws = p3 >= 2 and p3 <= 7
				5: banker_draws = p3 >= 4 and p3 <= 7
				6: banker_draws = p3 == 6 or p3 == 7
		if banker_draws:
			await _deal_card("d", 2, bb)
	pv = _bac_val(hands["p"])
	bv = _bac_val(hands["d"])
	bac_result = "tie" if pv == bv else ("player" if pv > bv else "banker")
	await _wait(0.4)
	var back := 0
	if bac_result == "tie":
		back = bac_bet * 9 if bac_side == "tie" else bac_bet   # ties push Player/Banker bets
	elif bac_result == bac_side:
		back = bac_bet * 2 if bac_side == "player" else bac_bet + int(floor(bac_bet * 0.95))
	_pay(back, bac_bet, "%s wins, %d to %d." % [bac_result.capitalize(), maxi(pv, bv), mini(pv, bv)] if bac_result != "tie" else "")   # DRAFT

func _bac_draw() -> void:
	_draw_shoe(stage)
	for side in [["PLAYER", Vector2(250, 70), "player", Color("#5aa0ff")], ["BANKER", Vector2(720, 70), "banker", Color("#ff6a5a")]]:
		var on: bool = bac_side == side[2]
		var col: Color = side[3]
		stage.draw_style_box(_box(Color(col.r, col.g, col.b, 0.12 if not on else 0.25), col if on else Color(col.r, col.g, col.b, 0.5), 3 if on else 2, 18),
			Rect2(side[1] - Vector2(170, 40), Vector2(340, 250)))
		_text(stage, side[1] - Vector2(0, 16), side[0], 24, col.lightened(0.3), true, _font)
		var hand: Array = hands["p" if side[2] == "player" else "d"]
		if not hand.is_empty():
			_badge(side[1] + Vector2(0, 222), str(_bac_val(hand)))
		if bac_result == side[2]:
			_text(stage, side[1] + Vector2(0, 260), "WINNER", 20, GOLD, true, _font)
	var ton := bac_side == "tie"
	stage.draw_style_box(_box(Color(0.3, 0.9, 0.5, 0.22 if ton else 0.1), Color(0.4, 1, 0.6, 1 if ton else 0.5), 3 if ton else 2, 30), Rect2(Vector2(430, 120), Vector2(140, 60)))
	_text(stage, Vector2(500, 150), "TIE 8:1", 18, Color("#8dffb0"), true, _font)
	if bac_result == "tie":
		_text(stage, Vector2(500, 200), "TIE!", 22, GOLD, true, _font)
	_chip_stack(Vector2(500, 300), bac_bet if round_on else bet)
	for sp in cards:
		_draw_card(stage, sp)

# ======================================================================== Rat-oulette
func _rou_color(n: int) -> Color:
	if n == 0:
		return Color("#1f9a4a")
	return RED if n in ROU_RED else BLK

func _rou_board() -> void:
	rou_buttons.clear()
	var board := Control.new()
	board.position = Vector2(470, 14); board.size = Vector2(560, 360)
	board.mouse_filter = Control.MOUSE_FILTER_PASS
	stage.add_child(board)
	# the 0, then 3 rows x 12 numbers, like a real layout
	var zero := _rou_cell("0", "n0", Color("#1f9a4a"))
	zero.position = Vector2(0, 0); zero.size = Vector2(38, 132)
	board.add_child(zero)
	for col in 12:
		for row in 3:
			var n := col * 3 + (3 - row)
			var b := _rou_cell(str(n), "n%d" % n, _rou_color(n))
			b.position = Vector2(42 + col * 42, row * 44); b.size = Vector2(40, 42)
			board.add_child(b)
	var outside := [["1st 12", "d1"], ["2nd 12", "d2"], ["3rd 12", "d3"]]
	for i in 3:
		var b := _rou_cell(outside[i][0], outside[i][1], Color("#24563a"))
		b.position = Vector2(42 + i * 168, 140); b.size = Vector2(166, 40)
		board.add_child(b)
	var even := [["1-18", "low", Color("#24563a")], ["EVEN", "even", Color("#24563a")], ["RED", "red", RED], ["BLACK", "black", BLK], ["ODD", "odd", Color("#24563a")], ["19-36", "high", Color("#24563a")]]
	for i in 6:
		var b := _rou_cell(even[i][0], even[i][1], even[i][2])
		b.position = Vector2(42 + i * 84, 184); b.size = Vector2(82, 40)
		board.add_child(b)
	var hint := _lbl("Click a number or a box to bet on it", 14, Color(1, 1, 1, 0.6), null, 3)
	hint.position = Vector2(42, 236); hint.size = Vector2(504, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	board.add_child(hint)

func _rou_cell(text: String, key: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _font)
	b.add_theme_font_size_override("font_size", 15)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	b.add_theme_constant_override("outline_size", 3)
	var n := _box(col, Color(1, 1, 1, 0.55), 1, 4)
	var hv := _box(col.lightened(0.2), GOLD, 2, 4)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", hv)
	b.add_theme_stylebox_override("pressed", hv)
	b.add_theme_stylebox_override("disabled", n)
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		if round_on:
			return
		rou_bet = key
		UITheme.play("pick")
		_refresh())
	rou_buttons[key] = b
	return b

func _rou_name(k: String) -> String:
	if k.begins_with("n"):
		return "Number " + k.substr(1)
	return { "red": "Red", "black": "Black", "odd": "Odd", "even": "Even", "low": "1-18", "high": "19-36", "d1": "1st 12", "d2": "2nd 12", "d3": "3rd 12" }[k]

func _rou_mult(k: String) -> int:   # what comes back per chip on a win (bet included)
	if k.begins_with("n"):
		return 36
	return 3 if k.begins_with("d") else 2

func _rou_pays_text(k: String) -> String:
	return "%d to 1" % (_rou_mult(k) - 1)

func _rou_wins(k: String, n: int) -> bool:
	if k.begins_with("n"):
		return int(k.substr(1)) == n
	if n == 0:
		return false
	match k:
		"red": return n in ROU_RED
		"black": return not (n in ROU_RED)
		"odd": return n % 2 == 1
		"even": return n % 2 == 0
		"low": return n <= 18
		"high": return n >= 19
		"d1": return n <= 12
		"d2": return n >= 13 and n <= 24
		"d3": return n >= 25
	return false

func _rou_spin() -> void:
	if round_on or not _take_bet(bet):
		return
	round_on = true
	var b0 := bet
	_refresh()
	rou_result = ROU_ORDER.pick_random()
	rou_spin = true
	var slot := ROU_ORDER.find(rou_result)
	var pocket_a := slot * TAU / ROU_ORDER.size()
	var w0 := rou_wheel
	var ball0 := rou_ball
	var ball1 := pocket_a - TAU * 6.0   # the ball runs the other way, 6 laps, and drops into the pocket
	while ball1 > ball0 - TAU * 5.0:
		ball1 -= TAU
	var dur := 5.0
	var el := 0.0
	var last_tick := 0
	while el < dur:
		await get_tree().process_frame
		el += get_process_delta_time()
		var u := clampf(el / dur, 0.0, 1.0)
		var e := 1.0 - pow(1.0 - u, 3.0)
		rou_wheel = w0 + e * TAU * 2.2
		rou_ball = lerpf(ball0, ball1, e)
		rou_ball_r = clampf((1.0 - u) / 0.35, 0.0, 1.0)
		var tick := int(rou_ball * 37.0 / TAU)
		if tick != last_tick and u > 0.55:
			last_tick = tick
			UITheme.play("move", 1.6)
	rou_spin = false
	rou_ball = pocket_a
	rou_ball_r = 0.0
	await _wait(0.4)
	var win := _rou_wins(rou_bet, rou_result)
	_pay(b0 * _rou_mult(rou_bet) if win else 0, b0, "%d %s." % [rou_result, "green" if rou_result == 0 else ("red" if rou_result in ROU_RED else "black")])   # DRAFT

func _rou_draw() -> void:
	var c := Vector2(230, 190)
	var R := 170.0
	# bowl
	stage.draw_circle(c + Vector2(0, 6), R + 18, Color(0, 0, 0, 0.35))
	stage.draw_circle(c, R + 16, Color("#4a2810"))
	stage.draw_arc(c, R + 16, 0, TAU, 90, GOLD_D, 3.0, true)
	stage.draw_circle(c, R + 4, Color("#6b3a17"))
	var n := ROU_ORDER.size()
	var step := TAU / n
	for i in n:
		var a0 := rou_wheel + i * step - step / 2.0 - PI / 2.0
		var pts := PackedVector2Array([c + Vector2(cos(a0), sin(a0)) * R * 0.62])
		for k in 5:
			var a := a0 + step * k / 4.0
			pts.append(c + Vector2(cos(a), sin(a)) * R)
		var a1 := a0 + step
		pts.append(c + Vector2(cos(a1), sin(a1)) * R * 0.62)
		var col := _rou_color(ROU_ORDER[i])
		if not rou_spin and ROU_ORDER[i] == rou_result and rou_result >= 0:
			col = col.lightened(0.35 + 0.15 * sin(t * 8.0))
		stage.draw_colored_polygon(pts, col)
		var am := a0 + step / 2.0
		var tp := c + Vector2(cos(am), sin(am)) * R * 0.86
		_text(stage, tp, str(ROU_ORDER[i]), 12, Color.WHITE, true, null, 2)
	for i in n:
		var a := rou_wheel + i * step - step / 2.0 - PI / 2.0
		stage.draw_line(c + Vector2(cos(a), sin(a)) * R * 0.62, c + Vector2(cos(a), sin(a)) * R, GOLD_D, 1.5, true)
	stage.draw_circle(c, R * 0.62, Color("#7a4420"))
	stage.draw_circle(c, R * 0.42, Color("#5a3015"))
	# the centre turret: a gold cheese spinner
	for k in 4:
		var a := rou_wheel * 1.0 + k * PI / 2.0
		stage.draw_line(c, c + Vector2(cos(a), sin(a)) * R * 0.36, GOLD, 6.0, true)
	stage.draw_circle(c, 18, GOLD)
	stage.draw_circle(c, 9, Color("#fff1b0"))
	# the ball
	var br := lerpf(R * 0.78, R + 9.0, rou_ball_r)
	var ba := rou_wheel + rou_ball - PI / 2.0
	var bp := c + Vector2(cos(ba), sin(ba)) * br
	stage.draw_circle(bp + Vector2(1.5, 2.5), 7.5, Color(0, 0, 0, 0.4))
	stage.draw_circle(bp, 7.5, Color("#f6f2e6"))
	stage.draw_circle(bp + Vector2(-2, -2), 2.5, Color.WHITE)
	if rou_result >= 0 and not rou_spin:
		stage.draw_style_box(_box(_rou_color(rou_result), GOLD, 3, 24), Rect2(c + Vector2(-34, R + 22), Vector2(68, 44)))
		_text(stage, c + Vector2(0, R + 44), str(rou_result), 26, Color.WHITE, true, _font)
	_chip_stack(Vector2(1000, 330), bet)

# ======================================================================== Cheddar Slots
const REEL_W := 150.0
const CELL := 110.0
const REEL_LEN := 30

var slot_strips: Array = []

func _slot_strip(seed_i: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7 + seed_i * 131
	var s: Array = []
	for i in REEL_LEN:
		s.append(_slot_roll(rng))
	return s

func _slot_roll(rng: RandomNumberGenerator = null) -> int:
	var total := 0
	for sym in SLOT_SYMS:
		total += sym[1]
	var x := (rng.randi_range(0, total - 1) if rng else randi_range(0, total - 1))
	for i in SLOT_SYMS.size():
		x -= SLOT_SYMS[i][1]
		if x < 0:
			return i
	return 0

func _slot_spin() -> void:
	if round_on or not _take_bet(bet):
		return
	if slot_strips.is_empty():
		for i in 3:
			slot_strips.append(_slot_strip(i))
	round_on = true
	var b0 := bet
	_refresh()
	slot_lever = 1.0
	UITheme.play("rewind", 0.8)
	for i in 3:
		slot_res[i] = _slot_roll()
	var start := slot_off.duplicate()
	var ends: Array = []
	for i in 3:
		# find a spot on the strip showing the result, then add whole laps
		var strip: Array = slot_strips[i]
		strip[int(posmod(int(start[i]) + 7 + i * 5, REEL_LEN))] = slot_res[i]
		var land := float(int(posmod(int(start[i]) + 7 + i * 5, REEL_LEN)))
		var e: float = floor(start[i] / REEL_LEN) * REEL_LEN + land + REEL_LEN * (2 + i)
		ends.append(e)
	slot_spinning = true
	var el := 0.0
	var durs := [1.4, 1.9, 2.4]
	var stopped := [false, false, false]
	while el < durs[2] + 0.05:
		await get_tree().process_frame
		el += get_process_delta_time()
		for i in 3:
			var u := clampf(el / durs[i], 0.0, 1.0)
			var e := 1.0 - pow(1.0 - u, 3.0)
			e += sin(u * PI) * 0.0   # (kept simple: ease-out, the bounce is drawn)
			slot_off[i] = lerpf(start[i], ends[i], e)
			if u >= 1.0 and not stopped[i]:
				stopped[i] = true
				UITheme.play("pick", 0.7 + i * 0.1)
	slot_spinning = false
	for i in 3:
		slot_off[i] = fmod(ends[i], REEL_LEN)
	var mult := 0
	if slot_res[0] == slot_res[1] and slot_res[1] == slot_res[2]:
		mult = SLOT_SYMS[slot_res[0]][2]
	elif slot_res.count(0) == 2:
		mult = 2
	await _wait(0.2)
	var line := ""
	if mult >= 100:
		line = "BY DULBMEETHUS! THREE GODS ON THE LINE!"   # DRAFT
		bolt_t = 1.6   # (Ebain 11/30) lightning + his clip
		var clip = load("res://assets/sounds/dulbmeethus_jackpot.ogg") if ResourceLoader.exists("res://assets/sounds/dulbmeethus_jackpot.ogg") else null
		if clip:
			var ap := AudioStreamPlayer.new()
			ap.stream = clip
			ap.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
			add_child(ap)
			ap.play()
			ap.finished.connect(ap.queue_free)
		_pay(b0 * mult, b0, line)
		_banner("JACKPOT!!!", "+%d chips" % (b0 * mult - b0), Color("#ffe066"))
	else:
		_pay(b0 * mult, b0, line)

func _draw_slot_tex(c: Vector2, tex: Texture2D, box_sz: float, m: Color) -> void:
	var ts := tex.get_size()
	var sc := box_sz / maxf(1.0, maxf(ts.x, ts.y))
	var sz := ts * sc
	stage.draw_texture_rect(tex, Rect2(c - sz * 0.5, sz), false, m)

func _slot_sym_draw(c: Vector2, s: int, a := 1.0) -> void:
	var m := Color(1, 1, 1, a)
	var sym_name: String = SLOT_SYMS[s][0]
	var tex: Texture2D = slot_tex.get(sym_name)
	match sym_name:
		"MIDTOCY":
			if tex:
				_draw_slot_tex(c, tex, 78.0, m)
			else:
				_draw_suit(stage, c, 66.0, 2)
		"DULBERS", "XYLO", "MATTIAS":   # round face medals (Ebain 11/30)
			if tex:
				_draw_slot_tex(c, tex, 80.0, m)
			else:
				_text(stage, c + Vector2(0, 4), sym_name.left(1), 60, GOLD * m, true, _font, 6)
		"CHERRY":
			stage.draw_line(c + Vector2(-12, 6), c + Vector2(4, -26), Color("#3a8a2a") * m, 4.0, true)
			stage.draw_line(c + Vector2(14, 10), c + Vector2(4, -26), Color("#3a8a2a") * m, 4.0, true)
			stage.draw_circle(c + Vector2(-14, 14), 15, Color("#d8202a") * m)
			stage.draw_circle(c + Vector2(15, 18), 15, Color("#e8303a") * m)
			stage.draw_circle(c + Vector2(-19, 9), 4, Color(1, 1, 1, 0.6 * a))
		"METOCY":
			if tex:
				_draw_slot_tex(c, tex, 78.0, m)
			else:
				_draw_suit(stage, c, 64.0, 3)
		"BELL":
			var pts := PackedVector2Array()
			for k in 13:
				var u := k / 12.0
				pts.append(c + Vector2(lerpf(-28, 28, u), 18 - sin(u * PI) * 40 - (6 if k == 0 or k == 12 else 0)))
			stage.draw_colored_polygon(pts, Color("#f2c230") * m)
			stage.draw_rect(Rect2(c + Vector2(-32, 14), Vector2(64, 8)), Color("#d9a520") * m)
			stage.draw_circle(c + Vector2(0, 26), 7, Color("#b8861a") * m)
		"SEVEN":
			_text(stage, c + Vector2(0, 4), "7", 70, Color("#e8303a") * m, true, _font, 6)
		"DULBMEETHUS":
			if tex:
				_draw_slot_tex(c, tex, 90.0, m)
			else:
				stage.draw_circle(c, 28.0, Color("#2b1c48") * m)
				stage.draw_circle(c + Vector2(-10, -4), 5.0, Color("#5ce1ff") * m)
				stage.draw_circle(c + Vector2(10, -4), 5.0, Color("#5ce1ff") * m)

func _slot_draw() -> void:
	if slot_strips.is_empty():
		for i in 3:
			slot_strips.append(_slot_strip(i))
	var cab := Rect2(250, 6, 540, 372)
	# cabinet: purple with gold trim and chasing bulbs
	stage.draw_style_box(_box(Color("#3a145a"), GOLD, 4, 26, true), cab)
	stage.draw_style_box(_box(Color("#24083a"), GOLD_D, 2, 16), Rect2(cab.position + Vector2(26, 60), Vector2(488, 256)))
	_text(stage, Vector2(cab.get_center().x, cab.position.y + 34), "★  CHEDDAR  SLOTS  ★", 26, Color("#ffe27a"), true, _font, 5)
	for i in 22:
		var p := Vector2(cab.position.x + 20 + i * 23.0, cab.position.y + 12)
		var on := int(t * 10.0 + i) % 4 == 0
		stage.draw_circle(p, 3.5, Color("#fff3b0") if on else Color("#7a5a20"))
	var reels_x := cab.position.x + 36
	var top := cab.position.y + 70
	for i in 3:
		var rr := Rect2(reels_x + i * (REEL_W + 12), top, REEL_W, 236)
		stage.draw_style_box(_box(Color("#fbf6e8"), Color("#2a0f40"), 3, 10), rr)
		var strip: Array = slot_strips[i]
		var off: float = slot_off[i]
		var base: float = floor(off)
		var frac: float = off - base
		for k in range(-2, 3):
			var idx := int(posmod(int(base) + k, REEL_LEN))
			var y: float = rr.get_center().y + (k - frac) * CELL
			if y < rr.position.y - CELL * 0.4 or y > rr.end.y + CELL * 0.4:
				continue
			var fade := 1.0 - clampf(absf(y - rr.get_center().y) / 150.0, 0.0, 0.7)
			if slot_spinning and absf(y - rr.get_center().y) > 2.0:
				fade *= 0.85
			_slot_sym_draw(Vector2(rr.get_center().x, y), strip[idx], fade)
		# glass shading top/bottom
		for g in 6:
			stage.draw_rect(Rect2(rr.position + Vector2(0, g * 9), Vector2(REEL_W, 9)), Color(0.14, 0.04, 0.22, 0.42 - g * 0.07))
			stage.draw_rect(Rect2(Vector2(rr.position.x, rr.end.y - (g + 1) * 9), Vector2(REEL_W, 9)), Color(0.14, 0.04, 0.22, 0.42 - g * 0.07))
	# the pay line
	var ly := top + 118
	var win_glow := not slot_spinning and not round_on and banner_t > 0.0 and banner.text != "HOUSE WINS"
	stage.draw_line(Vector2(reels_x - 14, ly), Vector2(reels_x + 3 * REEL_W + 38, ly), Color(1, 0.3, 0.3, 0.9 if not win_glow else 0.5 + 0.5 * sin(t * 12.0)), 3.0, true)
	stage.draw_colored_polygon(PackedVector2Array([Vector2(reels_x - 22, ly - 9), Vector2(reels_x - 10, ly), Vector2(reels_x - 22, ly + 9)]), Color("#ff4a4a"))
	# the lever
	var lb := Vector2(cab.end.x + 28, cab.position.y + 200)
	var ang := lerpf(-0.9, 0.55, slot_lever)
	var tip := lb + Vector2(sin(ang) * 20, -cos(ang) * 120)
	stage.draw_style_box(_box(Color("#5a2a7a"), GOLD, 2, 8), Rect2(lb + Vector2(-14, -16), Vector2(28, 50)))
	stage.draw_line(lb, tip, Color("#c9c9d0"), 7.0, true)
	stage.draw_circle(tip, 16, Color("#e8303a"))
	stage.draw_circle(tip + Vector2(-5, -5), 5, Color(1, 1, 1, 0.5))
	# pay table
	var px := 30.0
	_text(stage, Vector2(px + 90, 26), "PAYS (x bet)", 16, GOLD, true, _font)
	for i in SLOT_SYMS.size():
		var y := 64 + i * 50
		for k in 3:
			stage.draw_set_transform(Vector2(px + 20 + k * 34, y), 0, Vector2(0.42, 0.42))
			_slot_sym_draw(Vector2.ZERO, SLOT_SYMS.size() - 1 - i)
			stage.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
		_text(stage, Vector2(px + 150, y), "%dx" % SLOT_SYMS[SLOT_SYMS.size() - 1 - i][2], 18, Color.WHITE, false)
	_text(stage, Vector2(px + 90, 370), "any 2 midtocy: 2x", 14, Color(1, 1, 1, 0.75))
	_chip_stack(Vector2(950, 300), bet)

# ======================================================================== Cheese Wheel of Fortune
func _wheel_spin() -> void:
	if round_on or not _take_bet(bet):
		return
	round_on = true
	var b0 := bet
	_refresh()
	wheel_res = randi_range(0, WHEEL_VALUES.size() - 1)
	var n := WHEEL_VALUES.size()
	var step := TAU / n
	# the pointer is at the top: wedge i is under it when wheel_ang = -i*step (mod TAU)
	var target := -wheel_res * step + randf_range(-step * 0.35, step * 0.35)
	var a0 := wheel_ang
	var a1 := a0 + TAU * 5.0
	a1 += fposmod(target - a1, TAU)
	var dur := 5.2
	var el := 0.0
	var last := 0
	while el < dur:
		await get_tree().process_frame
		el += get_process_delta_time()
		var u := clampf(el / dur, 0.0, 1.0)
		wheel_ang = lerpf(a0, a1, 1.0 - pow(1.0 - u, 4.0))
		var tk := int(floor(wheel_ang / step))
		if tk != last:
			last = tk
			UITheme.play("move", 1.3 + 0.4 * (1.0 - u))
	wheel_ang = fmod(a1, TAU)
	await _wait(0.35)
	var v: int = WHEEL_VALUES[wheel_res]
	if v == 0:
		_pay(0, b0, "Moldy wedge! Into the bin it goes.")   # DRAFT
	elif v >= 25:
		_pay(b0 * v, b0, "THE GOLDEN WEDGE! Ring the bell! Somebody ring the bell!")   # DRAFT
		_banner("GOLDEN WEDGE!", "+%d chips" % (b0 * v - b0), Color("#ffe066"))
	else:
		_pay(b0 * v, b0)

func _wheel_draw() -> void:
	var c := Vector2(520, 196)
	var R := 176.0
	var n := WHEEL_VALUES.size()
	var step := TAU / n
	stage.draw_circle(c + Vector2(0, 8), R + 20, Color(0, 0, 0, 0.35))
	stage.draw_circle(c, R + 18, Color("#8a5a14"))
	for i in 32:   # bulbs around the rim
		var a := i * TAU / 32.0
		var on := int(t * 9.0 + i) % 2 == 0 if round_on else int(t * 3.0 + i) % 4 == 0
		stage.draw_circle(c + Vector2(cos(a), sin(a)) * (R + 10), 4.5, Color("#fff3b0") if on else Color("#6a4a14"))
	for i in n:
		var a0 := wheel_ang + i * step - step / 2.0 - PI / 2.0
		var pts := PackedVector2Array([c])
		for k in 7:
			var a := a0 + step * k / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * R)
		var v: int = WHEEL_VALUES[i]
		var col := Color("#f2c230") if i % 2 == 0 else Color("#f0a020")
		if v == 0:
			col = Color("#6d8a3a")   # moldy
		elif v >= 25:
			col = Color("#fff07a").lerp(Color.WHITE, 0.3 + 0.3 * sin(t * 6.0))
		if not round_on and i == wheel_res and banner_t > 0.0:
			col = col.lightened(0.25 + 0.2 * sin(t * 10.0))
		stage.draw_colored_polygon(pts, col)
		# cheese holes
		var am := a0 + step / 2.0
		stage.draw_circle(c + Vector2(cos(am + 0.08), sin(am + 0.08)) * R * 0.42, 6, Color(0, 0, 0, 0.12))
		stage.draw_circle(c + Vector2(cos(am - 0.1), sin(am - 0.1)) * R * 0.3, 4, Color(0, 0, 0, 0.12))
		if v == 0:
			stage.draw_circle(c + Vector2(cos(am), sin(am)) * R * 0.55, 9, Color("#3e5a20"))
			stage.draw_circle(c + Vector2(cos(am + 0.1), sin(am + 0.1)) * R * 0.66, 6, Color("#3e5a20"))
		var lp := c + Vector2(cos(am), sin(am)) * R * 0.78
		stage.draw_set_transform(lp, am + PI / 2.0, Vector2.ONE)
		_text(stage, Vector2.ZERO, "MOLD" if v == 0 else ("%dx" % v), 18 if v != 0 else 13, Color("#3a1a00") if v != 0 else Color("#e8ffd0"), true, _font, 0)
		stage.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	for i in n:
		var a := wheel_ang + i * step - step / 2.0 - PI / 2.0
		stage.draw_line(c, c + Vector2(cos(a), sin(a)) * R, Color("#7a4a0a"), 2.0, true)
	stage.draw_circle(c, 34, Color("#8a5a14"))
	stage.draw_circle(c, 26, GOLD)
	_text(stage, c, "SPIN", 14, Color("#5a3000"), true, _font, 0)
	# the pointer (a rat paw) at the top
	var tp := c + Vector2(0, -R - 6)
	stage.draw_colored_polygon(PackedVector2Array([tp + Vector2(-16, -26), tp + Vector2(16, -26), tp + Vector2(0, 14)]), Color("#e8303a"))
	stage.draw_colored_polygon(PackedVector2Array([tp + Vector2(-10, -22), tp + Vector2(10, -22), tp + Vector2(0, 4)]), Color("#ff7a7a"))
	stage.draw_circle(tp + Vector2(0, -28), 10, Color("#e8303a"))
	# side panels: what the wedges pay
	_text(stage, Vector2(120, 60), "WEDGES", 18, GOLD, true, _font)
	var rows := [["25x", "the golden wedge"], ["10x", "big cheese"], ["5x", "nice cheese"], ["2-3x", "cheese"], ["1x", "your chips back"], ["MOLD", "lose"]]
	for i in rows.size():
		_text(stage, Vector2(60, 100 + i * 40), rows[i][0], 18, Color.WHITE, false, _font)
		_text(stage, Vector2(130, 100 + i * 40), rows[i][1], 14, Color(1, 1, 1, 0.7), false)
	_chip_stack(Vector2(920, 300), bet)

# ======================================================================== Rat Race
const LANE_X0 := 150.0
const LANE_X1 := 980.0

func _race_board() -> void:
	race_buttons.clear()
	for i in RACERS.size():
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.flat = true
		b.position = Vector2(0, 14 + i * 58); b.size = Vector2(140, 54)
		b.tooltip_text = "%s  ·  %d to 1" % [RACERS[i][0], RACERS[i][2]]
		var idx := i
		b.draw.connect(func():
			var on := race_pick == idx
			var col: Color = RACER_COLORS[idx]
			b.draw_style_box(_box(Color(col.r, col.g, col.b, 0.35 if on else 0.15), GOLD if on else Color(col.r, col.g, col.b, 0.6), 3 if on else 1, 10), Rect2(Vector2(4, 3), b.size - Vector2(8, 6)))
			_text(b, Vector2(26, 27), str(idx + 1), 22, Color.WHITE, true, _font, 4)
			_text(b, Vector2(44, 20), RACERS[idx][0], 14, Color.WHITE, false, _font, 3)
			_text(b, Vector2(44, 38), "%d to 1" % RACERS[idx][2], 13, GOLD, false, null, 3))
		b.pressed.connect(func():
			if round_on:
				return
			race_pick = idx
			UITheme.play("pick", 0.9 + idx * 0.06)
			for rb in race_buttons:
				rb.queue_redraw()
			_refresh())
		b.mouse_entered.connect(func(): UITheme.play("move"))
		stage.add_child(b)
		race_buttons.append(b)

func _race_start() -> void:
	if round_on or not _take_bet(bet):
		return
	round_on = true
	var b0 := bet
	_refresh()
	for b in race_buttons:
		b.queue_redraw()
	# the winner is drawn by odds (longer odds = less likely), then everyone's finishing time follows
	var weights: Array = []
	var total := 0.0
	for r in RACERS:
		weights.append(1.0 / float(r[2]))
		total += 1.0 / float(r[2])
	var x := randf() * total
	race_winner = 0
	for i in weights.size():
		x -= weights[i]
		if x <= 0.0:
			race_winner = i
			break
	var finish: Array = []
	for i in RACERS.size():
		finish.append(6.0 if i == race_winner else randf_range(6.25, 7.6))
	var phase: Array = []
	for i in RACERS.size():
		phase.append(randf() * TAU)
		race_x[i] = 0.0
	_say("And they're OFF!")   # DRAFT
	UITheme.play("open", 1.5)
	race_on = true
	race_lead = -1
	var el := 0.0
	var max_t: float = float(finish[race_winner]) + 0.9   # stop just after the winner: the rest are still coming in
	while el < max_t:
		await get_tree().process_frame
		el += get_process_delta_time()
		for i in RACERS.size():
			var T: float = finish[i]
			var u := clampf(el / T, 0.0, 1.0)
			# surges: a wobble that fades out at the finish so the order there is the real order
			var wob := 0.06 * sin(el * 1.7 + phase[i]) * sin(u * PI)
			race_x[i] = clampf(u + wob, 0.0, 1.0) if u < 1.0 else 1.0
	race_on = false
	await _wait(0.3)
	var won := race_pick == race_winner
	_pay(b0 * (RACERS[race_pick][2] + 1) if won else 0, b0, "%s wins it by a whisker!" % RACERS[race_winner][0])   # DRAFT
	# reset the track right away so the next race is one click (Batch 4): racers trot back to the gate
	await _wait(1.4)
	if round_on or not is_inside_tree():
		return
	var from: Array = race_x.duplicate()
	var rt := 0.0
	while rt < 0.6 and not round_on:
		await get_tree().process_frame
		rt += get_process_delta_time()
		for i in race_x.size():
			race_x[i] = lerpf(float(from[i]), 0.0, clampf(rt / 0.6, 0.0, 1.0))
	if not round_on:
		for i in race_x.size():
			race_x[i] = 0.0
		race_winner = -1
	stage.queue_redraw()

func _race_commentary() -> void:
	var lead := 0
	for i in race_x.size():
		if race_x[i] > race_x[lead]:
			lead = i
	if lead != race_lead and race_x[lead] > 0.12 and race_x[lead] < 0.97:
		race_lead = lead
		_say(["%s takes the lead!", "%s pulls ahead!", "Here comes %s!", "%s is FLYING!"].pick_random() % RACERS[lead][0])   # DRAFT

func _race_draw() -> void:
	var top := 14.0
	var lane_h := 58.0
	# track: dirt lanes with white rails
	stage.draw_style_box(_box(Color("#c9a26a"), Color.WHITE, 2, 10), Rect2(LANE_X0 - 6, top - 4, LANE_X1 - LANE_X0 + 50, lane_h * 6 + 8))
	for i in 6:
		var y := top + i * lane_h
		stage.draw_rect(Rect2(LANE_X0, y, LANE_X1 - LANE_X0 + 38, lane_h), Color("#d8b47a") if i % 2 == 0 else Color("#cfa96c"))
		stage.draw_line(Vector2(LANE_X0, y), Vector2(LANE_X1 + 38, y), Color(1, 1, 1, 0.8), 2.0)
		_text(stage, Vector2(LANE_X0 + 16, y + lane_h / 2), str(i + 1), 20, Color(1, 1, 1, 0.55), true, _font, 0)
	# distance markers + the checkered finish line
	for k in range(1, 4):
		var mx := lerpf(LANE_X0, LANE_X1, k / 4.0)
		stage.draw_line(Vector2(mx, top), Vector2(mx, top + lane_h * 6), Color(1, 1, 1, 0.25), 1.0)
	for row in 24:
		for col in 2:
			var cc := (row + col) % 2 == 0
			stage.draw_rect(Rect2(LANE_X1 + 4 + col * 8, top + row * (lane_h * 6 / 24.0), 8, lane_h * 6 / 24.0), Color.WHITE if cc else BLK)
	# racers
	for i in 6:
		var y := top + i * lane_h + lane_h / 2
		var x := lerpf(LANE_X0 + 40, LANE_X1 - 10, race_x[i])
		var bob := sin(t * 18.0 + i) * 3.0 if race_on and race_x[i] < 1.0 else 0.0
		# dust trail while running
		if race_on and race_x[i] < 1.0:
			for d in 4:
				stage.draw_circle(Vector2(x - 26 - d * 10, y + 14 + sin(t * 9.0 + d) * 2), 5 - d, Color(0.95, 0.85, 0.65, 0.5 - d * 0.1))
		stage.draw_circle(Vector2(x, y + 2 + bob), 24, RACER_COLORS[i])
		stage.draw_arc(Vector2(x, y + 2 + bob), 24, 0, TAU, 32, BLK, 2.0, true)
		var tex: Texture2D = racer_tex[i] if i < racer_tex.size() else null
		if tex:
			var s := 44.0 / maxf(tex.get_width(), tex.get_height())
			var sz := Vector2(tex.get_width(), tex.get_height()) * s
			stage.draw_texture_rect(tex, Rect2(Vector2(x, y + bob) - sz / 2, sz), false)
		_text(stage, Vector2(x + 26, y - 18 + bob), str(i + 1), 13, Color.WHITE, true, null, 3)
		if i == race_pick:
			stage.draw_arc(Vector2(x, y + 2 + bob), 28, 0, TAU, 32, GOLD, 2.5, true)
		if not race_on and not round_on and i == race_winner and race_winner >= 0:
			_text(stage, Vector2(x, y - 30), "WINNER!", 14, GOLD, true, _font, 4)

# ======================================================================== automated tour
func _auto() -> void:
	var c0 := Game.chips
	bet = mini(10, Game.chips)
	await _wait(0.6)
	match game:
		"squeakjack":
			if OS.get_environment("SJ_SPLIT") != "":   # rig the shoe: 8s for days, so every split + double gets tested
				_new_shoe()
				for k in 12:
					shoe.append({ "r": 8, "s": k % 4 })
				shoe.append({ "r": 10, "s": 0 }); shoe.append({ "r": 8, "s": 1 }); shoe.append({ "r": 6, "s": 2 }); shoe.append({ "r": 8, "s": 3 })
			await _sj_deal()
			var guard := 0
			while round_on and guard < 40:
				guard += 1
				if _sj_can_split():
					await _sj_split()
				elif _sj_can_double() and sj_hands.size() > 1 and sj_active % 2 == 0:
					await _sj_double()
				else:
					await _sj_stand()
			print("SJ hands=%d bets=%s results=%s total_bet=%d" % [sj_hands.size(), str(sj_hands.map(func(h): return h["bet"])), str(sj_hands.map(func(h): return h["res"])), sj_bet])
		"baccarat":
			_bac_pick("banker")
			await _bac_deal()
		"roulette":
			rou_bet = "red"
			await _rou_spin()
		"slots":
			await _slot_spin()
		"wheel":
			await _wheel_spin()
		"race":
			race_pick = 2
			await _race_start()
	await _wait(0.5)
	print("CASINO GAME %s chips %d -> %d round_on=%s" % [game, c0, Game.chips, round_on])
	await lv.shot("cg_" + game)
	close()
