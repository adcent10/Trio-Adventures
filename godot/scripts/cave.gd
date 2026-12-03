# Area: the Rat Cave under the Old Ruins (RUINS_PLAN.md). Dark, torch-lit.
#   Landing chamber (where the trap drops you, under the hole) → a tunnel with loot + roaming rat patrols →
#   THE THREE SEALS puzzle chamber → the Rat Hawk Casino (Asar 11/27: the old rat colony; King Nibsworth III
#   on his VIP balcony, the Cage + Scrounge's stall right under it, staff, table games, the 5-way choice) →
#   a tunnel up and out to the ruins (+ a secret shortcut to the Mart road on the "lore" outcome).
#   Casino build order (COLLAB "Rat Casino"): step 1 = this room + staff + script; games, chips, fight club, vault
#   and TV come later, so the tables/wheel/ring/TV here are set dressing for now.
# The puzzle: 3 boulders slide on a grid until they hit something and must each stop on their own plate. Each one
#   can only be pushed by one of the trio (Asar 11/27): the BIG one by Skorn, the BOOK one by Xylo, the LOTION one
#   by Lykor (internal keys: "spoon" = big, "bowl" = lotion, kept so old saves work). Only Lykor fits through the
#   crack to the side room whose lever drops the rubble in front of the lotion boulder; only Xylo can read the
#   painting, which brings back the plates' worn-off symbols (12/02, Ebain: the door opens anyway once all three are on their plates). A rope resets.
# Flags: caveEntered, caveLoot0..1, sealsRead, sealsLever, sealsSolved,
#   ratsDone ("fight"/"cracker"/"trade"/"lore"/"mog"; "king" from old saves), ratPet (the mog outcome: a tiny rat
#   follows the party everywhere, level.gd spawn_pet).
extends Level

const RS = preload("res://scripts/ruins_script.gd")
const LANDING := Vector3(0, 0, 33)
# the Rat Hawk Casino: x -24..24, z -60..-10.4 (Asar 11/27)
const CX := 24.0
const CZ_BACK := -60.0
const TUNNEL_OUT := Vector3(-21.0, 0, -15.0)  # up to the ruins (back near the entrance, west side)
const SHORTCUT := Vector3(-22.2, 0, -48.5)    # "rats_lore": straight to the Mart road (west wall, between the TV and the podcast booth)
const BALCONY_Z := -50.0                      # front edge of the King's VIP balcony (top at BALCONY_H)
const BALCONY_H := 1.6
const KING_POS := Vector3(0, BALCONY_H, -52.0)
const KING_MEET := Vector3(0, 0, -41.5)       # (Asar 11/28) the King + guards wait at the far end of the carpet, by the balcony stairs,
const KING_FLOOR := KING_MEET                 #   fight there, then walk back up the stairs to the throne
const STAIRS_Z := -45.0                       # the balcony stairs run from here (floor) up to BALCONY_Z
const CAGE := Vector3(19.4, 0, -57.2)         # the cash-out Cage: top-right corner (Asar 11/28)
const VAULT_DOOR := Vector3(21.9, 1.15, -59.4)   # CAGE.x + 2.5, CZ_BACK + 0.6 (the Royal Cheese Vault, Ebain 12/02)
var vault_door: Node3D
var vault_wheel: Node3D
const CAGE_H := 3.8                           # the Cage booth model's height (Ebain's WanGP model)
const STALL := Vector3(13.2, 0, -57.4)        # Scrounge's shop, next to the Cage, flush with the back wall (Asar 11/29)
const CRACKER_POS := Vector3(3.6, 0, -43.6)   # the Cracker Rat, by the King's stairs
const WHEEL_RAT := Vector3(CX - 1.0, 0, -53.2)   # runs the power: east wall, right of the Cage (Asar 11/29). Sometimes stops.
const TV_SPOT := Vector3(-CX + 0.9, 0, -41.5)    # Cave Cable TV on the west wall, next to the bar (Asar 11/28)
const BAR_C := Vector3(-11.6, 0, -54.0)       # the Crumb Bar (shifted right: Asar 11/29)
const POD_C := Vector3(-19.4, 0, -55.6)       # the podcast booth, left of the bar against the back wall (Asar 11/29)
const WHEEL_C := Vector3(CX - 0.75, 2.7, -25.0)   # the Cheese Wheel of Fortune (east wall, north of the slots)
# the Fight Club arena: its own room behind an epic doorway in the east wall (Asar 11/29). Built off to the side
# (past the area's ground box) so its pit can sit below the floor; you walk through the doorway → fade → its top.
const ARENA_DOOR := Vector3(CX - 0.6, 0, -36.0)   # the doorway (casino side)
const ARENA := Vector3(200.0, 0, -30.0)        # the arena's centre (the pit floor is ARENA_PIT below 0)
const ARENA_PIT := -3.6
const ARENA_IN := Vector3(200.0, 0, -13.6)     # where you come in (top of the grand staircase)
const ARENA_ANNOUNCER := Vector3(196.4, ARENA_PIT, -25.4)   # at the foot of the stairs, by the ring: sign up here
# Fight Club (step 5, Asar 11/29): sign up with the announcer, four rounds in a row, it runs once.
# Prize: 350 gold + the Championship Belt. Fighter names: Asar's art + his edited lines (RS.FC_LINES); tags DRAFT.
const FC_FIGHTERS := {   # id → [name, tag, card height]
	"possum": ["Possum", "(Plays Dead) (Professionally)", 0.95],
	"hamster": ["Hamster", "(Cardio Merchant)", 0.85],
	"mole_rat": ["Mole Rat", "(Naked) (Unashamed)", 0.85],
	"squirrel": ["Squirrel", "(Nut Enthusiast)", 0.9],
	"capybara": ["Capybara", "(Too Chill to Lose)", 1.05],
	"raccoon": ["Raccoon", "(Trash Panda) (Pickpocket)", 1.1],
	"beaver": ["Beaver", "(Dam Good)", 1.1],
	"big_back": ["Rat (Big Back), The Champ", "(Undefeated)", 1.6],
}
const FC_ORDER := ["possum", "hamster", "mole_rat", "squirrel", "capybara", "raccoon", "beaver", "big_back"]
const FC_ROUNDS := [   # [combat_data key, fighters]
	["fc_round1", ["possum", "hamster"]],
	["fc_round2", ["mole_rat", "squirrel", "capybara"]],
	["fc_round3", ["raccoon", "beaver"]],
	["fc_final", ["big_back"]],
]
const FC_PRIZE := 350
const RACE_C := Vector3(12.0, 0, -29.5)       # Rat Race track
const RING_C := Vector3(ARENA.x, ARENA_PIT, ARENA.z)   # Fight Club ring (in the arena's pit)
const TABLES := [   # [name, center]: two of each (Asar 11/28), on the blue floor
	["SQUEAKJACK", Vector3(-9.5, 0, -17.5)], ["SQUEAKJACK", Vector3(-17.5, 0, -17.5)],
	["BRIE-CARAT", Vector3(-9.5, 0, -26.5)], ["BRIE-CARAT", Vector3(-17.5, 0, -26.5)],
	["RAT-OULETTE", Vector3(-9.5, 0, -35.5)], ["RAT-OULETTE", Vector3(-17.5, 0, -35.5)],
]
# Ebain's WanGP table models (11/28): [model, height, width (used when height is 0)]
const WHEEL_H := 4.8  # Cheese Wheel of Fortune model height
const SLOT_H := 2.0   # Cheddar Slots model height
const TABLE_MODELS := { "SQUEAKJACK": ["squeakjack", 1.45, 0.0], "BRIE-CARAT": ["brie_carat", 1.25, 0.0], "RAT-OULETTE": ["rat_oulette", 0.0, 3.3] }
var seal_cap: Node3D                           # the tall top of the chamber/colony wall (hidden from the colony side)
const COLONY_Z := -13.5                       # walking past this (north of the door) starts the colony scene
const LOOT := [   # [kind, position, gold, item, gear]
	["crate", Vector3(-3.2, 0, 22.0), 15, "", "lucky_crumb"],
	["junk", Vector3(3.2, 0, 13.0), 20, "bowl", ""],
]

# ---- the Three Seals (grid: col 0..6 west→east, row 0..5 north→south)
const PZ := Vector3(0, 0, -4)
const CELL := 1.6
const COLS := 7
const ROWS := 6
const PILLARS := [Vector2i(2, 0), Vector2i(5, 1), Vector2i(1, 5), Vector2i(0, 4), Vector2i(4, 3)]
const PLATES := { "spoon": Vector2i(2, 1), "book": Vector2i(0, 3), "bowl": Vector2i(6, 0) }
const B_START := { "spoon": Vector2i(6, 5), "book": Vector2i(4, 2), "bowl": Vector2i(7, 3) }   # bowl starts in the alcove
const BOWL_ROLLED := Vector2i(5, 3)        # where the bowl boulder ends up after the lever (rolls west until the pillar)
# who can push which boulder, and what it's called (Asar 11/27: spoon → plain BIG one, bowl → lotion bottle)
const OWNER := { "spoon": "skorn", "book": "xylo", "bowl": "lykor" }
const B_NAME := { "spoon": "BIG", "book": "book", "bowl": "lotion" }
const OWNER_NAME := { "skorn": "Skorn", "xylo": "Xylo", "lykor": "Lykor" }
const CRACK := Vector3(7.0, 0, -0.6)       # in the east wall
const SIDE_IN := Vector3(11.0, 0, -0.6)    # the little room behind it
const LEVER_POS := Vector3(14.2, 0, -2.4)
const CARVING := Vector3(-7.0, 0, -4.0)    # west wall
const ROPE := Vector3(-6.7, 0, 2.3)        # reset rope (Batch 4: further from the grid's edge)
const DOOR := Vector3(0, 0, -10.4)

var stage := "walk"        # walk / busy / end
var boulders := {}         # sym -> { node, cell, big }
var plate_marks := {}      # sym -> Node3D (glowing symbol, shown after reading)
var rubble: Node3D
var lever: Node3D
var door: Node3D
var door_body: StaticBody3D
var torches: Array = []    # [OmniLight3D, base energy]
var lead_light: OmniLight3D
var lead_glow: Dictionary
var progress_t := 0.0      # seconds since the last puzzle progress (a hint every HINT_EVERY)
var puzzle_t := 0.0        # total seconds spent in the chamber while it's unsolved (skip offered after SKIP_AFTER)
var hint_level := 0        # 0 = none yet, 1 = the general hint was said, 2+ = concrete next-move hints
var skip_offered := false
var push_ghost: Node3D     # glowing ring where the boulder in reach would stop
const HINT_EVERY := 30.0   # (Ebain 11/24: was 90)
const SKIP_AFTER := 180.0
var hinted_at := 0.0
var not_read_said := false
var in_side_room := false
var king: Unit
var trader: Unit
const SQUEAK_EASY_VIDEO := "res://assets/video/squeak_easy.ogv"
# Cave Cable TV episodes (Ebain 11/28: lip-synced videos, made like The Squeak Easy). E on the TV opens the cable
# player (cave_tv.gd CaveTV: live channels, flip with static, guide); its CHANNELS list names them.
const TV_EPISODES := [   # every Cave Cable TV video (CaveTV.CHANNELS names + numbers them). Ebain okayed all of these 11/29-30
	"res://assets/video/tv_weather.ogv",               # Ch 67 Dulbmeethus Weather (2:01)
	"res://assets/video/tv_cooking.ogv",               # Ch 23 Cookin' in de Bih with Skorn (1:10)
	"res://assets/video/tv_father.ogv",                # Ch 51 Metocin Mattias: You ARE the Father (2:32)
	"res://assets/video/tv_goblin_tank.ogv",           # Ch 76 Goblin Tank (3:49, incl. Ep 3 Mog-Condish commercial break)
	"res://assets/video/tv_rise_of_dulbmeethus.ogv",   # Ch 14 Rise of Dulbmeethus (4:24)
	"res://assets/video/tv_camp_days.ogv",             # Ch 29 The Camp Days (3:41)
	"res://assets/video/tv_chud_house_reckoning.ogv",  # Ch 42 The Chud House Reckoning (8:37)
	"res://assets/video/tv_on_some_rashaad_shi.ogv",   # Ch 88 On Some Rashaad Shi (1:08)
	"res://assets/video/tv_deloye_movie.ogv",          # Ch 19 Deloye Lore: The Movie (1:26)
	"res://assets/video/tv_sleep_sounds.ogv",          # Ch 99 Diddy Chud Sleep Sounds (1:31)
	"res://assets/video/tv_cops_chudmoor.ogv",         # Ch 31 Cops Chudmoor (1:04)
	"res://assets/video/tv_mtv_da_crib.ogv",           # Ch 64 Chudmoor Cribs (1:15)
	"res://assets/video/tv_chipotle.ogv",              # Ch 55 The Trio Goes to Chipotle (rendered from tv_chipotle.gd, 11/30)
	# (Ch 77 LIVE Goblin Tank Chudmoor Edition: vaulted 11/30, see cave_tv.gd)
]
var charis_slot: Unit            # Charis on a Cheddar Slot after his questline (f80.gd)
var crowd: Array[Unit] = []      # casino staff + guards (Units with meta "staff" = key in RS.STAFF)
var guards: Array[Unit] = []
var cracker_rat: Unit
var bouncer: Unit
var wheel_rat: Unit
var casino_lights: Array = []    # [Light3D, base energy]
var lights_on := true
var lights_out_t := 0.0          # seconds until the Wheel Rat's next accidental blackout
# visual polish pass (Ebain 11/28: reflections, real lighting, neon, chandeliers). All of it goes dark in a blackout.
var casino_emit: Array = []      # [StandardMaterial3D, base emission energy]
var casino_neon: Array = []      # [Label3D, base modulate (HDR, so it blooms)]
var chase_mats: Array = []       # 3 bulb materials; one is lit at a time = marquee chase lights
var chandeliers: Array = []      # sway pivots
var slot_tops: Array = []        # [material, phase] blinking lights on the Cheddar Slots
var casino_probe: ReflectionProbe
var buzz_sign: Label3D           # the POWER sign buzzes like cheap neon
var _glow_base := 1.2
var cracker_prop: Node3D
var shortcut_node: Node3D
var loot_nodes := []
var cave_amb: Node
var casino_music: AreaMusic
var arena_music: AreaMusic

func _configure() -> void:
	night = true
	light_dir = Vector3(0.2, 0.9, -0.3)
	clear_center = Vector2(999, 999)
	clear_radius = 0.1
	bounds = Rect2(-25, -61, 50, 103)
	subtitle = "Side Path — The Rat Cave"
	party_ids = ["skorn", "lykor", "xylo"]
	party_start = [LANDING, LANDING + Vector3(-1, 0, 1.4), LANDING + Vector3(1, 0, 1.4)]
	leader_id = "skorn"
	cam_locked = true
	zoom = 10.0
	cam_height = 0.62
	cam_look_h = 1.0
	checkpoint = LANDING
	talk = {
		"lykor": [{ "who": "lykor", "mood": "angry", "line": "It smells like cheese and bad decisions down here." }], # DRAFT
		"xylo": [{ "who": "xylo", "line": "Rats are mentioned in Deloye Lore exactly once. As a font." }], # DRAFT
		"skorn": [{ "who": "skorn", "mood": "smug", "line": "Best hole I ever fell in." }], # DRAFT
	}

# Cave light: very dark, everything is lit by the torches and the light around the leader.
func light_at(p: Vector3) -> Color:
	var col := Color(0.3, 0.28, 0.33)
	if p.x > 100.0:   # the Fight Club arena (its own lights: the Wheel Rat doesn't power it)
		col = Color(0.5, 0.42, 0.46)
	elif p.z < -10.6:   # the casino is lit (until the Wheel Rat stops running)
		col = Color(0.62, 0.55, 0.5) if lights_on else Color(0.08, 0.07, 0.09)
	for g in glows:
		var f: float = clamp(1.0 - p.distance_to(g["pos"]) / g["radius"], 0.0, 1.0)
		f = f * f * float(g["strength"].call())
		col = col.lerp(g["color"], clamp(f * 1.2, 0.0, 1.0)) + g["color"] * 0.25 * f
	return Color(min(col.r, 1.2), min(col.g, 1.15), min(col.b, 1.1))

# ================================================================ building the cave
var _rock: Material
var _rock_dark: Material

func _build_level() -> void:
	_rock = Models.mat("rock_wall_10", 3.0, Color(0.55, 0.5, 0.46))
	_rock_dark = Models.mat("dark_rock", 2.5, Color(0.72, 0.66, 0.6))
	# rock floor over the whole cave (hides the grass ground)
	var pm := PlaneMesh.new()
	pm.size = Vector2(36, 53)
	Util.add_mesh(self, pm, _rock_dark, Vector3(1.5, 0.012, 15.5))
	# --- walls. Walls between the camera and the party (south sides) are low lips with full-height collision.
	# landing chamber x -7..7, z 28..40
	_wall_x(-7.0, 28.0, 40.0)
	_wall_x(7.0, 28.0, 40.0)
	_wall_z(40.0, -7.0, 7.0, true)
	_wall_z(28.0, -7.0, -4.5)
	_wall_z(28.0, 4.5, 7.0)
	# tunnel x -4.5..4.5, z 3..28
	_wall_x(-4.5, 3.0, 28.0)
	_wall_x(4.5, 3.0, 28.0)
	# puzzle chamber x -7.5..7.5, z -10.4..3
	_wall_x(-7.5, -10.4, 3.0)
	_wall_x(7.5, -10.4, CRACK.z - 0.55)   # (the crack is a real gap in this wall: _build_puzzle fills it)
	_wall_x(7.5, CRACK.z + 0.55, 3.0)
	_wall_z(3.0, -7.5, -4.5, true)
	_wall_z(3.0, 4.5, 7.5, true)
	_wall_z(-10.4, -7.5, -1.6, false, 2.0)   # kept lowish: from the colony it's between the camera and you
	_wall_z(-10.4, 1.6, 7.5, false, 2.0)
	# the casino x -24..24, z -60..-10.4 (built in _build_casino; its south side is a low lip like the others)
	_wall_z(-10.4, -CX, -7.5, true)
	_wall_z(-10.4, 7.5, CX, true)
	# (Asar 11/25) from the chamber you could see the whole colony over that 2 m wall: a tall cap goes on top
	# (up to 6 m, over the door too) while you're on the chamber side; it hides once you're through, so the
	# low wall can't block the camera's view of you in the colony.
	seal_cap = Node3D.new()
	add_child(seal_cap)
	Models.block(seal_cap, Vector3(0, 4.6, -10.4), Vector3(15.0, 2.8, 1.0), _rock)
	Models.block(seal_cap, Vector3(-4.55, 2.6, -10.4), Vector3(5.9, 1.2, 1.0), _rock)
	Models.block(seal_cap, Vector3(4.55, 2.6, -10.4), Vector3(5.9, 1.2, 1.0), _rock)
	# side room (behind the crack) x 9..16, z -5..3
	_wall_x(16.0, -5.0, 3.0)
	_wall_z(-5.0, 7.5, 16.0)
	_wall_z(3.0, 7.5, 16.0, true)
	# rocks along the walls so they don't look like boxes
	var r := RandomNumberGenerator.new()
	r.seed = 911
	for k in 34:
		var p: Vector3
		match k % 5:
			0: p = Vector3(-6.4 * (1 if k % 2 else -1), 0, r.randf_range(29, 39))
			1: p = Vector3(3.9 * (1 if k % 2 else -1), 0, r.randf_range(5, 27))
			2, 3: p = Vector3(-6.4 * (1 if k % 2 else -1), 0, r.randf_range(29, 39))
			_: p = Vector3(-6.9, 0, r.randf_range(-9.5, 2.0))
		if p.distance_to(TUNNEL_OUT) < 2.5 or p.distance_to(SHORTCUT) < 2.5 or p.distance_to(CARVING) < 1.8 or p.distance_to(STALL) < 2.5:
			continue
		Models.place(self, "rock_07", p, r.randf() * TAU, r.randf_range(1.6, 2.6), false, Color(0.6, 0.55, 0.5))
	# --- landing: light coming down from the hole, a rope hanging out of reach, rubble from the floor that fell
	var shaft := SpotLight3D.new()
	shaft.light_color = Color(1.0, 0.92, 0.75)
	shaft.light_energy = 4.0
	shaft.spot_range = 14.0
	shaft.spot_angle = 18.0
	shaft.position = LANDING + Vector3(0, 10, -1.5)
	shaft.rotation.x = -PI / 2
	add_child(shaft)
	add_glow(LANDING + Vector3(0, 0.5, -1.5), Color(1.0, 0.9, 0.7), 4.0, func(): return 0.9, true)
	Models.block(self, LANDING + Vector3(0.3, 3.4, -1.5), Vector3(0.05, 4.0, 0.05), Models.mat("rough_linen", 0.5, Color(0.7, 0.6, 0.45)))
	for k in 6:
		Models.place(self, "rock_09", LANDING + Vector3(r.randf_range(-2.4, 2.4), 0, r.randf_range(-3, -0.2)), r.randf() * TAU, r.randf_range(0.8, 1.3), false, Color(0.72, 0.7, 0.64))
	_torch(Vector3(-6.6, 1.8, 31.0))
	_torch(Vector3(6.6, 1.8, 31.0))
	# --- the tunnel: torches, loot, some junk
	for z in [24.0, 16.0, 8.0]:
		_torch(Vector3(-4.1 if int(z) % 16 == 0 else 4.1, 1.8, z))
	for i in LOOT.size():
		var L: Array = LOOT[i]
		if L[0] == "crate":
			Models.place(self, "wooden_crate_01", L[1], 0.4, 1.0, true, Color(0.6, 0.52, 0.42))
		else:
			Models.place(self, "wine_barrel_01", L[1], 0.0, 0.8, true, Color(0.6, 0.5, 0.4))
			Models.place(self, "rusted_wheel_rim_01", L[1] + Vector3(-0.8, 0, 0.5), 1.2, 0.7)
		loot_nodes.append(_sparkle(L[1] + Vector3(0, 1.0, 0)))
	Models.place(self, "wooden_bucket_02", Vector3(-3.4, 0, 9.0), 0.0, 0.9)
	# --- the puzzle chamber
	_build_puzzle()
	# --- the casino
	_build_casino()
	_lead_light()

const CAVE_WALL_H := 6.0   # (Asar 11/29) as tall as the casino's walls, all the way from the landing

func _wall_x(x: float, z0: float, z1: float, low := false) -> void:
	var h := 0.7 if low else CAVE_WALL_H
	Models.block(self, Vector3(x, h / 2.0, (z0 + z1) / 2.0), Vector3(1.0, h, z1 - z0), _rock)
	Util.static_box(self, Vector3(x, 1.5, (z0 + z1) / 2.0), Vector3(1.0, 3.0, z1 - z0))

func _wall_z(z: float, x0: float, x1: float, low := false, h := CAVE_WALL_H) -> void:
	if low:
		h = 0.7
	Models.block(self, Vector3((x0 + x1) / 2.0, h / 2.0, z), Vector3(x1 - x0, h, 1.0), _rock)
	Util.static_box(self, Vector3((x0 + x1) / 2.0, 1.5, z), Vector3(x1 - x0, 3.0, 1.0))

func _torch(p: Vector3) -> void:
	var wood := Models.mat("weathered_planks", 0.5, Color(0.4, 0.3, 0.22))
	var stick := Models.block(self, p + Vector3(0, -0.35, 0), Vector3(0.09, 0.6, 0.09), wood)
	stick.rotation.z = 0.25 if p.x < 0 else -0.25
	var fl := Fx.flames(0.32)
	fl.position = p
	add_child(fl)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.62, 0.3)
	l.light_energy = 2.4
	l.omni_range = 9.5
	l.position = p + Vector3(0, 0.2, 0)
	add_child(l)
	var i := torches.size()
	torches.append([l, 2.4])
	add_glow(p - Vector3(0, 1.2, 0), Color(1.0, 0.68, 0.38), 6.5, func(): return 0.8 + 0.12 * sin(t * 9.0 + i * 1.7), true)

func _lead_light() -> void:
	lead_light = OmniLight3D.new()
	lead_light.light_color = Color(1.0, 0.85, 0.65)
	lead_light.light_energy = 1.5
	lead_light.omni_range = 7.5
	add_child(lead_light)
	lead_glow = { "pos": Vector3.ZERO, "color": Color(1.0, 0.86, 0.66), "radius": 4.0, "strength": func(): return 0.6, "strong": true }
	glows.append(lead_glow)

func _sparkle(p: Vector3) -> Node3D:
	var sp := CPUParticles3D.new()
	sp.amount = 6
	sp.lifetime = 1.2
	sp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sp.emission_sphere_radius = 0.35
	sp.gravity = Vector3(0, 0.3, 0)
	sp.initial_velocity_min = 0.05
	sp.initial_velocity_max = 0.2
	var qm := QuadMesh.new()
	qm.size = Vector2(0.07, 0.07)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_color = Color(1.0, 0.9, 0.4)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.material = m
	sp.mesh = qm
	add_child(sp)
	sp.global_position = p
	return sp

# ---------------------------------------------------------------- the Three Seals
func cell_pos(c: Vector2i) -> Vector3:
	return PZ + Vector3((c.x - 3) * CELL, 0, (c.y - 2.5) * CELL)

func _build_puzzle() -> void:
	var stone := Models.mat("monastery_stone_floor", 1.6, Color(0.6, 0.57, 0.52))
	# the worn floor area the boulders slide on (raised lip around it)
	Models.block(self, PZ + Vector3(0, 0.02, 0), Vector3(COLS * CELL, 0.04, ROWS * CELL), stone)
	for c in COLS:
		for rr in ROWS:
			if (c + rr) % 2 == 0:
				Models.block(self, cell_pos(Vector2i(c, rr)) + Vector3(0, 0.045, 0), Vector3(CELL - 0.08, 0.01, CELL - 0.08), Models.mat("slate_floor_02", 1.6, Color(0.55, 0.53, 0.5)))
	# pillars (stalagmites)
	for pc in PILLARS:
		var n := Models.place(self, "rock_07", cell_pos(pc), float(pc.x * 7 + pc.y), 1.0, false, Color(0.62, 0.58, 0.52))
		var box := Models.aabb(n)
		var s := 1.2 / maxf(0.01, maxf(box.size.x, box.size.z))
		n.scale = Vector3(s, s * 2.4, s)
		Util.static_cyl(self, cell_pos(pc), 0.62, 3.0)
	# plates (worn smooth: the symbols only glow once Xylo reads the carving)
	for sym in PLATES:
		var pp := cell_pos(PLATES[sym])
		Models.cylinder(self, pp, 0.66, 0.62, 0.06, Models.mat("marble_tiles", 1.0, Color(0.7, 0.68, 0.62)), 24)
		var mark := Node3D.new()
		mark.position = pp + Vector3(0, 0.08, 0)
		add_child(mark)
		var ring := Util.mat(Color(1.0, 0.8, 0.35))
		ring.emission_enabled = true
		ring.emission = Color(1.0, 0.7, 0.3)
		ring.emission_energy_multiplier = 1.6
		var tm := TorusMesh.new()
		tm.inner_radius = 0.5
		tm.outer_radius = 0.6
		Util.add_mesh(mark, tm, ring, Vector3.ZERO)
		var lbl := Label3D.new()
		lbl.text = B_NAME[sym].to_upper()
		lbl.font_size = 64
		lbl.pixel_size = 0.006
		lbl.outline_size = 10
		lbl.modulate = Color("#ffd27a")
		lbl.rotation = Vector3(-PI / 2, 0, 0)
		lbl.position = Vector3(0, 0.02, 0)
		mark.add_child(lbl)
		var pl := OmniLight3D.new()
		pl.light_color = Color(1.0, 0.75, 0.35)
		pl.light_energy = 0.8
		pl.omni_range = 2.2
		pl.position = Vector3(0, 0.5, 0)
		mark.add_child(pl)
		mark.visible = false
		plate_marks[sym] = mark
	# boulders, each with its symbol on top
	for sym in B_START:
		var big: bool = sym == "spoon"
		var root := Node3D.new()
		add_child(root)
		var rock := Models.place(root, "rock_07", Vector3.ZERO, float(sym.length()), 1.0, false, Color(0.5, 0.46, 0.42) if big else Color(0.68, 0.64, 0.58))
		var box := Models.aabb(rock)
		var size := 1.5 if big else 1.25
		var sc := size / maxf(0.01, maxf(box.size.x, box.size.z))
		rock.scale = Vector3(sc, sc * 0.9, sc)
		rock.position.y = -box.position.y * sc * 0.9
		var top := box.size.y * sc * 0.9
		match sym:
			"bowl":   # a lotion bottle with a pump (Lykor's)
				var bottle := Util.mat(Color(0.95, 0.93, 0.9))
				bottle.roughness = 0.35
				Models.cylinder(root, Vector3(0, top - 0.04, 0), 0.13, 0.12, 0.42, bottle, 20)
				var lab := Util.mat(Color(1.0, 0.55, 0.75))
				Models.cylinder(root, Vector3(0, top + 0.06, 0), 0.135, 0.125, 0.18, lab, 20)
				Models.cylinder(root, Vector3(0, top + 0.38, 0), 0.04, 0.04, 0.1, Util.mat(Color(0.9, 0.9, 0.92)), 10)
				Models.block(root, Vector3(0.06, top + 0.47, 0), Vector3(0.16, 0.04, 0.05), Util.mat(Color(0.9, 0.9, 0.92)))
			"book":
				Models.block(root, Vector3(0, top + 0.06, 0), Vector3(0.5, 0.12, 0.38), Models.mat("fabric_leather_01", 0.5, Color(0.55, 0.15, 0.12)))
				Models.block(root, Vector3(0.02, top + 0.06, 0), Vector3(0.47, 0.1, 0.36), Util.mat(Color(0.92, 0.88, 0.78)))
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(size * 0.95, 2.0, size * 0.95)
		cs.shape = bs
		cs.position.y = 1.0
		body.add_child(cs)
		root.add_child(body)
		var tag := Label3D.new()   # joke label
		tag.text = { "spoon": "Boulder (BIG) (Skorn Only)", "book": "Boulder (Reads) (Xylo Only)", "bowl": "Boulder (Moisturized) (Lykor Only)" }[sym]   # DRAFT
		tag.font_size = 30
		tag.pixel_size = 0.0065
		tag.outline_size = 8
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.modulate = Color("#ffcf9a")
		tag.position = Vector3(0, top + 0.6, 0)
		tag.no_depth_test = true
		root.add_child(tag)
		boulders[sym] = { "node": root, "cell": B_START[sym], "big": big }
		root.global_position = cell_pos(B_START[sym])
	# rubble in front of the alcove boulder (the lever drops it)
	rubble = Node3D.new()
	add_child(rubble)
	for k in 5:
		Models.place(rubble, "rock_09", cell_pos(B_START["bowl"]) + Vector3(-0.7 + (k % 2) * 0.3, 0.1 * (k / 2), -0.9 + k * 0.45), k * 1.1, 1.2, false, Color(0.62, 0.58, 0.52))
	var rb := StaticBody3D.new()
	var rcs := CollisionShape3D.new()
	var rbs := BoxShape3D.new()
	rbs.size = Vector3(1.0, 2.0, 2.4)
	rcs.shape = rbs
	rcs.position = cell_pos(B_START["bowl"]) + Vector3(-0.7, 1.0, 0)
	rb.add_child(rcs)
	rubble.add_child(rb)
	# the crack in the east wall + the side room with the lever
	var dark := Util.mat(Color(0.0, 0.0, 0.0))
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# (Asar 11/28 + 11/29) the crack is a real 3D slit in the wall (flush with it, readable from any camera angle):
	# jagged rock either side of a narrow zigzag gap you can see the side room's torchlight through
	var leak := StandardMaterial3D.new()
	leak.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	leak.albedo_color = Color(1.0, 0.62, 0.25)
	var zig := [0.0, 0.06, -0.05, 0.08, -0.03, 0.05, -0.05, 0.02]
	var wid := [0.42, 0.38, 0.34, 0.36, 0.3, 0.26, 0.2, 0.12]
	var gap_half := 0.55
	var wx := 7.5   # the wall's centre line (faces at 7.0 and 8.0)
	for k in 8:
		var y := 0.15 + k * 0.3
		var cz: float = CRACK.z + zig[k]
		var w: float = wid[k]
		var left := (cz - w / 2.0) - (CRACK.z - gap_half)
		var right := (CRACK.z + gap_half) - (cz + w / 2.0)
		Models.block(self, Vector3(wx + 0.03 * (k % 2), y, CRACK.z - gap_half + left / 2.0), Vector3(1.0, 0.31, left), _rock)
		Models.block(self, Vector3(wx - 0.03 * (k % 2), y, CRACK.z + gap_half - right / 2.0), Vector3(1.0, 0.31, right), _rock)
		for sz in [-1.0, 1.0]:   # warm light catching the slit's edges
			Models.block(self, Vector3(7.02, y, cz + sz * (w / 2.0 - 0.015)), Vector3(0.05, 0.3, 0.03), leak, 0.0)
	Models.block(self, Vector3(wx, (2.55 + CAVE_WALL_H) / 2.0, CRACK.z), Vector3(1.0, CAVE_WALL_H - 2.55, gap_half * 2.0), _rock)   # above it
	for k in 5:   # jutting lips so the crack has a silhouette from the side
		var lz := CRACK.z + (-1.0 if k % 2 == 0 else 1.0) * (0.3 + 0.04 * k)
		var lip := Models.block(self, Vector3(6.93, 0.4 + k * 0.45, lz), Vector3(0.18, 0.35, 0.16), _rock)
		lip.rotation = Vector3(0.3 * k, 0.5 * k, 0.2)
	Util.static_box(self, Vector3(wx, 1.5, CRACK.z), Vector3(1.0, 3.0, gap_half * 2.0))   # only Lykor gets through (crack_in)
	for k in 3:   # rubble from the crack
		var rk := Models.block(self, CRACK + Vector3(-0.9 - k * 0.25, 0.08 + 0.04 * (k % 2), -0.5 + k * 0.45), Vector3(0.3, 0.16 + 0.06 * k, 0.26), _rock)
		rk.rotation.y = k * 0.9
	var cl := OmniLight3D.new()
	cl.light_color = Color(1.0, 0.6, 0.25)
	cl.light_energy = 1.6
	cl.omni_range = 3.4
	cl.position = CRACK + Vector3(-0.8, 1.0, 0)
	add_child(cl)
	add_glow(CRACK + Vector3(-0.8, 1.0, 0), Color(1.0, 0.62, 0.3), 2.6, func(): return 0.7, true)
	var dust := _sparkle(CRACK + Vector3(-0.8, 1.1, 0))
	dust.amount = 10
	dust.emission_sphere_radius = 0.6
	_torch(Vector3(15.6, 1.8, -1.0))
	lever = Node3D.new()
	lever.position = LEVER_POS
	add_child(lever)
	Models.block(lever, Vector3(0, 0.4, 0), Vector3(0.5, 0.8, 0.5), _rock)
	var arm := Models.block(lever, Vector3(0, 1.1, 0), Vector3(0.08, 0.8, 0.08), Models.mat("rusty_metal_02", 0.5))
	arm.rotation.z = 0.5
	lever.set_meta("arm", arm)
	# the carving on the west wall
	var slab := Models.block(self, CARVING + Vector3(0.05, 1.6, 0), Vector3(0.12, 1.6, 2.4), Models.mat("medieval_blocks_05", 1.0, Color(0.7, 0.66, 0.6)))
	slab.name = "Carving"
	var runes := Label3D.new()
	runes.text = "<o>  =|=  ]-[\n~~ ^^ ~~ vv ~~"
	runes.font_size = 56
	runes.pixel_size = 0.006
	runes.modulate = Color(0.25, 0.2, 0.15)
	runes.rotation.y = PI / 2
	runes.position = CARVING + Vector3(0.13, 1.7, 0)
	add_child(runes)
	wood_sign("sign_seals_rope", "RESET\n(PULL)", ROPE + Vector3(0, 1.2, -0.3), 0.0, 0.9, 0.46, true)   # DRAFT
	Models.block(self, ROPE + Vector3(0.6, 1.8, -0.2), Vector3(0.05, 3.2, 0.05), Models.mat("rough_linen", 0.5, Color(0.7, 0.6, 0.45)))
	_torch(Vector3(-7.0, 1.8, -8.0))
	_torch(Vector3(7.0, 1.8, -8.0))
	_torch(Vector3(-7.0, 1.8, 1.0))
	# the sealed rat door
	door = Node3D.new()
	door.position = DOOR
	add_child(door)
	Models.block(door, Vector3(0, 1.6, 0), Vector3(3.2, 3.2, 0.6), Models.mat("castle_brick_07", 1.2, Color(0.55, 0.5, 0.45)))
	# (no sign on the door any more: Asar 11/25)
	door_body = StaticBody3D.new()
	var dcs := CollisionShape3D.new()
	var dbs := BoxShape3D.new()
	dbs.size = Vector3(3.2, 3.0, 0.8)
	dcs.shape = dbs
	dcs.position = Vector3(0, 1.5, 0)
	door_body.add_child(dcs)
	door.add_child(door_body)
	# where the boulder you're next to would stop (Ebain 11/24: the puzzle was hard to read)
	push_ghost = Node3D.new()
	add_child(push_ghost)
	var gm := Util.mat(Color(0.6, 0.9, 1.0, 0.8))
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gm.emission_enabled = true
	gm.emission = Color(0.5, 0.85, 1.0)
	gm.emission_energy_multiplier = 1.4
	var gt := TorusMesh.new()
	gt.inner_radius = 0.55
	gt.outer_radius = 0.66
	Util.add_mesh(push_ghost, gt, gm, Vector3(0, 0.1, 0))
	var arrow := Label3D.new()
	arrow.text = "stops here"
	arrow.font_size = 30
	arrow.pixel_size = 0.006
	arrow.outline_size = 8
	arrow.modulate = Color("#9fe3ff")
	arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	arrow.no_depth_test = true
	arrow.position = Vector3(0, 0.6, 0)
	push_ghost.add_child(arrow)
	push_ghost.visible = false

func _free(c: Vector2i, moving: String) -> bool:
	if c.x < 0 or c.x >= COLS or c.y < 0 or c.y >= ROWS:
		return false
	if PILLARS.has(c):
		return false
	for s in boulders:
		if s != moving and boulders[s]["cell"] == c:
			return false
	return true

# Where a boulder pushed in `dir` would stop (slides until something stops it)
func slide_target(sym: String, dir: Vector2i) -> Vector2i:
	var c: Vector2i = boulders[sym]["cell"]
	while _free(c + dir, sym):
		c += dir
	return c

func push(sym: String, dir: Vector2i) -> bool:
	var b: Dictionary = boulders[sym]
	var to := slide_target(sym, dir)
	if to == b["cell"]:
		show_toast("It won't slide that way.", 1.4)   # DRAFT
		return false
	var steps: int = absi(to.x - b["cell"].x) + absi(to.y - b["cell"].y)
	b["cell"] = to
	progress_t = 0.0
	hint_level = mini(hint_level, 1)   # progress: next hint is about the new state
	not_read_said = false
	var from_pos: Vector3 = b["node"].global_position
	play_sound("sfx_door", -6.0, 0.45)   # the grind
	play_sound("sfx_door", -9.0, 0.3)    # + a deeper rumble under it (Batch 4)
	_puzzle_burst(from_pos, Color(0.62, 0.55, 0.45), 18, false)
	var tw := create_tween()
	tw.tween_property(b["node"], "global_position", cell_pos(to), 0.13 * steps).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	shake = 0.22
	play_sound("cmb_hit_big", -5.0, 0.55)   # THUD
	_puzzle_burst(cell_pos(to), Color(0.66, 0.58, 0.48), 34, false)
	if to == PLATES[sym]:   # on its own plate: the rune chimes and sparks
		play_sound("sfx_bell", -6.0, 1.5 if Game.flag("sealsRead") else 1.2)
		_puzzle_burst(cell_pos(to) + Vector3(0, 0.3, 0), Color(1.0, 0.82, 0.4), 26, true)
		if plate_marks.has(sym) and plate_marks[sym].visible:
			hop(plate_marks[sym], 0.25)
	for u in party:   # nobody gets stuck inside a boulder
		if Vector2(u.global_position.x - b["node"].global_position.x, u.global_position.z - b["node"].global_position.z).length() < 0.95:
			u.global_position = leader.global_position if u != leader else leader.global_position - Vector3(dir.x, 0, dir.y) * 1.2
	return true

# Dust (a boulder grinding off / thudding down) or sparks (a rune lighting up). One-shot, frees itself.
func _puzzle_burst(at: Vector3, col: Color, amount: int, sparks: bool) -> void:
	var p := CPUParticles3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * (0.07 if sparks else 0.28)   # size the mesh itself (scale_amount is ignored on some renderers)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	if sparks:
		m.emission_enabled = true
		m.emission = col
		m.emission_energy_multiplier = 3.0
	qm.material = m
	p.mesh = qm
	p.amount = amount
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 0.7 if sparks else 1.3
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	p.emission_ring_radius = 0.7
	p.emission_ring_inner_radius = 0.4
	p.emission_ring_height = 0.1
	p.emission_ring_axis = Vector3.UP
	p.direction = Vector3.UP
	p.spread = 70.0 if sparks else 85.0
	p.initial_velocity_min = 2.5 if sparks else 0.4
	p.initial_velocity_max = 4.5 if sparks else 1.3
	p.gravity = Vector3(0, -7.0, 0) if sparks else Vector3(0, 0.15, 0)
	p.damping_min = 0.0 if sparks else 0.6
	p.damping_max = 0.5 if sparks else 1.2
	var g := Gradient.new()
	g.set_color(0, Color(col.r, col.g, col.b, 0.85))
	g.set_color(1, Color(col.r, col.g, col.b, 0.0))
	p.color_ramp = g
	add_child(p)
	p.global_position = at + Vector3(0, 0.1, 0)
	p.emitting = true
	get_tree().create_timer(p.lifetime + 0.4).timeout.connect(p.queue_free)

func all_on_plates() -> bool:
	for s in boulders:
		if boulders[s]["cell"] != PLATES[s]:
			return false
	return true

func _apply_puzzle_state() -> void:
	if Game.flag("sealsSolved"):
		for s in boulders:
			boulders[s]["cell"] = PLATES[s]
	elif Game.flag("sealsLever") and boulders["bowl"]["cell"] == B_START["bowl"]:
		boulders["bowl"]["cell"] = BOWL_ROLLED
	for s in boulders:
		boulders[s]["node"].global_position = cell_pos(boulders[s]["cell"])
	rubble.visible = not Game.flag("sealsLever")
	if Game.flag("sealsLever"):
		for b in rubble.find_children("*", "StaticBody3D", true, false):
			b.queue_free()
		(lever.get_meta("arm") as Node3D).rotation.z = -0.5
	for s in plate_marks:
		plate_marks[s].visible = Game.flag("sealsRead")
	if Game.flag("sealsSolved"):
		door.position.y = -3.3
		if is_instance_valid(door_body):
			door_body.queue_free()

# ---------------------------------------------------------------- the Rat Hawk Casino (Asar 11/27)
var _gold: StandardMaterial3D

# A Poly Haven model scaled to a height (m). Optional collision box around it.
func _prop(id: String, pos: Vector3, yaw: float, height: float, collide := false, tint := Color.WHITE) -> Node3D:
	var n := Models.place(self, id, pos, yaw, 1.0, false, tint)
	var box := Models.aabb(n)
	var sc := height / maxf(0.01, box.size.y)
	n.scale = Vector3.ONE * sc
	n.position.y = pos.y - box.position.y * sc   # bottom of the model at pos.y (some models hang from their origin)
	if collide:
		Util.static_box(self, n.global_transform * box.get_center(), box.size * sc, yaw)
	return n

func _gold_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#d4a640")
	m.metallic = 1.0
	m.roughness = 0.22
	return m

func _glow_mat(c: Color, e := 2.0) -> StandardMaterial3D:
	var m := Util.mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	casino_emit.append([m, e])
	return m

func _clight(pos: Vector3, col: Color, energy: float, rng: float, glow_r := 0.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy * 1.2
	l.omni_range = rng * 1.3
	l.position = pos
	add_child(l)
	casino_lights.append([l, energy * 1.2])
	if glow_r > 0.0:
		add_glow(Vector3(pos.x, 1.0, pos.z), col, glow_r, func(): return 0.75 if lights_on else 0.02, true)
	return l

func _cwall_x(x: float, z0: float, z1: float, wall: Material) -> void:
	var h := 6.0
	Models.block(self, Vector3(x, h / 2.0, (z0 + z1) / 2.0), Vector3(1.0, h, z1 - z0), wall)
	Util.static_box(self, Vector3(x, 1.5, (z0 + z1) / 2.0), Vector3(1.0, 3.0, z1 - z0))
	var inner := x - signf(x) * 0.52
	Models.block(self, Vector3(inner, 0.15, (z0 + z1) / 2.0), Vector3(0.06, 0.3, z1 - z0), _gold)
	Models.block(self, Vector3(inner, 4.2, (z0 + z1) / 2.0), Vector3(0.06, 0.12, z1 - z0), _gold)

func _cwall_z(z: float, x0: float, x1: float, wall: Material) -> void:
	var h := 6.0
	Models.block(self, Vector3((x0 + x1) / 2.0, h / 2.0, z), Vector3(x1 - x0, h, 1.0), wall)
	Util.static_box(self, Vector3((x0 + x1) / 2.0, 1.5, z), Vector3(x1 - x0, 3.0, 1.0))
	Models.block(self, Vector3((x0 + x1) / 2.0, 0.15, z + 0.52), Vector3(x1 - x0, 0.3, 0.06), _gold)
	Models.block(self, Vector3((x0 + x1) / 2.0, 4.2, z + 0.52), Vector3(x1 - x0, 0.12, 0.06), _gold)

# ---------------------------------------------------------------- casino visual polish (Ebain 11/28)
# Reflections (glossy marble + a box-projected probe + SSR on High), real lighting (spot pools on the tables, chandelier
# shadows on High, sconce + neon color spill), neon (HDR signs that bloom, tube frames, wall strips, chase bulbs) and
# big swaying chandeliers. Everything registers in casino_lights / casino_emit / casino_neon so the Wheel Rat's
# blackout kills it all.
func _emit_mat(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.7)   # shaded on purpose: unshaded would stay lit in a blackout
	m.roughness = 0.4
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = e
	casino_emit.append([m, e])
	return m

# A neon tube between two points (thin emissive cylinder).
func _tube(a: Vector3, b: Vector3, m: Material, r := 0.035) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = a.distance_to(b)
	cm.radial_segments = 6
	var mi := Util.add_mesh(self, cm, m, (a + b) / 2.0)
	var d := (b - a).normalized()
	if absf(d.dot(Vector3.UP)) < 0.999:
		mi.basis = Basis(Quaternion(Vector3.UP, d))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# A neon rectangle (w x h) flat against a wall. `right` = the wall's along direction.
func _neon_frame(c: Vector3, right: Vector3, w: float, h: float, col: Color, e := 3.0) -> void:
	var m := _emit_mat(col, e)
	var up := Vector3.UP * h / 2.0
	var rt := right * w / 2.0
	var pts := [c - rt - up, c + rt - up, c + rt + up, c - rt + up]
	for k in 4:
		_tube(pts[k], pts[(k + 1) % 4], m)
	var m2 := _emit_mat(col.lerp(Color.WHITE, 0.35), e * 0.8)   # a thinner tube inside: double-line neon
	var up2 := Vector3.UP * (h / 2.0 - 0.12)
	var rt2 := right * (w / 2.0 - 0.12)
	var pts2 := [c - rt2 - up2, c + rt2 - up2, c + rt2 + up2, c - rt2 + up2]
	for k in 4:
		_tube(pts2[k], pts2[(k + 1) % 4], m2, 0.02)

func _neon_label(l: Label3D, col: Color, e := 2.4) -> void:
	l.modulate = Color(col.r * e, col.g * e, col.b * e, 1.0)
	l.outline_modulate = Color(col.r * 0.35, col.g * 0.25, col.b * 0.25, 0.9)
	l.shaded = false
	l.double_sided = true
	casino_neon.append([l, l.modulate])

func _spot(pos: Vector3, col: Color, energy: float, rng: float, angle: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.spot_range = rng
	l.spot_angle = angle
	l.spot_angle_attenuation = 0.6
	l.position = pos
	l.rotation.x = -PI / 2
	add_child(l)
	casino_lights.append([l, energy])
	return l

func _casino_polish() -> void:
	var q := Game.quality
	# --- reflections: one box-projected probe over the whole room (rendered once; SSR adds the moving stuff on High)
	if q >= 1:
		casino_probe = ReflectionProbe.new()
		casino_probe.size = Vector3(CX * 2.0, 10.0, -10.4 - CZ_BACK)
		casino_probe.position = Vector3(0, 5.0, (CZ_BACK - 10.4) / 2.0)
		casino_probe.origin_offset = Vector3(0, -3.5, 0)
		casino_probe.box_projection = true
		casino_probe.interior = true
		casino_probe.enable_shadows = q >= 2
		casino_probe.update_mode = ReflectionProbe.UPDATE_ONCE
		add_child(casino_probe)
	# --- chandeliers: bigger, higher, on chains into the dark, glowing bulbs, a slow sway, real shadows on High
	var chs := ["Chandelier_01", "Chandelier_02", "Chandelier_03", "Chandelier_02", "Chandelier_01"]
	var spots := [Vector3(0, 0, -18.0), Vector3(0, 0, -28.0), Vector3(0, 0, -38.0), Vector3(-7.5, 0, -24.0), Vector3(7.5, 0, -32.0)]
	var chain := _gold_mat()
	chain.roughness = 0.45
	var bulb := _emit_mat(Color(1.0, 0.86, 0.6), 4.0)
	for k in spots.size():
		var big := k < 3
		var hgt := 2.1 if big else 1.6
		var bottom := 5.6 if big else 5.8   # above the camera's line of sight (3.5 blocked the Cage)
		var top_y := 11.0
		var pivot := Node3D.new()
		pivot.position = Vector3(spots[k].x, top_y, spots[k].z)
		add_child(pivot)
		var n := _prop(chs[k], Vector3(spots[k].x, bottom, spots[k].z), k * 0.6, hgt)
		n.reparent(pivot)
		Models.cylinder(pivot, Vector3(0, bottom + hgt - 0.1 - top_y, 0), 0.03, 0.03, top_y - bottom - hgt + 0.1, chain, 6)
		var bb := Models.aabb(n)
		var rad := maxf(0.35, bb.size.x * n.scale.x * 0.36)
		for b in 10:
			var ang := b * TAU / 10.0
			var sm := SphereMesh.new()
			sm.radius = 0.07
			sm.height = 0.14
			sm.radial_segments = 8
			sm.rings = 4
			var mi := Util.add_mesh(pivot, sm, bulb, Vector3(cos(ang) * rad, bottom + hgt * 0.42 - top_y, sin(ang) * rad))
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.6)
		l.light_energy = 4.6 if big else 3.0
		l.omni_range = 15.0 if big else 11.0
		l.omni_attenuation = 1.4
		l.position = Vector3(0, bottom + 0.5 - top_y, 0)
		l.shadow_enabled = q >= 2 and big
		l.shadow_bias = 0.08
		l.light_size = 0.3
		l.light_volumetric_fog_energy = 1.6
		pivot.add_child(l)
		casino_lights.append([l, l.light_energy])
		pivot.set_meta("body", Vector3(spots[k].x, bottom + hgt * 0.5, spots[k].z))
		pivot.set_meta("rad", rad + 0.5)
		add_glow(Vector3(spots[k].x, 1.0, spots[k].z), Color(1.0, 0.86, 0.62), 8.0 if big else 6.0, func(): return 0.75 if lights_on else 0.02, true)
		chandeliers.append(pivot)
	# --- pools of light on the gaming tables + the Cage counter (spotlights from the dark ceiling)
	for tb in TABLES:
		_spot(tb[1] + Vector3(0, 6.0, 0), Color(1.0, 0.9, 0.72), 6.0, 9.0, 20.0)
	_spot(CAGE + Vector3(0, 6.0, 2.2), Color(1.0, 0.85, 0.55), 5.0, 8.0, 24.0)
	_spot(BAR_C + Vector3(0, 6.0, 0.5), Color(1.0, 0.7, 0.45), 5.0, 8.0, 28.0)    # the bar
	# --- the wall sconces finally give off light
	for z in [-22.0, -44.0]:
		for sx in [-1.0, 1.0]:
			var sp := Vector3((CX - 0.85) * sx, 3.15, z)
			var sm := SphereMesh.new()
			sm.radius = 0.08
			sm.height = 0.16
			Util.add_mesh(self, sm, bulb, sp)
			_clight(sp + Vector3(-0.3 * sx, 0, 0), Color(1.0, 0.75, 0.45), 1.2, 4.5)
	# --- neon: every casino sign blooms, plus tube frames around the big ones
	for c in get_children():
		if c is Label3D and c.position.z < -11.0:
			var col: Color = c.modulate
			_neon_label(c, col, 2.2)
			if c.text == "POWER":
				buzz_sign = c
	var pink := Color(1.0, 0.25, 0.6)
	var cyan := Color(0.25, 0.85, 1.0)
	var gold := Color(1.0, 0.75, 0.3)
	var back := CZ_BACK + 0.56
	# the big marquee over the VIP balcony
	var mq := Label3D.new()
	mq.text = "RAT HAWK CASINO"
	mq.font_size = 120
	mq.pixel_size = 0.012
	mq.outline_size = 18
	mq.position = Vector3(0, 6.0, back + 0.05)
	add_child(mq)
	_neon_label(mq, Color(1.0, 0.82, 0.3), 2.8)
	_neon_frame(Vector3(0, 6.0, back + 0.02), Vector3.RIGHT, 15.5, 1.4, pink, 3.2)
	_neon_frame(Vector3(0, 4.45, back + 0.02), Vector3.RIGHT, 3.2, 1.0, cyan, 3.0)         # VIP
	_neon_frame(Vector3(BAR_C.x, 3.0, back + 0.02), Vector3.RIGHT, 6.0, 1.0, pink, 2.6)        # THE CRUMB BAR (lined up with the bar: Asar 11/29)
	_neon_frame(Vector3(CX - 0.56, 3.4, -17.4), Vector3.FORWARD, 8.0, 1.2, pink, 3.0)        # CHEDDAR SLOTS
	_neon_frame(Vector3(CX - 0.56, 5.2, WHEEL_C.z), Vector3.FORWARD, 5.0, 1.3, cyan, 2.6)        # CHEESE WHEEL
	# a neon strip along the top of the walls (pink west, cyan east, gold at the back) + a little color spill
	var strip_y := 4.55
	_tube(Vector3(-CX + 0.56, strip_y, -10.6), Vector3(-CX + 0.56, strip_y, CZ_BACK + 0.6), _emit_mat(pink, 3.0), 0.03)
	_tube(Vector3(CX - 0.56, strip_y, -10.6), Vector3(CX - 0.56, strip_y, CZ_BACK + 0.6), _emit_mat(cyan, 3.0), 0.03)
	_tube(Vector3(-CX + 0.6, strip_y, back + 0.02), Vector3(CX - 0.6, strip_y, back + 0.02), _emit_mat(gold, 3.0), 0.03)
	for z in [-18.0, -34.0, -50.0]:
		_clight(Vector3(-CX + 1.4, 4.0, z), pink, 0.9, 7.0)
		_clight(Vector3(CX - 1.4, 4.0, z), cyan, 0.9, 7.0)
	# --- marquee chase bulbs along the balcony edge and around the big sign
	for k in 3:
		chase_mats.append(_emit_mat(Color(1.0, 0.88, 0.55), 0.6))
	var bulbs: Array = []
	for k in 35:
		bulbs.append(Vector3(-8.4 + k * 0.49, BALCONY_H - 0.06, BALCONY_Z + 0.14))
	for k in 33:
		var x := -8.0 + k * 0.5
		bulbs.append(Vector3(x, 6.85, back + 0.06))
		bulbs.append(Vector3(x, 5.15, back + 0.06))
	for i in bulbs.size():
		var sm := SphereMesh.new()
		sm.radius = 0.055
		sm.height = 0.11
		sm.radial_segments = 8
		sm.rings = 4
		var mi := Util.add_mesh(self, sm, chase_mats[i % 3], bulbs[i])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# --- a blinking light on top of every slot machine
	var spots_s: Array = get_meta("slot_spots", [])
	for k in spots_s.size():
		var p: Vector3 = spots_s[k][0] + Vector3(0, SLOT_H + 0.06, 0)
		var m := _emit_mat([Color(1.0, 0.2, 0.2), Color(1.0, 0.8, 0.2), Color(0.3, 0.9, 1.0)][k % 3], 3.0)
		Models.cylinder(self, p, 0.12, 0.08, 0.16, m, 10)
		slot_tops.append([m, randf() * TAU])

# Neon + bulbs + chandeliers come alive (called every frame while you're near the casino).
func _casino_fx() -> void:
	_chandelier_clear()
	if not lights_on:
		return
	var step := int(t * 6.0) % 3
	for k in chase_mats.size():
		(chase_mats[k] as StandardMaterial3D).emission_energy_multiplier = 5.0 if k == step else 0.4
	for i in chandeliers.size():
		var pv: Node3D = chandeliers[i]
		pv.rotation.z = sin(t * 0.55 + i * 1.3) * 0.01
		pv.rotation.x = sin(t * 0.43 + i * 2.1) * 0.008
	for st in slot_tops:
		(st[0] as StandardMaterial3D).emission_energy_multiplier = 3.5 if sin(t * 4.0 + st[1]) > 0.2 else 0.3
	var buzz := 1.0 if fmod(t, 7.3) > 0.18 else 0.25   # one sign buzzes now and then, like real neon
	if buzz_sign:
		var c := Color(1.0, 0.88, 0.29) * 2.2
		buzz_sign.modulate = Color(c.r * buzz, c.g * buzz, c.b * buzz, 1.0)

# A chandelier that the camera sits in, or that hangs between the camera and what it looks at (the King meeting on
# the carpet: Batch 4), hides its body + chain; its light keeps shining.
func _chandelier_clear() -> void:
	if cam == null:
		return
	var a: Vector3 = cam.global_position
	var b: Vector3 = cam_target + Vector3(0, cam_look_h, 0)
	for pv in chandeliers:
		var c: Vector3 = (pv as Node3D).get_meta("body", Vector3.ZERO)
		var ab := b - a
		var u := clampf((c - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		var hide: bool = (a + ab * u).distance_to(c) < float(pv.get_meta("rad", 1.2))
		for ch in (pv as Node3D).get_children():
			if ch is Node3D and not ch is Light3D:
				(ch as Node3D).visible = not hide

# Blackout: every light, emissive and neon sign on/off.
func _casino_power(on: bool) -> void:
	for L in casino_lights:
		(L[0] as Light3D).light_energy = L[1] if on else 0.0
	for e in casino_emit:
		(e[0] as StandardMaterial3D).emission_energy_multiplier = e[1] if on else 0.0
	for n in casino_neon:
		var c: Color = n[1]
		(n[0] as Label3D).modulate = c if on else Color(c.r * 0.04, c.g * 0.04, c.b * 0.04, 1.0)

# A slot machine (Ebain's Cheddar Slots model) + its stool. yaw = which way the screen faces.
func _slot_machine(p: Vector3, yaw: float, _cab: Material, _k: int) -> void:
	Models.wangp(self, "cheddar_slots", p, yaw, SLOT_H)   # Ebain's WanGP model (11/28); +Z = the screen side
	var stool_p := p + Vector3(sin(yaw), 0, cos(yaw)) * 1.0
	_prop("bar_chair_round_01", Vector3(stool_p.x, 0, stool_p.z), yaw, 0.75, false, Color(0.5, 0.6, 1.0))
	Util.static_box(self, p + Vector3(0, 1.0, 0), Vector3(0.95, 2.0, 0.95), yaw)

func _build_casino() -> void:
	_gold = _gold_mat()
	var marble: StandardMaterial3D = Models.mat("marble_01", 3.0, Color(0.8, 0.79, 0.78)).duplicate()
	marble.roughness = 0.22   # polished: the probe + SSR show the chandeliers and neon in it
	marble.clearcoat_enabled = true
	marble.clearcoat = 0.7
	marble.clearcoat_roughness = 0.08
	var wall := Models.mat("grey_cartago_03", 3.0, Color(0.62, 0.55, 0.5))
	var carpet := Models.mat("floral_jacquard", 1.4, Color(0.75, 0.12, 0.14))
	var felt := Models.mat("scuba_suede", 1.0, Color(0.12, 0.45, 0.2))
	var dark_wood := Models.mat("weathered_planks", 1.0, Color(0.35, 0.2, 0.14))
	var mid_z := (CZ_BACK + -10.4) / 2.0
	# marble floor + the walls (the south side is the low lip from _build_level)
	var fm := PlaneMesh.new()
	fm.size = Vector2(CX * 2.0, -10.4 - CZ_BACK)
	Util.add_mesh(self, fm, marble, Vector3(0, 0.014, mid_z))
	# west wall with the exit hole the stairs climb into (Asar 11/28: not stairs into a wall)
	var ex := TUNNEL_OUT.z
	_cwall_x(-CX, CZ_BACK, ex - 1.5, wall)
	_cwall_x(-CX, ex + 1.5, -10.4, wall)
	Models.block(self, Vector3(-CX, 0.95, ex), Vector3(1.0, 1.9, 3.0), wall)          # under the hole
	Models.block(self, Vector3(-CX, 5.3, ex), Vector3(1.0, 1.4, 3.0), wall)           # over it
	Util.static_box(self, Vector3(-CX, 1.5, ex), Vector3(1.0, 3.0, 3.0))
	var hole := Util.mat(Color(0, 0, 0))
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	Models.block(self, Vector3(-CX - 1.6, 3.25, ex), Vector3(0.2, 2.9, 3.0), hole)     # the dark tunnel beyond
	for sz in [-1.0, 1.0]:
		Models.block(self, Vector3(-CX - 0.9, 3.25, ex + 1.45 * sz), Vector3(1.6, 2.9, 0.12), _rock_dark)
	Models.block(self, Vector3(-CX - 0.9, 4.75, ex), Vector3(1.6, 0.12, 3.0), _rock_dark)
	Models.block(self, Vector3(-CX - 0.9, 1.85, ex), Vector3(1.6, 0.1, 3.0), _rock_dark)
	_cwall_z(CZ_BACK, -CX, CX, wall)
	_cwall_x(CX, CZ_BACK, ARENA_DOOR.z - 2.6, wall)   # the east wall (Asar 11/29: it was missing) with the arena doorway
	_cwall_x(CX, ARENA_DOOR.z + 2.6, -10.4, wall)
	_arena_doorway(wall)
	# carpets: the red runway from the door to the King's stairs, a blue gaming floor (west) and a purple one (east)
	# with gold borders (Asar 11/28: "take some inspiration from that image")
	var run_len := -11.0 - STAIRS_Z
	Models.block(self, Vector3(0, 0.025, -11.0 - run_len / 2.0), Vector3(3.2, 0.02, run_len), carpet)
	for sx in [-1.0, 1.0]:
		Models.block(self, Vector3(1.66 * sx, 0.035, -11.0 - run_len / 2.0), Vector3(0.1, 0.03, run_len), _gold)
	var blue := Models.mat("floral_jacquard", 1.2, Color(0.16, 0.24, 0.72))
	var purple := Models.mat("floral_jacquard", 1.2, Color(0.42, 0.16, 0.62))
	for zone in [[Vector3(-13.5, 0, -27.5), Vector2(19.0, 30.0), blue], [Vector3(13.5, 0, -27.5), Vector2(19.0, 30.0), purple],
			[Vector3(-15.0, 0, -50.5), Vector2(16.0, 13.0), purple], [Vector3(15.5, 0, -48.0), Vector2(15.0, 8.0), blue]]:
		var zc: Vector3 = zone[0]
		var zs: Vector2 = zone[1]
		Models.block(self, zc + Vector3(0, 0.02, 0), Vector3(zs.x, 0.02, zs.y), zone[2])
		for sx in [-1.0, 1.0]:
			Models.block(self, zc + Vector3(zs.x / 2.0 * sx, 0.03, 0), Vector3(0.12, 0.03, zs.y), _gold)
		for sz in [-1.0, 1.0]:
			Models.block(self, zc + Vector3(0, 0.03, zs.y / 2.0 * sz), Vector3(zs.x, 0.03, 0.12), _gold)
	# --- the King's VIP balcony at the back, with stairs up the middle
	var bal := Models.block(self, Vector3(0, BALCONY_H / 2.0, (BALCONY_Z + CZ_BACK) / 2.0), Vector3(17.0, BALCONY_H, BALCONY_Z - CZ_BACK), marble)
	bal.name = "VIPBalcony"
	Util.static_box(self, Vector3(0, BALCONY_H / 2.0, (BALCONY_Z + CZ_BACK) / 2.0), Vector3(17.0, BALCONY_H, BALCONY_Z - CZ_BACK))
	Models.block(self, Vector3(0, BALCONY_H - 0.06, BALCONY_Z + 0.02), Vector3(17.1, 0.14, 0.14), _gold)
	Models.block(self, Vector3(0, BALCONY_H + 0.012, -54.0), Vector3(8.0, 0.02, 6.0), carpet)
	var run := BALCONY_Z - STAIRS_Z   # (negative: the stairs go north)
	var steps_n := 8
	for k in steps_n:   # visible steps, carpeted
		var hk := BALCONY_H * float(k + 1) / steps_n
		var zk := STAIRS_Z + run * (float(k) + 0.5) / steps_n
		Models.block(self, Vector3(0, hk / 2.0, zk), Vector3(4.0, hk, absf(run) / steps_n + 0.01), marble)
		Models.block(self, Vector3(0, hk + 0.01, zk), Vector3(3.2, 0.02, absf(run) / steps_n), carpet)
	for sx in [-1.0, 1.0]:   # gold banisters
		_tube(Vector3(2.05 * sx, 0.9, STAIRS_Z), Vector3(2.05 * sx, BALCONY_H + 0.9, BALCONY_Z), _gold, 0.04)
		Models.cylinder(self, Vector3(2.05 * sx, 0, STAIRS_Z), 0.06, 0.06, 0.95, _gold, 8)
	var ramp := StaticBody3D.new()   # walkable slope under the steps
	var rshape := CollisionShape3D.new()
	var rbox := BoxShape3D.new()
	var rlen := sqrt(run * run + BALCONY_H * BALCONY_H)
	rbox.size = Vector3(4.0, 0.2, rlen)
	rshape.shape = rbox
	ramp.add_child(rshape)
	ramp.position = Vector3(0, BALCONY_H / 2.0 - 0.1, (STAIRS_Z + BALCONY_Z) / 2.0)
	ramp.rotation.x = atan2(BALCONY_H, absf(run))
	add_child(ramp)
	for sx in [-1.0, 1.0]:   # stair sides are solid
		Util.static_box(self, Vector3(2.2 * sx, 1.0, (STAIRS_Z + BALCONY_Z) / 2.0), Vector3(0.3, 2.0, absf(run)))
	for k in 13:   # gold railing
		var x := -8.0 + k * (16.0 / 12.0)
		if absf(x) < 2.2:   # open where the stairs come up
			continue
		Models.cylinder(self, Vector3(x, BALCONY_H + 0.45, BALCONY_Z + 0.25), 0.05, 0.05, 0.9, _gold, 8)
	for sx in [-1.0, 1.0]:
		Models.block(self, Vector3(5.1 * sx, BALCONY_H + 0.92, BALCONY_Z + 0.25), Vector3(5.9, 0.08, 0.08), _gold)
		Util.static_box(self, Vector3(5.1 * sx, BALCONY_H + 0.5, BALCONY_Z + 0.25), Vector3(5.9, 1.0, 0.2))
	var throne := _prop("ArmChair_01", KING_POS + Vector3(0, 0, -1.6), 0.0, 1.5, false, Color(1.0, 0.75, 0.45))
	throne.name = "Throne"
	for sx in [-1.0, 1.0]:
		_prop("horse_statue_01", Vector3(10.4 * sx, 0, -48.6), -sx * 0.5, 2.6, true, Color(1.0, 0.78, 0.35))
		_prop("brass_vase_04", Vector3(7.6 * sx, BALCONY_H, -51.0), 0.0, 0.7)
		_prop("potted_plant_04", Vector3(3.2 * sx, 0, STAIRS_Z + 0.6), 0.0, 1.4)
	var vip := Label3D.new()
	vip.text = "VIP"   # DRAFT
	vip.font_size = 120
	vip.pixel_size = 0.01
	vip.outline_size = 14
	vip.modulate = Color("#ffd27a")
	vip.position = Vector3(0, 4.45, CZ_BACK + 0.6)
	add_child(vip)
	# the Cage (cash-out window) in the top-right corner (Asar 11/28), facing the room. Ebain's WanGP model (11/28)
	var cage := Models.wangp(self, "the_cage", CAGE + Vector3(0, 0, -0.4), 0.0, CAGE_H)
	var cage_sz: Vector3 = cage.get_meta("size")
	# hollow colliders (Batch 4, 11/30): the Cashier stands INSIDE behind the bars, you talk to him through the window.
	# The model's open middle is ~0.9m wide, ~0.4-1.1m behind its front face; the counter is the front wall.
	var cz0 := CAGE.z - 0.4   # model centre
	Util.static_box(self, Vector3(CAGE.x, CAGE_H * 0.5, cz0 + cage_sz.z * 0.5 - 0.12), Vector3(cage_sz.x, CAGE_H, 0.3))    # front + counter
	Util.static_box(self, Vector3(CAGE.x, CAGE_H * 0.5, cz0 - cage_sz.z * 0.5 + 0.12), Vector3(cage_sz.x, CAGE_H, 0.3))    # back
	for sxc in [-1.0, 1.0]:
		Util.static_box(self, Vector3(CAGE.x + sxc * (cage_sz.x * 0.5 - 0.42), CAGE_H * 0.5, cz0), Vector3(0.84, CAGE_H, cage_sz.z))   # sides
	var cage_sign := Label3D.new()
	cage_sign.text = "THE CAGE\n(CASH OUT)"   # DRAFT
	cage_sign.font_size = 46
	cage_sign.pixel_size = 0.006
	cage_sign.outline_size = 10
	cage_sign.modulate = Color("#ffd27a")
	cage_sign.position = CAGE + Vector3(0, CAGE_H + 0.45, 0.6)
	add_child(cage_sign)
	# the Royal Cheese Vault door, on the back wall inside the Cage (opens in step 6)
	var vd := Models.cylinder(self, Vector3(0, 0, 0), 0.95, 0.95, 0.25, _gold, 32)
	vd.rotation.x = PI / 2
	vd.position = VAULT_DOOR   # (moved out from behind the Cage model)
	vd.name = "VaultDoor"
	vault_door = vd
	if Game.flag("vaultDone"):
		vd.rotation.y = -1.6   # swung open
	var wheel := Models.cylinder(self, Vector3(0, 0, 0), 0.32, 0.32, 0.12, Util.mat(Color(0.25, 0.22, 0.2)), 16)
	wheel.rotation.x = PI / 2
	wheel.position = Vector3(CAGE.x + 2.5, 1.15, CZ_BACK + 0.77)
	vault_wheel = wheel
	wheel.visible = not Game.flag("vaultDone")
	_prop("CheeseBox_01", CAGE + Vector3(-2.0, 0, -0.2), 0.3, 0.45)
	_prop("CheeseBox_01", CAGE + Vector3(-2.3, 0.45, -0.3), 1.1, 0.45)
	_clight(CAGE + Vector3(0, 2.1, 1.8), Color(1.0, 0.82, 0.5), 1.6, 6.0, 5.0)
	_scrounge_shop(dark_wood)
	# --- table games on the blue floor (step 3 makes them playable). Asar 11/28: more than one of each, so it looks legit
	for tb in TABLES:
		var c: Vector3 = tb[1]
		var tm: Array = TABLE_MODELS[tb[0]]   # Ebain's WanGP models (11/28), facing the camera
		var table := Models.wangp(self, tm[0], c, 0.0, tm[1], tm[2])
		var tsz: Vector3 = table.get_meta("size")
		Util.static_box(self, c + Vector3(0, 0.6, 0), Vector3(tsz.x, 1.2, tsz.z))
		for k in 4:
			var ang := PI / 2 + (k - 1.5) * 0.7
			_prop("GreenChair_01", c + Vector3(cos(ang) * 2.1, 0, sin(ang) * 2.1), -ang - PI / 2, 0.95, false, Color(0.55, 0.65, 1.0))
		var lbl := Label3D.new()
		lbl.text = tb[0]
		lbl.font_size = 40
		lbl.pixel_size = 0.0065
		lbl.outline_size = 10
		lbl.modulate = Color("#ffd27a")
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = c + Vector3(0, 2.6, 0)
		add_child(lbl)
		_clight(c + Vector3(0, 3.2, 0), Color(1.0, 0.85, 0.6), 1.5, 6.0, 5.5)
	# --- Cheddar Slots: a row on the east wall + two back-to-back banks on the purple floor
	var slot_spots: Array = []   # [position, facing yaw]
	for k in 6:
		slot_spots.append([Vector3(CX - 1.3, 0, -13.6 - k * 1.5), -PI / 2])
	for bank_x in [8.6, 15.4]:
		for k in 5:
			slot_spots.append([Vector3(bank_x - 0.55, 0, -14.0 - k * 1.5), -PI / 2])
			slot_spots.append([Vector3(bank_x + 0.55, 0, -14.0 - k * 1.5), PI / 2])
	set_meta("slot_spots", slot_spots)
	var cab := Util.mat(Color(0.12, 0.1, 0.3), 0.35)
	for k in slot_spots.size():
		_slot_machine(slot_spots[k][0], slot_spots[k][1], cab, k)
	for bank_x in [8.6, 15.4]:   # bank signs
		var bs := Label3D.new()
		bs.text = "CHEDDAR SLOTS"
		bs.font_size = 40
		bs.pixel_size = 0.0065
		bs.outline_size = 10
		bs.modulate = Color("#ffcf4a")
		bs.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		bs.position = Vector3(bank_x, 2.9, -17.0)
		add_child(bs)
		_clight(Vector3(bank_x, 3.0, -17.0), Color(0.75, 0.55, 1.0), 1.4, 7.0, 6.0)
	var slots_lbl := Label3D.new()
	slots_lbl.text = "CHEDDAR SLOTS"
	slots_lbl.font_size = 56
	slots_lbl.pixel_size = 0.008
	slots_lbl.outline_size = 12
	slots_lbl.modulate = Color("#ffcf4a")
	slots_lbl.rotation.y = -PI / 2
	slots_lbl.position = Vector3(CX - 0.55, 3.4, -17.4)
	add_child(slots_lbl)
	_clight(Vector3(CX - 3.0, 2.8, -17.4), Color(1.0, 0.7, 0.35), 2.0, 8.0, 6.0)
	# --- the Cheese Wheel of Fortune on the east wall: a real flat wheel facing the room (Asar 11/28)
	# Ebain's WanGP model (11/28): stand + wheel, split so the wheel (child "Wheel", axle = its local Z) can turn
	var wc := WHEEL_C   # (the label + light hang off the wheel center)
	var wheel_model := Models.wangp(self, "cheese_wheel", Vector3(CX - 1.25, 0, WHEEL_C.z), -PI / 2, WHEEL_H)
	var wheel_part := wheel_model.get_node_or_null("Wheel") as Node3D
	if wheel_part:
		set_meta("cheese_wheel", wheel_part)
	var wsz: Vector3 = wheel_model.get_meta("size")
	Util.static_box(self, Vector3(CX - 1.25, 1.2, WHEEL_C.z), Vector3(wsz.x, 2.4, wsz.z), -PI / 2)
	var wl := Label3D.new()
	wl.text = "CHEESE WHEEL\nOF FORTUNE"
	wl.font_size = 44
	wl.pixel_size = 0.0065
	wl.outline_size = 10
	wl.modulate = Color("#ffd27a")
	wl.rotation.y = -PI / 2
	wl.position = Vector3(CX - 0.85, WHEEL_H + 0.6, WHEEL_C.z)
	add_child(wl)
	_clight(wc + Vector3(-2.5, 0.5, 0), Color(1.0, 0.8, 0.45), 1.8, 7.0, 5.0)
	# --- the Rat Race track (step 4) and the Fight Club ring (step 5), on the purple floor
	var track_c := RACE_C
	_rat_race_table(track_c)
	var rl := Label3D.new()
	rl.text = "RAT RACE"
	rl.font_size = 44
	rl.pixel_size = 0.0065
	rl.outline_size = 10
	rl.modulate = Color("#ffd27a")
	rl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rl.position = track_c + Vector3(0, 2.6, 0)   # above the table's scoreboard (Asar 11/29)
	add_child(rl)
	# --- the bar (west back), the Cave Cable TV lounge next to it (Asar 11/28), the podcast booth (east)
	var bar_c := BAR_C
	Models.block(self, bar_c + Vector3(0, 0.55, 0), Vector3(6.0, 1.1, 0.9), dark_wood)
	Models.block(self, bar_c + Vector3(0, 1.12, 0), Vector3(6.2, 0.06, 1.1), _gold)
	Util.static_box(self, bar_c + Vector3(0, 0.6, 0), Vector3(6.0, 1.2, 0.9))
	Models.block(self, bar_c + Vector3(0, 1.6, -4.9), Vector3(6.0, 0.08, 0.5), dark_wood)
	Models.place(self, "wine_bottles_01", bar_c + Vector3(-1.5, 1.64, -4.9), 0.0, 1.0)
	Models.place(self, "wine_bottles_01", bar_c + Vector3(1.0, 1.64, -4.9), 0.5, 1.0)
	_prop("CashRegister_01", bar_c + Vector3(2.1, 1.15, 0), PI, 0.35)
	for k in 4:
		_prop("bar_chair_round_01", bar_c + Vector3(-2.2 + k * 1.45, 0, 1.2), 0.0, 1.0)
	_prop("dartboard", Vector3(-15.5, 1.7, CZ_BACK + 0.55), 0.0, 0.5)
	var bl := Label3D.new()
	bl.text = "THE CRUMB BAR"   # DRAFT
	bl.font_size = 48
	bl.pixel_size = 0.007
	bl.outline_size = 10
	bl.modulate = Color("#ffcf9a")
	bl.position = bar_c + Vector3(0, 3.0, -5.6)
	add_child(bl)
	_clight(bar_c + Vector3(0, 2.6, 0.5), Color(1.0, 0.65, 0.4), 1.8, 7.0, 6.0)
	var tv := _prop("Television_01", TV_SPOT + Vector3(0, 1.0, 0), PI / 2, 1.0)
	tv.name = "CaveCableTV"
	_prop("metal_office_desk", TV_SPOT + Vector3(0.1, 0, 0), PI / 2, 1.0)
	_prop("Sofa_01", TV_SPOT + Vector3(4.0, 0, 0), -PI / 2, 0.85)
	_prop("CoffeeTable_01", TV_SPOT + Vector3(2.4, 0, 0), PI / 2, 0.45)
	_prop("Ottoman_01", TV_SPOT + Vector3(3.0, 0, 2.0), 0.0, 0.45)
	_clight(TV_SPOT + Vector3(2.5, 2.2, 0), Color(0.6, 0.75, 1.0), 1.0, 5.0, 4.0)
	_podcast_booth(dark_wood)
	_wheel_rig()
	# the Wheel Rat's breaker box, on the wall above him (no cables: Asar 11/28)
	Models.block(self, Vector3(CX - 0.62, 2.55, WHEEL_RAT.z + 1.4), Vector3(0.25, 0.8, 0.6), Util.mat(Color(0.3, 0.32, 0.3), 0.5))
	var pw := Label3D.new()
	pw.text = "POWER"   # DRAFT
	pw.font_size = 30
	pw.pixel_size = 0.005
	pw.outline_size = 6
	pw.modulate = Color("#ffe14a")
	pw.rotation.y = -PI / 2
	pw.position = Vector3(CX - 0.48, 3.15, WHEEL_RAT.z + 1.4)
	add_child(pw)
	# --- decor: chandeliers (polish pass builds them), gold globe lamps along the carpet, plants, wall sconces
	for z in [-27.0, -35.0, -42.5]:
		for sx in [-1.0, 1.0]:
			var lp := Vector3(2.35 * sx, 0, z)
			Models.cylinder(self, lp, 0.16, 0.12, 0.12, _gold, 12)
			Models.cylinder(self, lp + Vector3(0, 0.1, 0), 0.04, 0.04, 2.2, _gold, 8)
			var gm := SphereMesh.new()
			gm.radius = 0.2
			gm.height = 0.4
			var globe := Util.add_mesh(self, gm, _emit_mat(Color(1.0, 0.88, 0.62), 2.5), lp + Vector3(0, 2.42, 0))
			globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_clight(lp + Vector3(0, 2.4, 0), Color(1.0, 0.8, 0.5), 0.7, 4.0)
	for p in [Vector3(-22.5, 0, -12.0), Vector3(22.5, 0, -11.8), Vector3(-8.0, 0, -12.5), Vector3(8.0, 0, -12.5)]:
		_prop("potted_plant_04", p, randf() * TAU, 1.6)
	for p in [Vector3(-22.6, 0, -33.5), Vector3(5.5, 0, -12.4)]:
		_prop("calathea_orbifolia_01", p, randf() * TAU, 0.9)
	for z in [-22.0, -40.0]:
		for sx in [-1.0, 1.0]:
			var sc := _prop("industrial_wall_sconce", Vector3((CX - 0.6) * sx, 3.0, z), -PI / 2 * sx, 0.5)
			sc.name = "Sconce"
	_casino_polish()
	# --- the way out: the tunnel up (west, by the entrance) + the secret lore tunnel (west back)
	for k in 4:
		Models.block(self, TUNNEL_OUT + Vector3(-0.6 - k * 0.6, 0.15 + k * 0.3, 0), Vector3(0.6, 0.3 + k * 0.6, 2.4), _rock_dark)
	var day := OmniLight3D.new()
	day.light_color = Color(1.0, 0.95, 0.85)
	day.light_energy = 2.2
	day.omni_range = 6.0
	day.position = Vector3(-CX - 1.0, 3.3, TUNNEL_OUT.z)   # daylight spilling out of the hole
	add_child(day)
	add_glow(TUNNEL_OUT + Vector3(-0.5, 1, 0), Color(1.0, 0.95, 0.85), 4.5, func(): return 0.8, true)
	wood_sign("sign_casino_exit", "EXIT\n(UP TO THE RUINS)", TUNNEL_OUT + Vector3(1.6, 1.2, -2.4), 0.0, 1.6, 0.5, true)   # DRAFT (Asar 11/29: by the stairs, facing the camera)
	shortcut_node = Node3D.new()
	add_child(shortcut_node)
	var dark := Util.mat(Color(0, 0, 0))
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.4)
	Util.add_mesh(shortcut_node, q, dark, Vector3(-CX + 0.53, 1.2, SHORTCUT.z), Vector3(0, PI / 2, 0))   # on the west wall
	var sq := Label3D.new()
	sq.text = "SECRET LORE TUNNEL\n(METOCY MART ROAD)"   # DRAFT
	sq.font_size = 34
	sq.pixel_size = 0.0055
	sq.outline_size = 8
	sq.modulate = Color("#c9b8ff")
	sq.rotation.y = PI / 2
	sq.position = Vector3(-CX + 0.6, 2.8, SHORTCUT.z)
	shortcut_node.add_child(sq)
	shortcut_node.visible = false
	# --- the King, Scrounge, the staff (Asar 11/27: the new staff replace the old filler rats)
	# the King + guards wait at the carpet for the first visit and walk back up to the throne after the choice (Asar 11/28)
	var first := not Game.flags.has("ratsDone")
	king = spawn_npc("rat_king", RS.KING, "rat_king", 1.65, (KING_MEET if first else KING_POS) + Vector3(0, 0.05, 0))
	king.set_meta("tag", _tag(king, "King Nibsworth III (Rat King) (Owns the Place)", 1.95))   # DRAFT
	trader = spawn_npc("rat_trader", "Scrounge", "rat_trader", 1.1, STALL + Vector3(0, 0, -0.75))   # behind his counter (Asar 11/29)
	trader.set_meta("tag", _tag(trader, "Scrounge (Licensed Trader) (License Is Fake)", 1.4))   # DRAFT
	for sx in [-1.0, 1.0]:
		var post := Vector3(3.4 * sx, BALCONY_H + 0.05, -51.6)
		var g := spawn_npc("rat", "Rat (Royal Guard)", "rat", 0.95, KING_MEET + Vector3(1.5 * sx, 0.05, 0.5) if first else post)
		g.set_meta("tag", _tag(g, "Rat (Royal Guard)", 1.2))   # DRAFT
		g.set_meta("staff", "guard")
		g.set_meta("home", post)
		guards.append(g)
		crowd.append(g)
	# [key in RS.STAFF, tag, texture, height, position]   tags: DRAFT
	var staff := [
		["cracker", "Rat (Has a Cracker)", "casino_staff_cracker", 0.95, KING_MEET + Vector3(3.0, 0, 0.6) if first else CRACKER_POS],
		["bouncer", "Rat (Bouncer) (Security)", "casino_staff_bouncer", 1.3, Vector3(-2.7, 0, -16.5)],
		["bouncer", "Rat (Bouncer) (Also Security)", "casino_staff_bouncer", 1.3, Vector3(2.7, 0, -16.5)],
		["cashier", "Rat (Cashier) (The Cage)", "casino_staff_cashier", 1.0, CAGE + Vector3(0, 0, -0.72)],   # inside the Cage (Batch 4)
		["dealer", "Rat (Dealer)", "casino_staff_dealer", 1.05, TABLES[0][1] + Vector3(0, 0, -1.9)],
		["dealer", "Rat (Dealer)", "casino_staff_dealer", 1.05, TABLES[1][1] + Vector3(0, 0, -1.9)],
		["croupier", "Rat (Croupier)", "casino_staff_croupier", 1.05, TABLES[2][1] + Vector3(0, 0, -1.9)],
		["croupier", "Rat (Croupier)", "casino_staff_croupier", 1.05, TABLES[3][1] + Vector3(0, 0, -1.9)],
		["high_roller", "Rat (High Roller) (Richer Than the King)", "casino_staff_high_roller", 1.15, Vector3(-13.5, 0, -37.2)],
		["cocktail", "Rat (Cocktail Waiter)", "casino_staff_cocktail", 1.0, Vector3(-4.6, 0, -30.0)],
		["lost_it_all", "Rat (Lost It All)", "casino_staff_lost_it_all", 1.0, Vector3(CX - 3.0, 0, -18.2)],
		["wheel_host", "Rat (Wheel Host)", "casino_staff_wheel_host", 1.05, Vector3(CX - 3.2, 0, WHEEL_C.z - 2.6)],
		["announcer", "Rat (Announcer)", "casino_fighter_announcer", 1.05, ARENA_ANNOUNCER],
		["podcast", "Rat (Has a Podcast)", "casino_staff_podcast", 1.0, POD_C + Vector3(0.9, 0, -0.9)],
		["wheel_rat", "Rat (Runs the Power)", "casino_staff_wheel_rat", 1.7, WHEEL_RAT],
	]
	for st in staff:
		var nid: String = "casino_" + st[0]
		if crowd.any(func(c): return c.get_meta("staff") == st[0]):
			nid += "_2"   # the second dealer / croupier / bouncer
		var u := spawn_npc(nid, st[1], st[2], st[3], st[4])
		u.set_meta("tag", _tag(u, st[1], st[3] + 0.25))
		u.set_meta("staff", st[0])
		u.set_meta("home", CRACKER_POS if st[0] == "cracker" else st[4])
		crowd.append(u)
		match st[0]:
			"cracker": cracker_rat = u
			"bouncer":
				if bouncer == null:
					bouncer = u
			"wheel_rat": wheel_rat = u
	lights_out_t = randf_range(70.0, 120.0)
	_build_arena()

# ---------------------------------------------------------------- the Fight Club arena (Asar 11/29)
# A sold-out concert bowl around a sunken ring: you come in at the top (south), a grand staircase goes down to the
# pit, the announcer waits at the bottom to sign you up. Five tiers of seats on every side, packed with rodents.
const ARENA_TIERS := 5
const ARENA_PIT_HALF := 7.2
const ARENA_TIER_D := 1.2
const ARENA_STAIR_HALF := 2.0
var arena_crowd: Array = []      # [Sprite3D, base y, phase]
var arena_lights: Array = []     # sweeping colored spots
var fighters := {}               # fighter id → Unit (in the pit, waiting their turn)
var fighters_busy := false

func _arena_frame(c: Vector3, inner: float, outer: float, top: float, m: Material, gap := 0.0) -> void:
	var bottom := ARENA_PIT - 0.5
	var h := top - bottom
	var mid := (inner + outer) / 2.0
	var d := outer - inner
	for side in 4:
		var horiz := side < 2
		var sgn := -1.0 if side % 2 == 0 else 1.0
		if horiz:   # north (-z) / south (+z) rows run the full width
			if side == 1 and gap > 0.0:   # the south row: split around the stairs
				for sx in [-1.0, 1.0]:
					var ln := outer - gap
					var cx: float = c.x + sx * (gap + ln / 2.0)
					Models.block(self, Vector3(cx, bottom + h / 2.0, c.z + sgn * mid), Vector3(ln, h, d), m)
					Util.static_box(self, Vector3(cx, bottom + h / 2.0, c.z + sgn * mid), Vector3(ln, h, d))
				continue
			Models.block(self, Vector3(c.x, bottom + h / 2.0, c.z + sgn * mid), Vector3(outer * 2.0, h, d), m)
			Util.static_box(self, Vector3(c.x, bottom + h / 2.0, c.z + sgn * mid), Vector3(outer * 2.0, h, d))
		else:
			Models.block(self, Vector3(c.x + sgn * mid, bottom + h / 2.0, c.z), Vector3(d, h, inner * 2.0), m)
			Util.static_box(self, Vector3(c.x + sgn * mid, bottom + h / 2.0, c.z), Vector3(d, h, inner * 2.0))

func _build_arena() -> void:
	var c := ARENA
	var concrete := Models.mat("grey_cartago_03", 2.0, Color(0.32, 0.3, 0.34))
	var step_m := Models.mat("marble_01", 3.0, Color(0.5, 0.48, 0.5))
	var seat_m := Util.mat(Color(0.62, 0.08, 0.1), 0.5)
	var outer_half := ARENA_PIT_HALF + ARENA_TIERS * ARENA_TIER_D   # 13.2
	# the pit floor + the tiers (each 0.6 higher going out; you can't climb them, only the stairs)
	Models.block(self, Vector3(c.x, ARENA_PIT - 0.25, c.z), Vector3(ARENA_PIT_HALF * 2.0, 0.5, ARENA_PIT_HALF * 2.0), Models.mat("rough_linen", 1.0, Color(0.2, 0.18, 0.2)))
	Util.static_box(self, Vector3(c.x, ARENA_PIT - 0.25, c.z), Vector3(ARENA_PIT_HALF * 2.0, 0.5, ARENA_PIT_HALF * 2.0))
	for k in ARENA_TIERS:
		var inner := ARENA_PIT_HALF + k * ARENA_TIER_D
		var top := ARENA_PIT + (k + 1) * 0.6
		_arena_frame(c, inner, inner + ARENA_TIER_D, top, step_m if k % 2 == 0 else concrete, ARENA_STAIR_HALF + 0.2)
	# the concourse ring at floor level + the tall outer walls
	var conc := outer_half + 2.4
	_arena_frame(c, outer_half, conc, 0.0, concrete, ARENA_STAIR_HALF + 0.2)
	Models.block(self, Vector3(c.x, -0.25, c.z + outer_half + 3.5), Vector3(ARENA_STAIR_HALF * 2.0 + 0.4, 0.5, 7.0), concrete)   # the entrance landing
	Util.static_box(self, Vector3(c.x, -0.25, c.z + outer_half + 3.5), Vector3(ARENA_STAIR_HALF * 2.0 + 0.4, 0.5, 7.0))
	var wall := Util.mat(Color(0.08, 0.06, 0.1), 0.9)
	var wh := 11.0
	for side in 4:
		var horiz := side < 2
		var sgn := -1.0 if side % 2 == 0 else 1.0
		var p := Vector3(c.x, wh / 2.0 - 1.0, c.z + sgn * (conc + 0.5)) if horiz else Vector3(c.x + sgn * (conc + 0.5), wh / 2.0 - 1.0, c.z)
		var sz := Vector3(conc * 2.0 + 2.0, wh, 1.0) if horiz else Vector3(1.0, wh, conc * 2.0 + 2.0)
		if side == 1:   # south: low (between the camera and you) with the entrance tunnel in the middle
			for sx in [-1.0, 1.0]:
				var ln := conc + 1.0 - (ARENA_STAIR_HALF + 0.2)
				Models.block(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + 0.2 + ln / 2.0), 0.4, p.z), Vector3(ln, 1.6, 1.0), wall)
				Util.static_box(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + 0.2 + ln / 2.0), 1.5, p.z), Vector3(ln, 3.0, 1.0))
			continue
		Models.block(self, p, sz, wall)
		Util.static_box(self, Vector3(p.x, 1.5, p.z), Vector3(sz.x, 3.0, sz.z))
	for sx in [-1.0, 1.0]:   # entrance tunnel walls
		Models.block(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + 0.3), 0.5, c.z + outer_half + 3.5), Vector3(0.2, 1.0, 7.0), Util.mat(Color(0.3, 0.04, 0.05), 0.8))   # low: the camera looks over them
		Util.static_box(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + 0.3), 1.5, c.z + outer_half + 3.5), Vector3(0.2, 3.0, 7.0))
	Util.static_box(self, Vector3(c.x, 1.5, c.z + outer_half + 7.2), Vector3(ARENA_STAIR_HALF * 2.0 + 0.6, 3.0, 0.4))
	# the grand staircase down to the pit (steps you see + a ramp you walk), gold banisters, invisible sides
	var z_top := c.z + outer_half
	var z_bot := c.z + ARENA_PIT_HALF
	var steps_n := 10
	for k in steps_n:
		var t0 := float(k) / steps_n
		var y := lerpf(0.0, ARENA_PIT, float(k + 1) / steps_n)
		var zk := lerpf(z_top, z_bot, t0 + 0.5 / steps_n)
		Models.block(self, Vector3(c.x, (y + ARENA_PIT - 0.5) / 2.0, zk), Vector3(ARENA_STAIR_HALF * 2.0, y - ARENA_PIT + 0.5, (z_top - z_bot) / steps_n + 0.01), step_m)
		Models.block(self, Vector3(c.x, y + 0.01, zk), Vector3(ARENA_STAIR_HALF * 2.0 - 0.6, 0.02, (z_top - z_bot) / steps_n), Models.mat("floral_jacquard", 1.4, Color(0.75, 0.12, 0.14)))
	var ramp := StaticBody3D.new()
	var rs := CollisionShape3D.new()
	var rb := BoxShape3D.new()
	var run := z_top - z_bot
	rb.size = Vector3(ARENA_STAIR_HALF * 2.0, 0.2, sqrt(run * run + ARENA_PIT * ARENA_PIT))
	rs.shape = rb
	ramp.add_child(rs)
	ramp.position = Vector3(c.x, ARENA_PIT / 2.0 - 0.1, (z_top + z_bot) / 2.0)
	ramp.rotation.x = -atan2(-ARENA_PIT, run)
	add_child(ramp)
	for sx in [-1.0, 1.0]:
		Util.static_box(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + 0.1), ARENA_PIT + 2.0, (z_top + z_bot) / 2.0), Vector3(0.2, 4.4, run))
		_tube(Vector3(c.x + sx * ARENA_STAIR_HALF, 0.95, z_top), Vector3(c.x + sx * ARENA_STAIR_HALF, ARENA_PIT + 0.95, z_bot), _gold, 0.05)
	# padded pit barrier (open at the stairs)
	var pad := Util.mat(Color(0.1, 0.1, 0.14), 0.6)
	for side in 4:
		var horiz := side < 2
		var sgn := -1.0 if side % 2 == 0 else 1.0
		if horiz and side == 1:
			for sx in [-1.0, 1.0]:
				var ln := ARENA_PIT_HALF - ARENA_STAIR_HALF
				Models.block(self, Vector3(c.x + sx * (ARENA_STAIR_HALF + ln / 2.0), ARENA_PIT + 0.55, c.z + ARENA_PIT_HALF - 0.1), Vector3(ln, 1.1, 0.2), pad)
			continue
		var p := Vector3(c.x, ARENA_PIT + 0.55, c.z + sgn * (ARENA_PIT_HALF - 0.1)) if horiz else Vector3(c.x + sgn * (ARENA_PIT_HALF - 0.1), ARENA_PIT + 0.55, c.z)
		Models.block(self, p, Vector3(ARENA_PIT_HALF * 2.0, 1.1, 0.2) if horiz else Vector3(0.2, 1.1, ARENA_PIT_HALF * 2.0), pad)
	# the ring in the middle of the pit
	var ring_y := ARENA_PIT
	var rc := Vector3(c.x, ring_y, c.z - 1.0)
	Models.block(self, rc + Vector3(0, 0.25, 0), Vector3(7.0, 0.5, 7.0), Models.mat("rough_linen", 0.8, Color(0.82, 0.76, 0.62)))
	Util.static_box(self, rc + Vector3(0, 0.25, 0), Vector3(7.0, 0.5, 7.0))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			Models.cylinder(self, rc + Vector3(3.4 * cx, 0.5, 3.4 * cz), 0.09, 0.09, 1.4, _gold, 8)
	for side in 4:
		for hgt in [0.95, 1.4]:
			var horiz := side % 2 == 0
			var off := 3.4 * (1.0 if side < 2 else -1.0)
			Models.block(self, rc + (Vector3(0, hgt, off) if horiz else Vector3(off, hgt, 0)), Vector3(6.8, 0.05, 0.05) if horiz else Vector3(0.05, 0.05, 6.8), Util.mat(Color(0.85, 0.1, 0.1)))
	var logo := Label3D.new()
	logo.text = "RAT HAWK\nFIGHT CLUB"
	logo.font_size = 90
	logo.pixel_size = 0.01
	logo.outline_size = 0
	logo.modulate = Color(0.55, 0.08, 0.08, 0.85)
	logo.rotation.x = -PI / 2
	logo.position = rc + Vector3(0, 0.52, 0)
	add_child(logo)
	# seats + a packed crowd on every tier (and up on the concourse, standing room only)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var seat := BoxMesh.new()
	seat.size = Vector3(0.55, 0.35, 0.45)
	seat.material = seat_m
	mm.mesh = seat
	var seats: Array = []   # [position, facing yaw]
	for k in ARENA_TIERS:
		var inner := ARENA_PIT_HALF + k * ARENA_TIER_D
		var mid := inner + ARENA_TIER_D * 0.55
		var top := ARENA_PIT + (k + 1) * 0.6
		var n := int(mid * 2.0 / 0.72)
		for i in n:
			var t := -mid + (i + 0.5) * (mid * 2.0 / n)
			seats.append([Vector3(c.x + t, top, c.z - mid), 0.0])            # north row faces the pit (+z)
			seats.append([Vector3(c.x - mid, top, c.z + t), -PI / 2])        # west
			seats.append([Vector3(c.x + mid, top, c.z + t), PI / 2])         # east
			if absf(t) > ARENA_STAIR_HALF + 0.5:
				seats.append([Vector3(c.x + t, top, c.z + mid), PI])          # south (around the stairs)
	mm.instance_count = seats.size()
	for i in seats.size():
		var b := Basis(Vector3.UP, seats[i][1])
		mm.set_instance_transform(i, Transform3D(b, seats[i][0] + Vector3(0, 0.18, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	add_child(mmi)
	var crowd_tex := ["rat", "rat_fat", "casino_race_gerbil", "casino_race_mouse", "casino_race_chinchilla", "casino_race_guinea_pig",
		"casino_race_shrew", "casino_race_jerboa", "casino_staff_high_roller", "casino_staff_lost_it_all", "casino_staff_cocktail", "casino_fighter_hamster"]
	var texs: Array = []
	for t in crowd_tex:
		var path := "res://assets/characters/%s.png" % t
		if ResourceLoader.exists(path):
			texs.append(load(path))
	var rng2 := RandomNumberGenerator.new()
	rng2.seed = 4242
	for i in seats.size():
		if rng2.randf() < 0.1 or texs.is_empty():   # sold out (a few seats empty: they went to get nachos)
			continue
		var sp := Sprite3D.new()
		sp.texture = texs[rng2.randi() % texs.size()]
		var hgt := rng2.randf_range(0.65, 0.85)
		sp.pixel_size = hgt / maxf(1.0, sp.texture.get_height())
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.shaded = false
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.flip_h = rng2.randf() < 0.5
		sp.modulate = Color(1, 1, 1).darkened(rng2.randf_range(0.1, 0.35))
		var base: Vector3 = seats[i][0] + Vector3(0, 0.35 + hgt / 2.0, 0)
		sp.position = base
		add_child(sp)
		arena_crowd.append([sp, base.y, rng2.randf() * TAU])
	# jumbotrons over the north stands, banners, string lights
	for sx in [-1.0, 0.0, 1.0]:
		var jp := Vector3(c.x + sx * 8.5, 6.5, c.z - conc - 0.05)
		_bx(self, jp, Vector3(6.0 if sx == 0.0 else 4.0, 3.2, 0.2), Util.mat(Color(0.02, 0.02, 0.03)))
		var scr := _bx(self, jp + Vector3(0, 0, 0.11), Vector3(5.6 if sx == 0.0 else 3.6, 2.8, 0.02), _emit_mat(Color(0.25, 0.05, 0.08), 1.2))
		scr.name = "Jumbotron"
		var jt := Label3D.new()
		jt.text = "FIGHT CLUB" if sx == 0.0 else ("SOLD\nOUT" if sx < 0.0 else "RAT\nHAWK")   # DRAFT
		jt.font_size = 110 if sx == 0.0 else 80
		jt.pixel_size = 0.01
		jt.outline_size = 14
		jt.modulate = Color("#ff6a3a") if sx == 0.0 else Color("#ffd27a")
		jt.position = jp + Vector3(0, 0, 0.14)
		add_child(jt)
	for side in [-1.0, 1.0]:   # big banners on the side walls
		for k in 3:
			var bz := c.z - 9.0 + k * 9.0
			var ban := _bx(self, Vector3(c.x + side * (conc + 0.02) - side * 0.04, 5.5, bz), Vector3(0.05, 4.0, 2.2), Util.mat([Color(0.6, 0.05, 0.08), Color(0.85, 0.65, 0.2), Color(0.12, 0.12, 0.4)][k]))
			ban.name = "Banner"
	var bulbs := _emit_mat(Color(1.0, 0.88, 0.6), 3.0)
	for k in 40:   # string lights over the bowl
		var a := k * TAU / 40.0
		var sm := SphereMesh.new()
		sm.radius = 0.08
		sm.height = 0.16
		var bb := Util.add_mesh(self, sm, bulbs, c + Vector3(cos(a) * (conc - 0.5), 8.0 + 0.4 * sin(a * 3.0), sin(a) * (conc - 0.5)))
		bb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# lights: a white pool on the ring, colored sweeping beams, warm fill on the stands
	var key := SpotLight3D.new()
	key.light_color = Color(1.0, 0.96, 0.9)
	key.light_energy = 9.0
	key.spot_range = 20.0
	key.spot_angle = 26.0
	key.position = rc + Vector3(0, 14.0, 0)
	key.rotation.x = -PI / 2
	key.shadow_enabled = Game.quality >= 2
	add_child(key)
	add_glow(rc + Vector3(0, 1.0, 0), Color(1.0, 0.95, 0.85), 9.0, func(): return 0.9, true)
	add_glow(c + Vector3(0, ARENA_PIT + 1.0, ARENA_PIT_HALF - 1.5), Color(1.0, 0.9, 0.8), 5.0, func(): return 0.8, true)
	add_glow(ARENA_IN + Vector3(0, 1.0, -2.0), Color(1.0, 0.85, 0.7), 6.0, func(): return 0.75, true)
	var cols := [Color(1.0, 0.2, 0.3), Color(0.3, 0.5, 1.0), Color(0.9, 0.3, 1.0), Color(1.0, 0.7, 0.2), Color(0.2, 1.0, 0.7), Color(1.0, 0.3, 0.1)]
	for k in cols.size():
		var a := k * TAU / cols.size()
		var bl := SpotLight3D.new()
		bl.light_color = cols[k]
		bl.light_energy = 6.0
		bl.spot_range = 26.0
		bl.spot_angle = 12.0
		bl.light_volumetric_fog_energy = 3.0
		bl.position = c + Vector3(cos(a) * (conc - 1.0), 9.5, sin(a) * (conc - 1.0))
		add_child(bl)
		arena_lights.append([bl, a])
	for k in 8:
		var a := k * TAU / 8.0
		var fill := OmniLight3D.new()
		fill.light_color = Color(1.0, 0.8, 0.6)
		fill.light_energy = 1.4
		fill.omni_range = 9.0
		fill.position = c + Vector3(cos(a) * 11.0, 2.5, sin(a) * 11.0)
		add_child(fill)
	var top_l := OmniLight3D.new()
	top_l.light_color = Color(1.0, 0.85, 0.7)
	top_l.light_energy = 2.0
	top_l.omni_range = 7.0
	top_l.position = ARENA_IN + Vector3(0, 2.5, -2.0)
	add_child(top_l)
	# the fighters wait in the pit (north side), the announcer at the foot of the stairs (spawned with the staff)
	var fz := c.z - ARENA_PIT_HALF + 1.2
	var fi := 0
	for id in FC_ORDER:
		var f: Array = FC_FIGHTERS[id]
		var pos := Vector3(c.x - 5.6 + fi * 1.6, ARENA_PIT + 0.05, fz)
		var u := spawn_npc("fc_" + id, f[0], "casino_fighter_" + id, f[2], pos)
		u.set_meta("tag", _tag(u, f[0] + " " + f[1], f[2] + 0.25))
		u.set_meta("home", pos)
		fighters[id] = u
		fi += 1

func _arena_tick(delta: float) -> void:
	if arena_crowd.is_empty() or leader == null or leader.global_position.x < 100.0:
		return
	var hype := 2.5 if get_meta("fc_cheer", false) else 1.0
	var t := Time.get_ticks_msec() / 1000.0
	for cr in arena_crowd:
		var sp: Sprite3D = cr[0]
		sp.position.y = cr[1] + absf(sin(t * 3.0 * hype + cr[2])) * 0.08 * hype
	for L in arena_lights:
		var bl: SpotLight3D = L[0]
		var a: float = L[1] + t * 0.35
		var aim := ARENA + Vector3(cos(a * 1.7) * 6.0, ARENA_PIT, sin(a * 1.3) * 6.0)
		bl.look_at(aim)


# Fight Club (step 5): four rounds back to back in the ring, healed between rounds, lose = come back any time.
func _fight_club() -> void:
	var rc := Vector3(ARENA.x, ARENA_PIT + 0.5, ARENA.z - 1.0)   # the ring's mat
	fighters_busy = true
	set_meta("fc_cheer", true)
	await run_nested(RS.FC_INTRO)
	for r in FC_ROUNDS.size():
		var key: String = FC_ROUNDS[r][0]
		var ids: Array = FC_ROUNDS[r][1]
		await fade_out(0.4)
		var units: Array = []
		for i in ids.size():
			var u: Unit = fighters[ids[i]]
			unknock(u)
			u.visible = true
			u.global_position = rc + Vector3(-1.8 + i * 1.8 if ids.size() > 1 else 0.0, 0.05, -1.6)
			units.append(u)
		for i in party.size():
			party[i].global_position = rc + Vector3(-1.6 + i * 1.6, 0.05, 1.8)
		focus_override = rc
		await wait(0.2)
		fade_in(0.4)
		await run_nested(RS.FC_ROUND_INTRO[r])
		for id in ids:
			await run_nested(RS.FC_LINES[id])
		var res := await fight(key, { "enemies": units, "center": rc, "lose_ends": true })
		if res != "win":
			await run_nested(RS.FC_LOST)
			Game.heal_all()
			await _fc_reset()
			return
		for u in units:
			u.visible = false   # they limp off to the back
		if r < FC_ROUNDS.size() - 1:
			Game.heal_all()
			await run_nested(RS.FC_BETWEEN)
	Game.add_gold(FC_PRIZE)
	Game.give_gear("championship_belt")
	Game.set_flag("fightClubDone")
	await run_nested(RS.FC_WIN)
	show_toast("+%d Gold · Rat Hawk Fight Club Championship Belt (trinket: +12%% crit chance)" % FC_PRIZE, 3.5)
	await _fc_reset()

# 1v1 Solo (Batch 4, 11/30): one of the trio takes the Possum's spot in the bracket; three 1v1 matches
# (Hamster, the winner of Mole Rat vs Squirrel, then Big Back). Same prize as the team run, once.
func _fight_club_solo(id: String) -> void:
	var rc := Vector3(ARENA.x, ARENA_PIT + 0.5, ARENA.z - 1.0)
	var me: Unit = null
	for u in party:
		if u.id == id:
			me = u
	if me == null:
		return
	var nm: String = CHAR_NAME.get(id, id.capitalize())
	fighters_busy = true
	set_meta("fc_cheer", true)
	Game.heal_all()
	await run_nested(_fc_fill(RS.FC_SOLO_INTRO, { "name": nm }))
	var sf: String = ["mole_rat", "squirrel"].pick_random()
	var bracket := [["fc_solo_qf", "hamster"], ["fc_solo_sf_" + sf, sf], ["fc_solo_final", "big_back"]]
	for r in bracket.size():
		var key: String = bracket[r][0]
		var foe: Unit = fighters[bracket[r][1]]
		await fade_out(0.4)
		unknock(foe)
		foe.visible = true
		foe.global_position = rc + Vector3(0, 0.05, -1.6)
		me.global_position = rc + Vector3(0, 0.05, 1.8)
		var side := -1.0
		for u in party:   # the other two watch from the ring ropes
			if u != me:
				u.global_position = rc + Vector3(4.2 * side, 0.05, 3.2)
				side = 1.0
		focus_override = rc
		await wait(0.2)
		fade_in(0.4)
		await run_nested(_fc_fill(RS.FC_SOLO_ROUND[r], { "name": nm }))
		await run_nested(RS.FC_LINES[bracket[r][1]])
		var res := await fight(key, { "enemies": [foe], "center": rc, "lose_ends": true, "party": [id] })
		if res != "win":
			await run_nested(_fc_fill(RS.FC_SOLO_LOST, { "name": nm.to_upper() }))
			Game.heal_all()
			await _fc_reset()
			return
		foe.visible = false
		if r < bracket.size() - 1:
			Game.heal_all()
			await run_nested(RS.FC_BETWEEN)
	if not Game.flag("fightClubDone"):
		Game.add_gold(FC_PRIZE)
		Game.give_gear("championship_belt")
		Game.set_flag("fightClubDone")
		await run_nested(_fc_fill(RS.FC_SOLO_WIN, { "name": nm.to_upper() }))
		show_toast("+%d Gold · Rat Hawk Fight Club Championship Belt (trinket: +12%% crit chance)" % FC_PRIZE, 3.5)
	await _fc_reset()

func _fc_fill(steps: Array, vals: Dictionary) -> Array:
	var out := []
	for st in steps:
		var d: Dictionary = (st as Dictionary).duplicate(true)
		if d.has("line"):
			d["line"] = String(d["line"]).format(vals)
		out.append(d)
	return out

# Spectate & bet (Batch 4): an undercard match between two pit fighters. Pick a side, bet chips (scales with your
# stack, ALL IN included), watch it play out in the ring. Odds follow how tough each fighter is.
const FC_RATING := { "possum": 1.0, "hamster": 0.9, "mole_rat": 1.2, "squirrel": 1.0, "capybara": 1.4, "raccoon": 1.6, "beaver": 1.7, "big_back": 3.2 }

func _fc_moves(id: String) -> Array:
	for k in ["fc_round1", "fc_round2", "fc_round3", "fc_final"]:
		for E in CombatD.FIGHTS[k]["enemies"]:
			if E["tex"] == "casino_fighter_" + id:
				return E["moves"]
	return [["Haymaker", 10, "{e} swings at {t}."]]

func _fc_spectate() -> void:
	var ann := { "who": "rat", "name": "Rat (Announcer)", "portrait": "casino_fighter_announcer" }
	var pool := FC_ORDER.duplicate()
	if randf() > 0.15:
		pool.erase("big_back")   # the Champ only shows up on the undercard now and then
	pool.shuffle()
	var a: String = pool[0]
	var b: String = pool[1]
	var ra: float = FC_RATING[a]
	var rb: float = FC_RATING[b]
	var pa := ra / (ra + rb)
	var mult_a := maxf(1.2, snappedf(0.92 / pa, 0.1))
	var mult_b := maxf(1.2, snappedf(0.92 / (1.0 - pa), 0.1))
	var na: String = FC_FIGHTERS[a][0]
	var nb: String = FC_FIGHTERS[b][0]
	set_meta("fc_pick", "none")
	set_meta("fc_bet", 0)
	var intro := ann.duplicate()
	intro["line"] = "UNDERCARD! In this corner: %s! In THAT corner: %s! Place your bets, rodents!" % [na, nb]   # DRAFT
	var steps: Array = [intro]
	if Game.chips <= 0:
		steps.append_array(RS.FC_SPEC_BROKE)
		steps.append({ "choice": [{ "text": "Just watch", "steps": [] }, { "text": "Leave", "steps": [{ "do": "fc_pick_none" }] }] })   # DRAFT
		set_meta("fc_pick", "watch")
	else:
		steps.append({ "choice": [
			{ "text": "Bet on %s (pays %.1fx)" % [na, mult_a], "steps": [{ "do": "fc_pick_a" }] },   # DRAFT
			{ "text": "Bet on %s (pays %.1fx)" % [nb, mult_b], "steps": [{ "do": "fc_pick_b" }] },   # DRAFT
			{ "text": "Just watch", "steps": [] },   # DRAFT
		] })
		set_meta("fc_pick", "watch")
	await run_nested(steps)
	var pick: String = get_meta("fc_pick", "none")
	if pick == "none":
		return
	var bet := 0
	if pick == "a" or pick == "b":
		var c := Game.chips
		var opts: Array = [maxi(1, c / 10), maxi(1, c / 4), maxi(1, c / 2), c]
		set_meta("fc_bet_opts", opts)
		var q := ann.duplicate()
		q["line"] = "How much on %s?" % (na if pick == "a" else nb)   # DRAFT
		await run_nested([q, { "choice": [
			{ "text": "%d chips" % opts[0], "steps": [{ "do": "fc_bet_0" }] },
			{ "text": "%d chips" % opts[1], "steps": [{ "do": "fc_bet_1" }] },
			{ "text": "%d chips" % opts[2], "steps": [{ "do": "fc_bet_2" }] },
			{ "text": "ALL IN (%d chips)" % opts[3], "steps": [{ "do": "fc_bet_3" }] },   # DRAFT
		] }])
		bet = clampi(int(get_meta("fc_bet", 0)), 0, Game.chips)
		if bet > 0:
			Game.add_chips(-bet)
	var a_wins := randf() < pa
	await _fc_bout(a, b, a_wins)
	var won_id := a if a_wins else b
	if bet > 0:
		var mine := (pick == "a" and a_wins) or (pick == "b" and not a_wins)
		var wn: String = FC_FIGHTERS[won_id][0]
		var mn: String = (na if pick == "a" else nb)
		if mine:
			var pay := int(round(bet * (mult_a if pick == "a" else mult_b)))
			Game.add_chips(pay)
			show_toast(RS.FC_SPEC_WIN.format({ "fighter": wn, "chips": pay - bet }), 3.0)
			play_sound("sfx_pop")
		else:
			show_toast(RS.FC_SPEC_LOSE.format({ "fighter": mn, "chips": bet }), 3.0)
			if Game.chips <= 0:
				Game.achieve("broke_ahh_jit")
	await _fc_reset()

# The undercard bout itself: two pit fighters trade their real moves in the ring until the loser drops
func _fc_bout(a: String, b: String, a_wins: bool) -> void:
	var rc := Vector3(ARENA.x, ARENA_PIT + 0.5, ARENA.z - 1.0)
	var ua: Unit = fighters[a]
	var ub: Unit = fighters[b]
	fighters_busy = true
	set_meta("fc_cheer", true)
	await fade_out(0.4)
	for u in [ua, ub]:
		unknock(u)
		u.visible = true
	ua.global_position = rc + Vector3(-1.6, 0.05, -0.6)
	ub.global_position = rc + Vector3(1.6, 0.05, -0.6)
	for i in party.size():
		party[i].global_position = rc + Vector3(-3.0 + i * 3.0, 0.05, 3.6)
	focus_override = rc
	await wait(0.2)
	fade_in(0.4)
	await wait(0.6)
	var hp := { a: 100.0, b: 100.0 }
	var win_id := a if a_wins else b
	var lose_id := b if a_wins else a
	var swings := randi_range(6, 8)   # the loser drops on the last swing
	var turn := a if randf() < 0.5 else b
	for k in swings:
		if k == swings - 1:
			turn = win_id
		var att: Unit = fighters[turn]
		var tgt_id: String = b if turn == a else a
		var tgt: Unit = fighters[tgt_id]
		var mv: Array = _fc_moves(turn).pick_random()
		var dmg: float
		if tgt_id == lose_id:
			dmg = hp[tgt_id] if k == swings - 1 else randf_range(14.0, 24.0)
		else:
			dmg = randf_range(8.0, 16.0)
		hp[tgt_id] = maxf(1.0 if tgt_id == win_id else 0.0, hp[tgt_id] - dmg)
		var home := att.global_position
		var tw := create_tween()
		tw.tween_property(att, "global_position", home.lerp(tgt.global_position, 0.45), 0.16)
		tw.tween_property(att, "global_position", home, 0.22)
		hop(att, 0.35)
		char_label(att, String(mv[0]) + "!", 1.1, att.height_m + 0.5, Color("#ffd27a"))
		await wait(0.18)
		play_sound("sfx_punch")
		shake = 0.18
		var tl := char_label(tgt, "-%d" % int(dmg), 0.9, tgt.height_m + 0.15, Color("#ff6a5a"))
		tl.font_size = 34
		knock(tgt, 12.0 * (1.0 if tgt_id == b else -1.0), 0.1)
		await wait(0.35)
		if hp[tgt_id] > 0.0:
			unknock(tgt)
		await wait(0.45)
		turn = tgt_id
	var loser: Unit = fighters[lose_id]
	knock(loser, 90.0 * (1.0 if lose_id == b else -1.0), 0.35)
	var winner: Unit = fighters[win_id]
	unknock(winner)
	hop(winner, 0.6)
	char_label(winner, "WINNER!", 2.0, winner.height_m + 0.6, Color("#7dff9a"))   # DRAFT
	show_toast("%s wins the undercard!" % FC_FIGHTERS[win_id][0], 2.2)   # DRAFT
	await wait(1.8)

func _fc_reset() -> void:
	await fade_out(0.4)
	for id in fighters:
		var u: Unit = fighters[id]
		unknock(u)
		u.visible = true
		u.global_position = u.get_meta("home") + Vector3(0, 0.05, 0)
	place_party(ARENA_ANNOUNCER + Vector3(1.2, 0, 1.6), Vector3(0, 0, -1))
	focus_override = null
	set_meta("fc_cheer", false)
	fighters_busy = false
	await wait(0.2)
	fade_in(0.4)

# ---------------------------------------------------------------- casino round 3 (Asar 11/29)

# A box with no collision, from a material, inside parent. (shorthand for the builders below)
func _bx(parent: Node3D, pos: Vector3, size: Vector3, m: Material, yaw := 0.0) -> MeshInstance3D:
	return Models.block(parent, pos, size, m, yaw)

func _glass_mat() -> StandardMaterial3D:
	var g := StandardMaterial3D.new()
	g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	g.albedo_color = Color(0.6, 0.8, 1.0, 0.16)
	g.roughness = 0.05
	g.metallic = 0.2
	g.cull_mode = BaseMaterial3D.CULL_DISABLED
	return g

# Scrounge's Junk Emporium: flush with the back wall, shelves of junk behind him, a counter between you and him,
# a striped awning, barrels + crates spilling out the sides. He stands behind the counter.
func _scrounge_shop(wood: Material) -> void:
	var c := STALL
	var back := CZ_BACK + 0.5   # the wall's face
	var plank := Models.mat("weathered_planks", 0.8, Color(0.62, 0.48, 0.34))
	var w := 5.2
	# back shelves against the wall, loaded with junk
	for k in 3:
		var y := 0.55 + k * 0.7
		_bx(self, Vector3(c.x, y, back + 0.3), Vector3(w - 0.4, 0.06, 0.55), plank)
	for sx in [-1.0, 1.0]:
		_bx(self, Vector3(c.x + sx * (w / 2.0 - 0.25), 1.15, back + 0.3), Vector3(0.08, 2.3, 0.55), plank)
	var junk := [["wine_bottles_01", 1.0, 0.0], ["brass_vase_04", 0.35, 0.0], ["CheeseBox_01", 0.3, 0.0], ["boombox", 0.3, 0.0],
		["wooden_lantern_01", 0.0, 0.55], ["Megaphone_01", 0.28, 0.0], ["CashRegister_01", 0.28, 0.0], ["dartboard", 0.3, 0.0]]
	for k in 9:
		var j: Array = junk[k % junk.size()]
		var row := k % 3
		var x := c.x - w / 2.0 + 0.7 + (k / 3) * 1.6 + (row * 0.35)
		var p := Vector3(x, 0.58 + row * 0.7, back + 0.32)
		if j[1] > 0.0:
			_prop(j[0], p, randf() * TAU, j[1])
		else:
			Models.place(self, j[0], p, randf() * TAU, j[2] if j[2] > 0.0 else 1.0)
	# the counter, junk on top
	_bx(self, Vector3(c.x, 0.5, c.z + 0.55), Vector3(w - 0.6, 1.0, 0.7), wood)
	_bx(self, Vector3(c.x, 1.02, c.z + 0.55), Vector3(w - 0.4, 0.06, 0.85), plank)
	Util.static_box(self, Vector3(c.x, 0.6, c.z + 0.55), Vector3(w - 0.6, 1.2, 0.7))
	_prop("CheeseBox_01", Vector3(c.x - 1.4, 1.05, c.z + 0.5), 0.4, 0.3)
	Models.place(self, "wooden_lantern_01", Vector3(c.x + 1.5, 1.05, c.z + 0.5), 0.0, 0.6)
	_prop("brass_vase_04", Vector3(c.x - 0.5, 1.05, c.z + 0.55), 0.0, 0.32)
	# sides: you can't walk round behind him
	for sx in [-1.0, 1.0]:
		Util.static_box(self, Vector3(c.x + sx * (w / 2.0 - 0.1), 1.0, (back + c.z + 0.9) / 2.0), Vector3(0.3, 2.0, c.z + 0.9 - back))
		_bx(self, Vector3(c.x + sx * (w / 2.0 - 0.1), 1.3, c.z + 0.9), Vector3(0.14, 2.6, 0.14), wood)   # awning posts
	# striped awning
	var red := Util.mat(Color(0.75, 0.16, 0.14))
	var cream := Util.mat(Color(0.95, 0.88, 0.7))
	var stripes := 8
	for k in stripes:
		var st := _bx(self, Vector3(c.x - w / 2.0 + (k + 0.5) * (w / stripes), 2.6, (back + c.z + 1.3) / 2.0),
			Vector3(w / stripes + 0.01, 0.05, c.z + 1.3 - back), red if k % 2 == 0 else cream)
		st.rotation.x = 0.22
	for k in stripes:   # scalloped edge
		_bx(self, Vector3(c.x - w / 2.0 + (k + 0.5) * (w / stripes), 2.32, c.z + 1.32), Vector3(w / stripes * 0.9, 0.22, 0.04), red if k % 2 == 1 else cream)
	wood_sign("sign_scrounge", "SCROUNGE'S\nJUNK EMPORIUM", Vector3(c.x, 3.25, back + 0.1), 0.0, 2.0, 0.6)   # DRAFT
	# spill-over outside: barrels, crates, a sack pile
	for side in [[-1.0, 0.0], [1.0, 0.6]]:
		var sx: float = side[0]
		Models.place(self, "wooden_crate_02", Vector3(c.x + sx * (w / 2.0 + 0.7), 0, c.z + 0.2), side[1], 0.75, true, Color(0.7, 0.62, 0.52))
		Models.place(self, "wooden_bucket_02", Vector3(c.x + sx * (w / 2.0 + 0.5), 0, c.z + 1.3), 0.0, 1.0)
	Models.place(self, "wooden_crate_02", Vector3(c.x - w / 2.0 - 0.7, 0.75, c.z + 0.2), 0.7, 0.5, false, Color(0.7, 0.62, 0.52))
	_clight(Vector3(c.x, 2.2, c.z + 0.2), Color(1.0, 0.75, 0.45), 1.3, 5.0, 4.0)

# The podcast booth (left of the Crumb Bar, against the back wall): acoustic foam, glass front with a door, a desk with
# two boom mics + headphones + a laptop, a ring light, a camera, a couch, a neon sign. (Asar 11/29)
func _podcast_booth(wood: Material) -> void:
	var c := POD_C
	var back := CZ_BACK + 0.5
	var front := back + 6.0
	var w := 6.6
	var x0 := c.x - w / 2.0
	var x1 := c.x + w / 2.0
	var panel := Util.mat(Color(0.12, 0.11, 0.14), 0.9)
	var foam := Util.mat(Color(0.2, 0.18, 0.24), 1.0)
	var trim := _gold
	_bx(self, Vector3(c.x, 0.075, (back + front) / 2.0), Vector3(w, 0.15, front - back), Models.mat("rough_linen", 0.8, Color(0.22, 0.2, 0.26)))
	for x in [x0, x1]:   # side walls
		_bx(self, Vector3(x, 1.6, (back + front) / 2.0), Vector3(0.2, 3.2, front - back), panel)
		Util.static_box(self, Vector3(x, 1.5, (back + front) / 2.0), Vector3(0.2, 3.0, front - back))
	_bx(self, Vector3(c.x, 3.25, (back + front) / 2.0), Vector3(w + 0.2, 0.15, front - back), panel)   # roof frame (open look)
	# glass front with a door gap in the middle
	var glass := _glass_mat()
	var door_w := 1.5
	for sx in [-1.0, 1.0]:
		var seg := (w - door_w) / 2.0
		var cx: float = c.x + sx * (door_w / 2.0 + seg / 2.0)
		_bx(self, Vector3(cx, 1.6, front), Vector3(seg, 3.2, 0.06), glass)
		_bx(self, Vector3(cx, 0.06, front), Vector3(seg, 0.12, 0.12), trim)
		_bx(self, Vector3(c.x + sx * door_w / 2.0, 1.6, front), Vector3(0.08, 3.2, 0.1), trim)
		Util.static_box(self, Vector3(cx, 1.5, front), Vector3(seg, 3.0, 0.15))
	_bx(self, Vector3(c.x, 3.18, front), Vector3(w, 0.12, 0.12), trim)
	# foam tiles on the back + side walls
	for i in 9:
		for j in 4:
			var t := _bx(self, Vector3(x0 + 0.55 + i * 0.68, 0.55 + j * 0.65, back + 0.06 + 0.04 * ((i + j) % 2)), Vector3(0.6, 0.58, 0.1), foam)
			t.rotation.z = 0.0 if (i + j) % 2 == 0 else PI / 2
	# the desk, mics, headphones, laptop
	var desk_c := Vector3(c.x + 0.4, 0, back + 2.3)
	_bx(self, desk_c + Vector3(0, 0.78, 0), Vector3(2.6, 0.06, 0.9), wood)
	for sx in [-1.0, 1.0]:
		_bx(self, desk_c + Vector3(sx * 1.2, 0.4, 0), Vector3(0.08, 0.76, 0.8), wood)
	Util.static_box(self, desk_c + Vector3(0, 0.45, 0), Vector3(2.6, 0.9, 0.9))
	var black := Util.mat(Color(0.08, 0.08, 0.09), 0.4)
	for sx in [-1.0, 1.0]:
		var base := desk_c + Vector3(sx * 0.75, 0.81, -0.25)
		Models.cylinder(self, base, 0.06, 0.06, 0.04, black, 10)
		_tube(base + Vector3(0, 0.02, 0), base + Vector3(sx * -0.1, 0.42, 0.25), black, 0.015)
		_tube(base + Vector3(sx * -0.1, 0.42, 0.25), base + Vector3(sx * -0.2, 0.32, 0.5), black, 0.015)
		var mic := Models.cylinder(self, base + Vector3(sx * -0.2, 0.22, 0.5), 0.045, 0.045, 0.18, Util.mat(Color(0.25, 0.25, 0.28), 0.3), 12)
		mic.rotation.x = 0.4
		var hp := TorusMesh.new()   # headphones on the desk
		hp.inner_radius = 0.07
		hp.outer_radius = 0.09
		var hpi := Util.add_mesh(self, hp, black, desk_c + Vector3(sx * 0.35, 0.83, 0.25))
		hpi.rotation.x = PI / 2
	var lap := _bx(self, desk_c + Vector3(0, 0.82, 0.1), Vector3(0.45, 0.02, 0.32), Util.mat(Color(0.7, 0.72, 0.75), 0.3))
	lap.name = "Laptop"
	var scr := _bx(self, desk_c + Vector3(0, 0.98, -0.05), Vector3(0.45, 0.3, 0.02), _emit_mat(Color(0.5, 0.75, 1.0), 1.4))
	scr.rotation.x = -0.25
	_prop("GreenChair_01", desk_c + Vector3(-0.7, 0, 0.95), PI, 0.95, false, Color(0.6, 0.5, 0.9))
	_prop("GreenChair_01", desk_c + Vector3(0.7, 0, 0.95), PI, 0.95, false, Color(0.6, 0.5, 0.9))
	# ring light + camera on a tripod, a couch, a plant, a boombox
	var rl_c := Vector3(x0 + 0.9, 1.7, back + 4.2)
	Models.cylinder(self, Vector3(rl_c.x, 0.15, rl_c.z), 0.02, 0.02, 1.4, black, 6)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.28
	ring.outer_radius = 0.34
	var ri := Util.add_mesh(self, ring, _emit_mat(Color(1.0, 0.97, 0.9), 3.0), rl_c)
	ri.rotation = Vector3(PI / 2, 0, 0)
	ri.rotation.y = -0.6
	_prop("vintage_video_camera", Vector3(x1 - 1.0, 0.15, back + 4.6), PI + 0.5, 1.2)
	_prop("Sofa_01", Vector3(x0 + 1.4, 0.15, back + 0.9), 0.0, 0.8, false, Color(0.55, 0.45, 0.8))
	_prop("calathea_orbifolia_01", Vector3(x1 - 0.5, 0.15, back + 0.6), 0.0, 1.0)
	_prop("boombox", Vector3(x1 - 1.1, 0.15, back + 0.6), 0.3, 0.4)
	# neon: the show's name on the back wall + ON AIR over the door
	var name_lbl := Label3D.new()
	name_lbl.text = "THE SQUEAK EASY"   # (Ebain's podcast video, HANDOFF)
	name_lbl.font_size = 64
	name_lbl.pixel_size = 0.007
	name_lbl.outline_size = 14
	name_lbl.outline_modulate = Color(0.4, 0.05, 0.4)
	name_lbl.modulate = Color("#ff7bf2")
	name_lbl.position = Vector3(c.x + 0.4, 2.85, back + 0.2)
	add_child(name_lbl)
	var onair := Label3D.new()
	onair.text = "ON AIR"
	onair.font_size = 44
	onair.pixel_size = 0.006
	onair.outline_size = 10
	onair.modulate = Color("#ff3b3b")
	onair.position = Vector3(c.x, 3.55, front + 0.05)
	add_child(onair)
	var led := _emit_mat(Color(0.65, 0.3, 1.0), 2.5)
	for x in [x0 + 0.12, x1 - 0.12]:
		_bx(self, Vector3(x, 0.2, (back + front) / 2.0), Vector3(0.04, 0.04, front - back - 0.2), led)
	_clight(Vector3(c.x, 2.6, back + 2.6), Color(0.9, 0.55, 1.0), 1.6, 6.0, 5.0)

# The Wheel Rat's wheel: a real 3D hamster wheel against the east wall that spins while he runs (Asar 11/29).
# The rat inside is a 3D model (assets/props/wheel_rat.glb, running) when it's there, else a card.
# (Asar 11/29) the Rat Race table: Meshy model from Asar's reference (6 lanes, 6 rats, 1-6 board, betting stations).
# Same footprint as the old placeholder oval (about 9.4 x 5.1 m, long side along X, the board at the back), but the
# height is squashed so the track sits waist-high: scaled uniformly it would stand 2.8 m tall.
const RACE_LEN := 9.4        # metres along X
const RACE_TOP := 0.9        # height of the track surface
func _rat_race_table(c: Vector3) -> void:
	var glb := "res://assets/props/rat_race.glb"
	if not ResourceLoader.exists(glb):
		return
	var m: Node3D = (load(glb) as PackedScene).instantiate()
	add_child(m)
	var box := Models.aabb(m)
	var s := RACE_LEN / maxf(0.01, box.size.x)
	# the track surface is the model's y = 0 (most of its verts sit there); the cabinet goes down to box.position.y
	var sy := RACE_TOP / maxf(0.01, -box.position.y)
	m.scale = Vector3(s, sy, s)
	m.position = Vector3(c.x - (box.position.x + box.size.x * 0.5) * s, -box.position.y * sy,
		c.z - (box.position.z + box.size.z * 0.5) * s)
	m.name = "RatRaceTable"
	# stadium-shaped collision: a box over the straight part plus a cylinder at each round end
	var w := box.size.z * s * 0.94
	var straight := maxf(0.1, RACE_LEN - w)
	Util.static_box(self, Vector3(c.x, 0.6, c.z), Vector3(straight, 1.2, w))
	for sx in [-1.0, 1.0]:
		Util.static_cyl(self, Vector3(c.x + sx * straight * 0.5, 0.0, c.z), w * 0.5, 1.2)

var wheel_spin: Node3D
var wheel_runner: Node3D
func _wheel_rig() -> void:
	# (Asar 11/29) turned 90° so the wheel sits flat against the east wall (axle along X, out of the wall); the rat
	# runs facing south, toward the arena doorway.
	var c := WHEEL_RAT
	var r := 0.95
	var yaw := PI / 2
	var L := func(v: Vector3) -> Vector3: return c + v.rotated(Vector3.UP, yaw)   # rig-local → world
	var root := Node3D.new()
	root.position = c + Vector3(0, r + 0.25, 0)
	root.rotation.y = yaw
	add_child(root)
	var hub: Vector3 = Vector3(0, r + 0.25, 0)
	var stand := Models.mat("rusty_metal_02", 0.6, Color(0.7, 0.6, 0.45))
	for sz in [-1.0, 1.0]:   # A-frame legs either side, axle along the rig's Z
		for sx in [-1.0, 1.0]:
			_tube(L.call(Vector3(sx * 0.55, 0, sz * 0.42)), L.call(hub + Vector3(0, 0, sz * 0.42)), stand, 0.035)
	_tube(L.call(hub + Vector3(0, 0, -0.45)), L.call(hub + Vector3(0, 0, 0.45)), stand, 0.04)
	wheel_spin = Node3D.new()
	root.add_child(wheel_spin)
	var rim := _gold
	for sz in [-0.3, 0.3]:
		var tm := TorusMesh.new()
		tm.inner_radius = r - 0.04
		tm.outer_radius = r + 0.03
		tm.rings = 40
		var t := Util.add_mesh(wheel_spin, tm, rim, Vector3(0, 0, sz))
		t.rotation.x = PI / 2
		for k in 6:   # spokes
			var a := k * TAU / 6.0
			var sp := Models.block(wheel_spin, Vector3(cos(a) * r * 0.5, sin(a) * r * 0.5, sz), Vector3(r, 0.04, 0.03), stand)
			sp.rotation.z = a
	var rung_m := Models.mat("weathered_planks", 0.5, Color(0.6, 0.45, 0.3))
	for k in 22:   # rungs he runs on
		var a := k * TAU / 22.0
		var rg := Models.cylinder(wheel_spin, Vector3(cos(a) * r, sin(a) * r, -0.3), 0.025, 0.025, 0.6, rung_m, 6)
		rg.rotation.x = PI / 2
		rg.position = Vector3(cos(a) * r, sin(a) * r, 0)
	var axle := Models.cylinder(wheel_spin, Vector3(0, 0, -0.32), 0.09, 0.09, 0.64, rim, 12)
	axle.rotation.x = PI / 2
	axle.position = Vector3.ZERO
	Util.static_box(self, root.position, Vector3(1.0, 2.3, 1.4))
	var glb := "res://assets/props/wheel_rat.glb"
	if ResourceLoader.exists(glb):
		wheel_runner = (load(glb) as PackedScene).instantiate()
		root.add_child(wheel_runner)
		var box := Models.aabb(wheel_runner)
		var sc := 0.62 / maxf(0.01, box.size.y)
		wheel_runner.scale = Vector3.ONE * sc
		wheel_runner.position = Vector3(0, -r + 0.03 - box.position.y * sc, 0)
		wheel_runner.rotation.y = -PI / 2   # faces the rig's -X = world +Z (south, the arena doorway); the rungs move north under him
		var ap: AnimationPlayer = wheel_runner.find_child("AnimationPlayer", true, false)
		if ap:
			var pick := ""
			for a in ap.get_animation_list():
				if "run" in a.to_lower():
					pick = a
					break
			if pick == "" and ap.get_animation_list().size() > 0:
				pick = ap.get_animation_list()[0]
			if pick != "":
				ap.get_animation(pick).loop_mode = Animation.LOOP_LINEAR
				ap.play(pick)
	else:   # (until the 3D model is in) a little rat card running at the bottom of the wheel
		var sp := Sprite3D.new()
		sp.texture = load("res://assets/characters/rat.png")
		sp.pixel_size = 0.6 / maxf(1.0, sp.texture.get_height())
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		sp.position = Vector3(0, -r + 0.33, 0)
		root.add_child(sp)
		wheel_runner = sp
	_clight(root.position + Vector3(-1.4, 0.8, 0.0), Color(1.0, 0.85, 0.5), 1.2, 4.0, 3.5)

func _wheel_tick(delta: float) -> void:
	if wheel_spin:
		wheel_spin.rotation.z += delta * (2.6 if lights_on else 0.0)   # he stops: the lights go out
	if wheel_runner is Sprite3D:
		wheel_runner.position.y = -0.95 + 0.33 + (absf(sin(Time.get_ticks_msec() / 90.0)) * 0.06 if lights_on else 0.0)
	if wheel_rat and wheel_rat.sprite and wheel_rat.sprite.transparency < 1.0:
		wheel_rat.sprite.transparency = 1.0   # the wheel rig shows him; the Unit stays for talking + his name tag
		wheel_rat.sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# The doorway to the Fight Club in the east wall: a gold arch with marquee bulbs, red curtains, braziers,
# fighter posters, a huge neon sign and a red glow from the tunnel beyond. (Asar: "super epic and awesome")
func _arena_doorway(wall: Material) -> void:
	var d := ARENA_DOOR
	var x := CX
	var half := 2.6
	_cwall_x_seg(x, d.z - half, d.z + half, 4.8, wall)   # the wall over the door
	var hole := Util.mat(Color(0.02, 0.0, 0.0))
	hole.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_bx(self, Vector3(x + 2.6, 2.4, d.z), Vector3(0.2, 4.8, half * 2.0), hole)   # the tunnel's dark end
	var red_wall := Util.mat(Color(0.35, 0.04, 0.05), 0.8)
	for sz in [-1.0, 1.0]:
		_bx(self, Vector3(x + 1.3, 2.4, d.z + sz * half), Vector3(2.6, 4.8, 0.2), red_wall)
	_bx(self, Vector3(x + 1.3, 4.85, d.z), Vector3(2.6, 0.1, half * 2.0), red_wall)
	_bx(self, Vector3(x + 1.3, 0.03, d.z), Vector3(2.6, 0.02, 2.4), Models.mat("floral_jacquard", 1.4, Color(0.75, 0.12, 0.14)))
	Util.static_box(self, Vector3(x + 0.7, 1.5, d.z), Vector3(0.4, 3.0, half * 2.0))   # you go in with E, not by walking
	var rg := OmniLight3D.new()
	rg.light_color = Color(1.0, 0.18, 0.1)
	rg.light_energy = 3.0
	rg.omni_range = 6.0
	rg.position = Vector3(x + 1.8, 2.0, d.z)
	add_child(rg)
	add_glow(Vector3(x - 1.0, 1.0, d.z), Color(1.0, 0.3, 0.2), 4.0, func(): return 0.8, true)
	# gold pillars + arch beam, marquee bulbs around the frame
	var gold := _gold
	for sz in [-1.0, 1.0]:
		_bx(self, Vector3(x - 0.65, 2.5, d.z + sz * (half + 0.3)), Vector3(0.5, 5.0, 0.6), gold)
		_bx(self, Vector3(x - 0.65, 0.2, d.z + sz * (half + 0.3)), Vector3(0.8, 0.4, 0.9), gold)
	_bx(self, Vector3(x - 0.65, 5.05, d.z), Vector3(0.55, 0.6, half * 2.0 + 1.6), gold)
	var bulb := _emit_mat(Color(1.0, 0.85, 0.5), 4.0)
	for k in 26:
		var t := float(k) / 25.0
		var p := Vector3(x - 0.93, 0, 0)
		if t < 0.3:
			p += Vector3(0, 0.4 + t / 0.3 * 4.3, d.z - half - 0.05)
		elif t < 0.7:
			p += Vector3(0, 4.75, d.z - half + (t - 0.3) / 0.4 * half * 2.0)
		else:
			p += Vector3(0, 4.7 - (t - 0.7) / 0.3 * 4.3, d.z + half + 0.05)
		var sm := SphereMesh.new()
		sm.radius = 0.06
		sm.height = 0.12
		var b := Util.add_mesh(self, sm, bulb, p)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# red velvet curtains, tied back
	var velvet := Models.mat("scuba_suede", 1.0, Color(0.55, 0.05, 0.08))
	for sz in [-1.0, 1.0]:
		var cu := _bx(self, Vector3(x - 0.45, 2.3, d.z + sz * (half - 0.35)), Vector3(0.12, 4.4, 0.75), velvet)
		cu.rotation.x = sz * 0.12
		_bx(self, Vector3(x - 0.5, 1.4, d.z + sz * (half - 0.2)), Vector3(0.14, 0.1, 0.5), gold)
	# braziers on either side
	for sz in [-1.0, 1.0]:
		var bp := Vector3(x - 1.2, 0, d.z + sz * (half + 1.6))
		Models.cylinder(self, bp, 0.18, 0.12, 1.1, gold, 12)
		Models.cylinder(self, bp + Vector3(0, 1.1, 0), 0.38, 0.2, 0.3, gold, 16)
		var fl := Fx.flames(0.55)
		fl.position = bp + Vector3(0, 1.45, 0)
		add_child(fl)
		_clight(bp + Vector3(0, 1.8, 0), Color(1.0, 0.55, 0.2), 1.6, 5.0, 4.0)
	# posters of tonight's card in gold frames
	var posters := ["casino_fighter_big_back", "casino_fighter_raccoon", "casino_fighter_mole_rat", "casino_fighter_capybara"]
	for k in posters.size():
		var sz := -1.0 if k < 2 else 1.0
		var pz := d.z + sz * (half + 3.4 + (k % 2) * 2.2)
		_bx(self, Vector3(x - 0.52, 2.5, pz), Vector3(0.06, 2.0, 1.5), gold)
		_bx(self, Vector3(x - 0.55, 2.5, pz), Vector3(0.04, 1.85, 1.35), Util.mat(Color(0.1, 0.02, 0.03)))
		var sp := Sprite3D.new()
		sp.texture = load("res://assets/characters/%s.png" % posters[k])
		sp.pixel_size = 1.6 / maxf(1.0, sp.texture.get_height())
		sp.rotation.y = -PI / 2
		sp.position = Vector3(x - 0.58, 2.45, pz)
		sp.shaded = false
		add_child(sp)
	var sign := Label3D.new()
	sign.text = "FIGHT CLUB"
	sign.font_size = 150
	sign.pixel_size = 0.012
	sign.outline_size = 20
	sign.outline_modulate = Color(0.45, 0.02, 0.0)
	sign.modulate = Color("#ff5a2a")
	sign.rotation.y = -PI / 2
	sign.position = Vector3(x - 0.5, 5.75, d.z)
	add_child(sign)
	var sold := Label3D.new()
	sold.text = "TONIGHT · SOLD OUT"   # DRAFT
	sold.font_size = 44
	sold.pixel_size = 0.0065
	sold.outline_size = 8
	sold.modulate = Color("#ffd27a")
	sold.rotation.y = -PI / 2
	sold.position = Vector3(x - 0.5, 4.75, d.z)
	add_child(sold)
	_neon_frame(Vector3(x - 0.5, 5.75, d.z), Vector3.FORWARD, 7.4, 1.5, Color(1.0, 0.3, 0.15), 3.5)
	var sp1 := _spot(Vector3(x - 3.5, 7.0, d.z), Color(1.0, 0.4, 0.25), 6.0, 10.0, 28.0)
	sp1.rotation = Vector3(-1.0, PI / 2, 0)

func _cwall_x_seg(x: float, z0: float, z1: float, y0: float, wall: Material) -> void:
	var h := 6.0 - y0
	Models.block(self, Vector3(x, y0 + h / 2.0, (z0 + z1) / 2.0), Vector3(1.0, h, z1 - z0), wall)

func _tag(u: Unit, text: String, h: float) -> Label3D:
	var tag := Label3D.new()
	tag.text = text
	tag.font_size = 28
	tag.pixel_size = 0.0065
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#ffcf9a")
	tag.position = Vector3(0, h, 0)
	u.add_child(tag)
	return tag

func _apply_colony_state() -> void:
	var done: String = str(Game.flags.get("ratsDone", ""))
	shortcut_node.visible = done == "lore"
	if done == "cracker":
		(cracker_rat.get_meta("tag") as Label3D).text = "Rat (Had a Cracker)"   # DRAFT
	elif done == "king":   # old saves (that choice is gone): the King steps aside for King Skorn
		king.global_position = KING_POS + Vector3(-2.2, 0.05, 0.6)

# ---------------------------------------------------------------- after build
func _after_build() -> void:
	cave_amb = amb_loop("amb_cave", -8.0)   # slow drips in the dark (Ebain's sfx pack)
	casino_music = AreaMusic.new()
	if ResourceLoader.exists("res://assets/music/on_some_gambling_shi.ogg"):
		casino_music.track = load("res://assets/music/on_some_gambling_shi.ogg")
	casino_music.stages = PackedStringArray(["walk"])
	casino_music.volume_db = -9.0
	casino_music.duck_db = -20.0
	casino_music.gain_db = -60.0
	add_child(casino_music)
	arena_music = AreaMusic.new()
	if ResourceLoader.exists("res://assets/music/fight_night.ogg"):
		arena_music.track = load("res://assets/music/fight_night.ogg")
	arena_music.stages = PackedStringArray(["walk"])
	arena_music.volume_db = -8.0
	arena_music.duck_db = -19.0
	arena_music.gain_db = -60.0
	add_child(arena_music)
	var env: Environment = world_env.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_color = Color(0.42, 0.36, 0.38)
	env.ambient_light_energy = 0.75
	env.tonemap_exposure = 1.3
	env.fog_light_color = Color(0.02, 0.02, 0.025)
	env.fog_density = 0.018
	env.volumetric_fog_density = 0.018
	env.volumetric_fog_albedo = Color(0.9, 0.75, 0.6)
	env.glow_intensity = 0.8
	_glow_base = env.glow_hdr_threshold
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.ssr_depth_tolerance = 0.25
	sun_light.light_energy = 0.0
	sun_light.shadow_enabled = false
	sun_light.visible = false
	_apply_puzzle_state()
	_apply_colony_state()
	_build_chip_hud()
	charis_slot = F80.casino_spawn(self)   # Charis at the slots after his F80 questline (f80.gd)
	for i in LOOT.size():
		loot_nodes[i].visible = not Game.flag("caveLoot%d" % i)
	var done: String = str(Game.flags.get("ratsDone", ""))
	if done == "" or done == "fight":   # the colony's patrols (friendly once you've made peace)
		spawn_roamers("rats", Vector3(0, 0, 19.0), 2.6)
		spawn_roamers("rats", Vector3(0, 0, 9.5), 2.2)

# ================================================================ story + play
func _begin() -> void:
	# fell through the floor of the ruins: everyone face-down in the landing chamber
	Game.set_flag("caveEntered")
	busy = true
	freeze_all(true)
	for u in party:
		knock(u, 85.0, 0.01)
		if u.body3d and u.body3d.can_fall():   # 3D bodies start already lying there (not mid-fall) (Asar 11/30)
			u.body3d.set_down(true, true)
	play_sound("sfx_punch", -2.0, 0.55)
	shake = 0.5
	fade_in(1.4)
	await wait(1.6)
	for u in party:
		unknock(u)
		hop(u, 0.25)
		await wait(0.2)
	await run_dialogue(RS.LANDED)
	_walk_objective()
	stage = "walk"

func _walk_objective() -> void:
	if Game.flags.has("ratsDone"):
		objective("Explore the colony, or take the tunnel up to the ruins.", TUNNEL_OUT)
	elif not Game.flag("sealsSolved"):
		if leader and leader.global_position.z < 4.0:
			objective("Open the sealed door: get each boulder onto its plate.", DOOR)
		else:
			objective("Find a way out of the cave.", PZ)
	else:
		objective("Go through the rat door.", DOOR + Vector3(0, 0, -4))

func _push_dir(sym: String) -> Vector2i:
	var d: Vector3 = boulders[sym]["node"].global_position - leader.global_position
	if absf(d.x) > absf(d.z):
		return Vector2i(1 if d.x > 0 else -1, 0)
	return Vector2i(0, 1 if d.z > 0 else -1)

func _level_interactables() -> Array:
	var list: Array = []
	if stage != "walk":
		return list
	var lp := leader.global_position
	if in_side_room:
		list.append({ "id": "lever", "label": "the lever", "verb": "Pull", "pos": LEVER_POS, "h": 1.6, "r": 1.8, "steps": RS.LEVER if not Game.flag("sealsLever") else [{ "do": "crack_out" }] })
		list.append({ "id": "crack_back", "label": "the crack", "verb": "Squeeze back through", "pos": SIDE_IN + Vector3(-1.2, 0, 0), "h": 1.8, "r": 1.6, "steps": [{ "do": "crack_out" }] })
		return list
	for i in LOOT.size():
		if not Game.flag("caveLoot%d" % i):
			list.append({ "id": "loot_%d" % i, "label": "the crate" if LOOT[i][0] == "crate" else "the junk", "verb": "Search", "pos": LOOT[i][1], "h": 1.4, "r": 2.0, "steps": [{ "do": "loot_%d" % i }] })
	if lp.z > 27.0:
		list.append({ "id": "rope_up", "label": "the rope", "verb": "Look at", "pos": LANDING + Vector3(0.3, 0, -1.5), "h": 1.4, "r": 2.0, "steps": RS.ROPE_UP[leader.id] })
	# the puzzle
	if not Game.flag("sealsSolved") and lp.z < 4.0 and lp.z > -11.0:
		for sym in boulders:
			var b: Dictionary = boulders[sym]
			if b["cell"].x >= COLS:   # still stuck in the alcove behind the rubble
				continue
			var steps: Array = [{ "do": "push_" + sym }]
			if OWNER[sym] != leader.id:
				var no: Dictionary = { "spoon": RS.BIG_NO, "book": RS.BOOK_NO, "bowl": RS.LOTION_NO }[sym]
				steps = no[leader.id] + [{ "do": "hint_switch_" + sym }]
			list.append({ "id": "boulder_" + sym, "label": "the %s boulder" % B_NAME[sym], "verb": "Push", "node": b["node"], "h": 1.9, "r": 1.75, "steps": steps })
		list.append({ "id": "carving", "label": "the carving", "verb": "Read" if leader.id == "xylo" else "Look at", "pos": CARVING + Vector3(0.6, 0, 0), "h": 2.4, "r": 1.8,
			"steps": RS.CARVING_AGAIN if Game.flag("sealsRead") else RS.CARVING[leader.id] })   # (the "painting": Asar)
		list.append({ "id": "rope", "label": "the reset rope", "verb": "Pull", "pos": ROPE, "h": 1.8, "r": 1.6, "steps": _rope_steps() })
		list.append({ "id": "door_look", "label": "the sealed door", "verb": "Look at", "pos": DOOR + Vector3(0, 0, 0.8), "h": 3.0, "r": 1.9, "steps": RS.DOOR_LOOK[leader.id] })
		if not Game.flag("sealsLever"):
			list.append({ "id": "crack", "label": "the crack in the wall", "verb": "Squeeze through" if leader.id == "lykor" else "Look at", "pos": CRACK, "h": 2.0, "r": 2.1,
				"steps": RS.CRACK_LYKOR if leader.id == "lykor" else RS.CRACK_NO[_crack_key()] })
	# the casino
	var done: String = str(Game.flags.get("ratsDone", ""))
	if done != "":
		list.append({ "id": "king", "label": RS.KING, "verb": "Talk to", "node": king, "h": 2.0, "r": 6.2, "steps": RS.KING_TALK.get(done, RS.KING_TALK["trade"]) })
		list.append({ "id": "trader", "label": "Scrounge's Junk Emporium", "verb": "Shop at", "node": trader, "h": 1.6, "r": 2.8, "steps": RS.SCROUNGE_HI + [{ "choice": [
			{ "text": "Junk (gold)", "steps": [{ "do": "shop" }] }, # DRAFT (choice text)
			{ "text": "Prize shelf (chips)", "steps": [{ "do": "prize_shop" }] }, # DRAFT (choice text)
			{ "text": "Nah", "steps": [] }, # DRAFT (choice text)
		] }] })
		for u in crowd:
			if not u.visible:
				continue
			var key: String = u.get_meta("staff")
			if key == "cracker" and done == "cracker":
				key = "cracker_gone"
			if key == "announcer":   # signs you up for the Fight Club (step 5)
				list.append({ "id": "staff_announcer", "label": u.display_name, "verb": "Talk to", "node": u, "h": u.height_m + 0.4, "r": 2.2, "major": not Game.flag("fightClubDone"),
					"steps": RS.FC_DONE if Game.flag("fightClubDone") else RS.FC_ANNOUNCER })
				continue
			if key == "podcast" and Game.flag("podcastWatched"):
				key = "podcast_done"
			var st_steps: Array = _cage_steps() if key == "cashier" else RS.STAFF[key]
			list.append({ "id": "staff_" + str(u.get_meta("staff")) + str(crowd.find(u)), "label": u.display_name, "verb": "Talk to", "node": u,
				"h": u.height_m + 0.4, "r": 3.0 if key == "guard" else (2.7 if key == "cashier" else 1.8), "steps": st_steps })
		# the games (Asar 11/29, casino_games.gd): every table, slot machine, the Cheese Wheel and the Rat Race
		for k in TABLES.size():
			var gid: String = { "SQUEAKJACK": "squeakjack", "BRIE-CARAT": "baccarat", "RAT-OULETTE": "roulette" }[TABLES[k][0]]
			list.append({ "id": "game_%s_%d" % [gid, k], "label": TABLES[k][0].capitalize().replace(" ", "-") if gid != "squeakjack" else "Squeakjack", "verb": "Play",
				"pos": TABLES[k][1], "h": 1.4, "r": 2.6, "steps": [{ "do": "game_" + gid }] })
		var sspots: Array = get_meta("slot_spots", [])
		for k in sspots.size():
			if charis_slot and (charis_slot as Node3D).global_position.distance_to(sspots[k][0]) < 1.2:
				continue   # Charis's machine: he's on it
			list.append({ "id": "game_slots_%d" % k, "label": "Cheddar Slots", "verb": "Play", "pos": sspots[k][0], "h": 1.9, "r": 1.1, "steps": [{ "do": "game_slots" }] })
		list.append({ "id": "game_wheel", "label": "the Cheese Wheel of Fortune", "verb": "Spin", "pos": Vector3(CX - 2.6, 0, WHEEL_C.z), "h": 2.6, "r": 2.4, "steps": [{ "do": "game_wheel" }] })
		list.append({ "id": "game_race", "label": "the Rat Race", "verb": "Bet on", "pos": RACE_C + Vector3(0, 0, 3.0), "h": 1.6, "r": 3.2, "steps": [{ "do": "game_race" }] })
		var tvn := find_child("CaveCableTV", true, false) as Node3D   # follows the TV wherever the casino layout puts it
		if tvn:
			list.append({ "id": "tv", "label": "Cave Cable TV", "verb": "Watch", "node": tvn, "h": 1.0, "r": 2.6, "steps": [{ "do": "tv_watch" }] })   # DRAFT (label)
		if charis_slot:
			list.append(F80.casino_interactable(charis_slot))
		# (Ebain 12/02) the Royal Cheese Vault: the key from the Hills chest, a guarded fight, the loot
		var vsteps: Array = RS.VAULT_EMPTY if Game.flag("vaultDone") else (RS.VAULT_OPEN if Game.flag("vaultKey") else RS.VAULT_LOCKED)
		list.append({ "id": "vault", "label": "the Royal Cheese Vault", "verb": "Look at" if not Game.flag("vaultKey") else ("Open" if not Game.flag("vaultDone") else "Look in"),
			"pos": VAULT_DOOR + Vector3(0, -1.15, 1.2), "h": 2.3, "r": 2.2, "steps": vsteps })
		list.append({ "id": "tunnel_out", "label": "the tunnel up", "verb": "Climb", "pos": TUNNEL_OUT, "h": 2.4, "r": 2.0, "steps": RS.TUNNEL_OUT })
		# the Fight Club arena (Asar 11/29): through the doorway in the east wall, and back out
		list.append({ "id": "arena_door", "label": "the Fight Club", "verb": "Go in", "pos": ARENA_DOOR + Vector3(-1.6, 0, 0), "h": 3.0, "r": 2.4, "steps": [{ "do": "arena_in" }] })
		list.append({ "id": "arena_exit", "label": "the casino", "verb": "Go back to", "pos": ARENA_IN + Vector3(0, 0, 1.2), "h": 2.4, "r": 2.0, "steps": [{ "do": "arena_out" }] })
		for id in fighters:
			var fu: Unit = fighters[id]
			if fu.visible and not fighters_busy:
				list.append({ "id": "fc_" + id, "label": fu.display_name, "verb": "Talk to", "node": fu, "h": fu.height_m + 0.4, "r": 1.8,
					"steps": RS.FC_TALK_DONE[id] if Game.flag("fightClubDone") else RS.FC_LINES[id] })
		if done == "lore":
			list.append({ "id": "shortcut", "label": "the secret lore tunnel", "verb": "Take", "pos": SHORTCUT, "h": 2.6, "r": 2.0, "steps": RS.SHORTCUT })
	if is_instance_valid(pet):
		list.append({ "id": "pet", "label": "Lil Nibbs", "verb": "Talk to", "node": pet, "h": 1.0, "r": 1.2, "steps": RS.PET_CHATTER[0] })
	return list

func _update_cave_audio(delta: float) -> void:
	if leader == null:
		return
	var in_arena := leader.global_position.x >= 100.0
	var in_casino := not in_arena and leader.global_position.z < -10.5
	if is_instance_valid(cave_amb):
		var want_db := -60.0 if (in_casino or in_arena) else -8.0
		cave_amb.volume_db = move_toward(cave_amb.volume_db, want_db, delta * 35.0)
	if is_instance_valid(casino_music):
		casino_music.gain_db = 0.0 if in_casino else -60.0
	if is_instance_valid(arena_music):
		arena_music.gain_db = 0.0 if in_arena else -60.0

func _level_process(delta: float) -> void:
	if seal_cap and leader:
		seal_cap.visible = leader.global_position.z > -10.9
	for i in torches.size():
		torches[i][0].light_energy = torches[i][1] * (0.85 + 0.1 * sin(t * 11.0 + i * 2.3) + 0.05 * sin(t * 23.0 + i))
	var near_colony := leader != null and leader.global_position.z < -8.0   # casino name tags only once you're close
	for u in crowd + [king, trader]:
		u.get_meta("tag").visible = near_colony and lights_on
	_casino_air(delta)
	if near_colony:
		_casino_fx()
	_update_chip_hud(delta)
	_update_cave_audio(delta)
	# (the Cheese Wheel used to idle-turn here; Ebain's model sits still: its wheel is cut out of one scan, so the
	# rim edge shows when it's turned. Step 4 can spin get_meta("cheese_wheel") around its local Z for a game.)
	F80.casino_process(self, charis_slot)   # he switches looks once he's off screen (Ebain 11/28)
	# the Wheel Rat stops running now and then: lights out, "My bad.", lights back on (Asar 11/27)
	_wheel_tick(delta)
	_arena_tick(delta)
	if leader and leader.global_position.z < -11.0 and leader.global_position.x < 100.0 and not busy and stage == "walk" and not shots_mode:
		lights_out_t -= delta
		if lights_out_t <= 0.0:
			lights_out_t = randf_range(90.0, 150.0)
			_blackout()
	if leader:
		lead_light.global_position = leader.global_position + Vector3(0, 2.2, 0.4)
		lead_glow["pos"] = leader.global_position + Vector3(0, 1.0, 0)
	if busy or stage != "walk" or in_side_room:
		return
	var lp := leader.global_position
	var in_chamber: bool = not Game.flag("sealsSolved") and lp.z < 4.0 and lp.z > -11.0
	_followers_wait(in_chamber)
	_update_ghost(in_chamber)
	if in_chamber:   # in the puzzle chamber: a hint every 30 s stuck, the skip after 3 min
		progress_t += delta
		puzzle_t += delta
		if objective_lbl.text.find("Find a way") >= 0:
			_walk_objective()
		if puzzle_t > SKIP_AFTER and not skip_offered:
			skip_offered = true
			progress_t = 0.0
			run_dialogue(_skip_offer())
		elif progress_t > HINT_EVERY:
			progress_t = 0.0
			hint_level += 1
			run_dialogue(RS.HINT[leader.id] if hint_level == 1 else _next_move_hint())
	if Game.flag("sealsSolved") and not Game.flags.has("ratsDone") and lp.z < COLONY_Z:
		_colony_scene()

func _on_action(n: String) -> void:
	if n.begins_with("loot_"):
		var i := int(n.substr(5))
		var L: Array = LOOT[i]
		Game.set_flag("caveLoot%d" % i)
		loot_nodes[i].visible = false
		Game.add_gold(L[2])
		var msg := "+%d gold" % L[2]
		if L[3] != "":
			Game.add_item(L[3], 1)
			msg += " · %s got: %s" % [CombatD.PARTY[Game.active_fighter]["name"], CombatD.ITEMS[L[3]]["name"]]
		if L[4] != "":
			Game.give_gear(L[4])
			msg += " · %s got: %s" % [CombatD.PARTY[Game.active_fighter]["name"], CombatD.GEAR[L[4]]["name"]]
		ui_sfx.play()
		show_toast(msg, 2.6)
		await wait(0.3)
		return
	if n.begins_with("push_"):
		var sym := n.substr(5)
		await push(sym, _push_dir(sym))
		await _check_solved()
		return
	match n:
		"vault_fight":   # (Ebain 12/02)
			var res := await fight("vault_guard", { "lose_ends": true })
			await run_nested(RS.VAULT_WON if res == "win" else RS.VAULT_LOST)
		"vault_open":
			if vault_wheel:
				var tw := create_tween()
				tw.tween_property(vault_wheel, "rotation:z", vault_wheel.rotation.z + TAU * 1.5, 1.0)
				await tw.finished
				vault_wheel.visible = false
			play_sound("f80_clank", -2.0)
			if vault_door:
				var t2 := create_tween()
				t2.tween_property(vault_door, "rotation:y", -1.6, 1.4).set_trans(Tween.TRANS_SINE)
			shake = 0.25
			await wait(1.0)
		"vault_loot":
			Game.set_flag("vaultDone")
			Game.add_chips(1500)
			Game.add_gold(250)
			show_toast("Royal Cheese Vault: +1,500 chips, +250 gold, Royal Cheese Ring", 3.5) # DRAFT (amounts)
			play_sound("sfx_coins", -4.0)
		"hint_switch_spoon", "hint_switch_book", "hint_switch_bowl":
			show_toast("Only %s can push this one. (Q switches who you control)" % OWNER_NAME[OWNER[n.substr(12)]], 2.4)
		"read_carving":
			Game.set_flag("sealsRead")
			progress_t = 0.0
			for s in plate_marks:
				plate_marks[s].visible = true
				hop(plate_marks[s], 0.2)
			play_sound("sfx_magic", -6.0)
			await wait(0.8)
			if all_on_plates():
				await _solved()
		"reset":
			await _reset()
		"skip_puzzle":
			await _skip_puzzle()
		"crack_in":
			await _crack_in()
		"crack_out":
			await _crack_out()
		"pull_lever":
			await _pull_lever()
		"door_open":
			await _door_open()
		"colony_fight":
			await _colony_fight()
		"cracker_fight":
			await _cracker_fight()
		"steal_cracker":
			var sk := _member("skorn")
			await walk_to(sk, cracker_rat.global_position + Vector3(-0.9, 0, 0.4), 1.3, 5.0)
			play_sound("sfx_pop", -6.0)
			hop(cracker_rat, 0.4)
			char_label(sk, "(Has a Cracker)", 3.0, sk.height_m + 0.35, Color("#ffd27a"))   # DRAFT
			(cracker_rat.get_meta("tag") as Label3D).text = "Rat (Had a Cracker)"   # DRAFT
			await wait(0.4)
		"squeak_easy":   # The Squeak Easy, Episode 412 (Ebain 11/28): Lykor on the Podcast Rat's show, a 2:50 video
			var cover: ColorRect = null
			if not shots_mode and ResourceLoader.exists(SQUEAK_EASY_VIDEO):
				await fade_out(0.4)
				cover = await VideoCutscene.play(hud, SQUEAK_EASY_VIDEO, Color.BLACK, 200.0)
			Game.set_flag("podcastWatched")   # unlocks "On Some Podcast Shi" (achievements.gd)
			if cover:
				cover.queue_free()
				await fade_in(0.6)
		"tv_watch":   # Cave Cable TV overhaul (cave_tv.gd): channel surfing, live airing + restart, CRT toggle, guide
			await CaveTV.watch(self)
		"arena_in":   # through the doorway → the top of the arena's grand staircase
			await fade_out(0.5)
			place_party(ARENA_IN, Vector3(0, 0, -1))
			set_meta("fc_cheer", true)
			await wait(0.2)
			fade_in(0.6)
			show_toast("The crowd goes crazy. They don't know who you are. They just like noise.", 2.6)   # DRAFT
			await wait(0.8)
			set_meta("fc_cheer", false)
		"arena_out":
			await fade_out(0.5)
			place_party(ARENA_DOOR + Vector3(-2.6, 0, 0), Vector3(-1, 0, 0))
			await wait(0.2)
			fade_in(0.6)
		"fc_signup":
			await _fight_club()
		"fc_solo_pick":
			await run_nested(RS.FC_SOLO_PICK)
		"fc_solo_skorn", "fc_solo_lykor", "fc_solo_xylo":
			await _fight_club_solo(n.trim_prefix("fc_solo_"))
		"fc_spectate":
			await _fc_spectate()
		"fc_pick_a", "fc_pick_b", "fc_pick_none":
			set_meta("fc_pick", n.trim_prefix("fc_pick_"))
		"fc_bet_0", "fc_bet_1", "fc_bet_2", "fc_bet_3":
			set_meta("fc_bet", int((get_meta("fc_bet_opts", [0, 0, 0, 0]) as Array)[int(n.trim_prefix("fc_bet_"))]))
		"lights_out":
			await _set_lights(false)
		"lights_on":
			await _set_lights(true)
		"trade_deal":
			Game.set_flag("ratsDone", "trade")
			hop(trader, 0.4)
			show_toast("Scrounge opened the good shelf.", 2.0)
			await wait(0.4)
		"lore_win":
			Game.set_flag("ratsDone", "lore")
			Game.add_gold(40)
			show_toast("+40 gold (the King paid for the lecture)", 2.2)
			await _poof(SHORTCUT + Vector3(0, 1, 0))
			shortcut_node.visible = true
			focus_override = SHORTCUT
			await wait(1.4)
			focus_override = (king.global_position + leader.global_position) * 0.5
		"mog_rats":
			Game.set_flag("ratsDone", "mog")
			var ly := _member("lykor")
			ly.set_pose(load("res://assets/characters/lykor_mog.png"), 1.95)
			play_sound("sfx_magic", -4.0, 0.8)
			focus_override = ly.global_position
			zoom = 6.0
			await wait(1.6)
			for u in crowd + [king, trader]:
				char_label(u, "(Mogged)", 2.2, u.height_m + 0.3, Color("#ff9ad5"))
				hop(u, 0.3)
			await wait(1.2)
			ly.restore_views()
			zoom = 10.0
			focus_override = (king.global_position + leader.global_position) * 0.5
		"pet_joins":
			Game.set_flag("ratPet")
			spawn_pet()
			if is_instance_valid(pet):
				pet.global_position = leader.global_position + Vector3(1.0, 0, 1.0)
				hop(pet, 0.4)
			show_toast("Lil Nibbs joined the party. (He's not a fighter. He's a fan.)", 2.6)   # DRAFT
		"colony_after":
			_return_to_throne()   # (not awaited: you can walk around while the King heads back up)
			focus_override = null
			follow_enabled = true
			switch_enabled = true
			stage = "walk"
			_walk_objective()
			if not shots_mode:
				Game.save_game("auto", self)
		"shop":
			await _open_shop()
		_ when n.begins_with("game_"):
			await CasinoGames.play(self, n.substr(5))
		"prize_shop":
			await ShopUI.open_shop(self, { "stock": RS.PRIZES, "currency": "chips",
				"title": "SCROUNGE'S PRIZE SHELF",   # DRAFT
				"broke": "Scrounge: \"Chips, my guy. CHIPS. The Cage is right there.\"" })   # DRAFT
		"cage_welcome":
			Game.set_flag("cageWelcome")
			Game.add_chips(10)
			show_toast("+10 chips (on the house)", 2.0)   # DRAFT
		"chips_cash":
			var c := Game.chips
			Game.add_chips(-c)
			Game.add_gold(c)
			show_toast("Cashed out %d chips → +%d gold" % [c, c], 2.4)
		_ when n.begins_with("chips_buy_"):
			var amt := mini(int(n.substr(10)), Game.gold)
			if amt > 0:
				Game.add_gold(-amt)
				Game.add_chips(amt)
				if Game.ach:
					Game.ach.bump("chips_exchanged", amt)
				show_toast("-%d gold → +%d chips" % [amt, amt], 2.2)
		"tunnel_out":
			stage = "end"
			busy = true
			await fade_out(0.6)
			Game.travel("res://ruins.tscn", "cave", leader.id)
		"shortcut_out":
			stage = "end"
			busy = true
			await fade_out(0.6)
			Game.travel("res://mart.tscn", "ruins", leader.id)

func _member(id: String) -> Unit:
	for u in party:
		if u.id == id:
			return u
	return leader

func _poof(p: Vector3) -> void:
	var f := Fx.poof(Color(0.6, 0.55, 0.5))
	add_child(f)
	f.global_position = p
	f.emitting = true
	play_sound("sfx_pop", -6.0)
	await wait(0.3)

# ---- puzzle actions
func _check_solved() -> void:
	if not all_on_plates():
		return
	if not Game.flag("sealsRead"):   # (Ebain 12/02) all three on their plates opens it even if nobody read the carving
		Game.set_flag("sealsRead")
		for k in plate_marks:
			plate_marks[k].visible = true
	await _solved()

func _solved() -> void:
	if Game.flag("sealsSolved"):
		return
	await run_nested(RS.SOLVED)

# ---- puzzle help (Ebain 11/24: "honestly couldn't figure out the boulder puzzle")
# Followers wait by the entrance while you're in the chamber, so they're not in the way of the boulders.
const WAIT_SPOTS := [Vector3(-6.6, 0, -9.5), Vector3(-5.5, 0, -9.8)]   # (Batch 4) the back-left corner: clear of the rope + the crack
func _followers_wait(on: bool) -> void:
	var i := 0
	for u in party:
		if u == leader:
			if u.has_meta("waiting"):
				u.remove_meta("waiting"); u.remove_meta("goal")
			continue
		if on:
			u.set_meta("waiting", true)
			var spot: Vector3 = WAIT_SPOTS[i % 2]
			var up := u.global_position
			if up.x > -5.9 and up.z > -8.9:   # walk round the grid's west edge, never across it (boulders, pillars)
				spot = Vector3(-6.05, 0, clampf(up.z - 1.5, -9.4, 1.6))
			u.set_meta("goal", spot)
			u.set_meta("goal_speed", 0.8)
		elif u.has_meta("waiting"):
			u.remove_meta("waiting"); u.remove_meta("goal")
		i += 1

# The ring that shows where the boulder you're next to would stop if you pressed E now.
func _update_ghost(on: bool) -> void:
	push_ghost.visible = false
	if not on or busy:
		return
	var it := _nearest_interactable()
	var id: String = it.get("id", "")
	if not id.begins_with("boulder_"):
		return
	var sym := id.substr(8)
	if OWNER[sym] != leader.id:
		return
	var to := slide_target(sym, _push_dir(sym))
	if to == boulders[sym]["cell"]:
		return
	push_ghost.global_position = cell_pos(to)
	push_ghost.visible = true

# Shortest way from here to all-on-plates (breadth-first over boulder positions, ~2.5k states). Returns
# [sym, dir] for the next push, or [] if there's no way from this state (time to pull the reset rope).
func solve_next() -> Array:
	var syms: Array = []
	for s in boulders:
		if boulders[s]["cell"].x < COLS:
			syms.append(s)
	var start: Array = syms.map(func(s): return boulders[s]["cell"])
	var goal: Array = syms.map(func(s): return PLATES[s])
	if start == goal:
		return []
	var prev := { str(start): null }
	var q: Array = [start]
	var found := false
	while not q.is_empty():
		var st: Array = q.pop_front()
		for i in syms.size():
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var behind: Vector2i = st[i] - d
				if PILLARS.has(behind) or st.has(behind):   # you have to stand on the other side to push
					continue
				var c: Vector2i = st[i]
				while _free_in(c + d, st, i):
					c += d
				if c == st[i]:
					continue
				var n := st.duplicate()
				n[i] = c
				var key := str(n)
				if prev.has(key):
					continue
				prev[key] = [st, i, d]
				if n == goal:
					found = true
					break
				q.append(n)
			if found: break
		if found: break
	if not found:
		return []
	var k := str(goal)
	var step: Array = prev[k]
	while prev[str(step[0])] != null:
		step = prev[str(step[0])]
	return [syms[step[1]], step[2]]

func _free_in(c: Vector2i, st: Array, moving: int) -> bool:
	if c.x < 0 or c.x >= COLS or c.y < 0 or c.y >= ROWS or PILLARS.has(c):
		return false
	for j in st.size():
		if j != moving and st[j] == c:
			return false
	return true

const DIR_WORD := { Vector2i(0, -1): "toward the door", Vector2i(0, 1): "toward the entrance", Vector2i(-1, 0): "left (west)", Vector2i(1, 0): "right (east)" }
const SIDE_WORD := { Vector2i(0, -1): "the entrance side", Vector2i(0, 1): "the door side", Vector2i(-1, 0): "its right side", Vector2i(1, 0): "its left side" }
func _next_move_hint() -> Array:
	var who: String = leader.id
	if not Game.flag("sealsRead"):
		return [{ "who": who, "line": "Somebody gotta read that carving on the west wall first. That's a Xylo job." }]   # DRAFT
	if not Game.flag("sealsLever"):
		return [{ "who": who, "line": "The lotion boulder's stuck behind that rubble. There's a crack in the east wall only Lykor fits through." }]   # DRAFT
	var mv := solve_next()
	if mv.is_empty():
		return [{ "who": who, "line": "Yeah, we cooked it. A boulder's stuck where it can't come back. Pull the reset rope." }]   # DRAFT
	var sym: String = mv[0]
	var d: Vector2i = mv[1]
	var name := "%s boulder" % B_NAME[sym]
	var line := "Next move: push the %s %s. Stand on %s and press E." % [name, DIR_WORD[d], SIDE_WORD[d]]   # DRAFT
	if OWNER[sym] != who:
		line += " That one's %s's. Q to switch." % OWNER_NAME[OWNER[sym]]
	return [{ "who": who, "line": line }]

func _skip_offer() -> Array:
	return [
		{ "who": leader.id, "line": "We been at these rocks a minute. Want to just… not?" },   # DRAFT
		{ "choice": [
			{ "text": "Skip the puzzle", "steps": [{ "do": "skip_puzzle" }] },
			{ "text": "Keep trying (the reset rope can skip it later)", "steps": [] },
		] },
	]

func _crack_key() -> String:
	if leader.id == "xylo" and str(Game.flags.get("trollDone", "")) == "good":
		return "xylo_troll"
	return leader.id

func _rope_steps() -> Array:
	if puzzle_t < SKIP_AFTER:
		return RS.RESET[leader.id]
	return [{ "choice": [
		{ "text": "Reset the boulders", "steps": RS.RESET[leader.id] },
		{ "text": "Skip the puzzle", "steps": [{ "do": "skip_puzzle" }] },
		{ "text": "Never mind", "steps": [] },
	] }]

func _skip_puzzle() -> void:
	Game.set_flag("sealsRead")
	Game.set_flag("sealsLever")
	for s in boulders:
		boulders[s]["cell"] = PLATES[s]
	await _poof(PZ + Vector3(0, 1, 0))
	_apply_puzzle_state()
	push_ghost.visible = false
	await _solved()

func _reset() -> void:
	var rat := spawn_npc("rat_tiny", "Rat (Reset Guy)", "rat_tiny", 0.62, ROPE + Vector3(0.9, 0, -0.6))
	hop(rat, 0.4)
	play_sound("sfx_pop", -6.0)
	for s in boulders:
		var to: Vector2i = B_START[s]
		if s == "bowl" and Game.flag("sealsLever"):
			to = BOWL_ROLLED
		boulders[s]["cell"] = to
		var tw := create_tween()
		tw.tween_property(boulders[s]["node"], "global_position", cell_pos(to), 0.5)
	not_read_said = false
	progress_t = 0.0
	await wait(0.6)
	_rat_leaves(rat)   # not awaited: it hangs around for its "skill issue" line, then goes

func _rat_leaves(rat: Unit) -> void:
	await wait(3.5)
	if is_instance_valid(rat):
		npcs.erase(rat)
		rat.queue_free()

func _crack_in() -> void:
	busy = true
	await fade_out(0.4)
	var ly := _member("lykor")
	follow_enabled = false
	switch_enabled = false
	in_side_room = true
	set_leader(ly)
	ly.global_position = SIDE_IN
	cam_target = SIDE_IN
	fade_in(0.4)
	objective("Pull the lever.", LEVER_POS)
	busy = false

func _crack_out() -> void:
	busy = true
	await fade_out(0.4)
	in_side_room = false
	leader.global_position = CRACK + Vector3(-1.1, 0, 0)
	cam_target = leader.global_position
	follow_enabled = true
	switch_enabled = true
	fade_in(0.4)
	_walk_objective()
	busy = false

func _pull_lever() -> void:
	var arm: Node3D = lever.get_meta("arm")
	var tw := create_tween()
	tw.tween_property(arm, "rotation:z", -0.5, 0.3)
	play_sound("sfx_door", -4.0, 0.6)
	await wait(0.6)
	Game.set_flag("sealsLever")
	progress_t = 0.0
	await fade_out(0.4)
	in_side_room = false
	leader.global_position = CRACK + Vector3(-1.1, 0, 1.2)
	cam_target = leader.global_position
	focus_override = cell_pos(Vector2i(6, 3))
	fade_in(0.4)
	await wait(0.5)
	# the rubble drops into a crack in the floor, the boulder rolls out of its alcove
	play_sound("sfx_fire_explosion", -10.0, 0.6)
	shake = 0.4
	await _poof(cell_pos(B_START["bowl"]) + Vector3(-0.7, 0.5, 0))
	rubble.visible = false
	for b in rubble.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	await push("bowl", Vector2i(-1, 0))
	await wait(0.4)
	follow_enabled = true
	switch_enabled = true
	await run_nested(RS.LEVER_DONE)
	focus_override = null
	_walk_objective()

func _door_open() -> void:
	Game.set_flag("sealsSolved")
	focus_override = DOOR + Vector3(0, 0, 2)
	play_sound("sfx_fire_explosion", -8.0, 0.4)
	shake = 0.8
	var tw := create_tween()
	tw.tween_property(door, "position:y", -3.3, 2.2).set_trans(Tween.TRANS_SINE)
	if is_instance_valid(door_body):
		door_body.queue_free()
	await tw.finished
	for u in crowd.slice(0, 3):   # rats on the other side scatter
		hop(u, 0.4)
	focus_override = null
	_walk_objective()

# ---- the colony scene
func _colony_scene() -> void:
	stage = "busy"
	busy = true
	follow_enabled = false
	for u in crowd:
		if u.global_position.distance_to(leader.global_position) < 22.0:
			char_label(u, "!", 1.0, u.height_m + 0.5, Color("#ff5a3a"))
	# the King waits at the far end of the carpet: the trio walks up it to him first
	var meet := KING_MEET + Vector3(0, 0, 6.0)
	var offs := [Vector3(0, 0, 0), Vector3(-1.1, 0, 1.0), Vector3(1.1, 0, 1.0)]
	var others := party.filter(func(u): return u != leader)
	walk_to(leader, meet, 1.0, 10.0)
	for i in others.size():
		walk_to(others[i], meet + offs[i + 1], 1.0, 10.0)
	var tw := 0.0
	while tw < 10.0 and leader.global_position.distance_to(meet) > 0.6:
		focus_override = leader.global_position.lerp(king.global_position, 0.35)
		await get_tree().process_frame
		tw += get_process_delta_time()
	focus_override = (king.global_position + leader.global_position) * 0.5
	await run_dialogue(RS.COLONY)
	if stage != "walk":   # the choice's own steps end with colony_after; this is just a safety net
		_on_action("colony_after")

# The King and his guards fight right where they met you on the carpet; afterwards they walk back up to the throne
# (colony_after → _return_to_throne) and the casino stays open (Asar 11/27: "After any choice the casino opens").
func _colony_fight() -> void:
	var res := await fight("rat_colony", { "enemies": [king, guards[0], guards[1]], "center": KING_MEET + Vector3(0, 0, 3.0) })
	Game.set_flag("ratsDone", "fight")
	if res == "talked":
		show_toast("The rats are too busy eating to care anymore.", 2.4)
	knock(king, 85.0, 0.3)
	await wait(1.0)
	for u in [king] + guards:
		unknock(u)
	await wait(0.3)

func _cracker_fight() -> void:
	bouncer.global_position = KING_MEET + Vector3(0, 0.05, 1.4)
	var res := await fight("rat_cracker", { "enemies": [bouncer, guards[0], guards[1]], "center": KING_MEET + Vector3(0, 0, 3.0) })
	Game.set_flag("ratsDone", "cracker")
	if res == "talked":
		show_toast("Security took the cheese and called it a day.", 2.4)   # DRAFT
	await wait(0.6)
	for u in [bouncer] + guards:
		unknock(u)

# After the choice: the King, his guards and the Cracker Rat walk back (up the stairs to the VIP balcony), the
# bouncer back to the door. Anyone who gets stuck is put in place at the end.
func _return_to_throne() -> void:
	var moves: Array = []   # [unit, [waypoints]]
	moves.append([king, [Vector3(0, 0, STAIRS_Z + 1.0), Vector3(0, BALCONY_H, BALCONY_Z - 0.8), KING_POS]])
	for i in guards.size():
		var sx := -1.0 if i == 0 else 1.0
		moves.append([guards[i], [Vector3(0.9 * sx, 0, STAIRS_Z + 1.2), Vector3(0.9 * sx, BALCONY_H, BALCONY_Z - 0.8), guards[i].get_meta("home")]])
	moves.append([cracker_rat, [CRACKER_POS]])
	moves.append([bouncer, [bouncer.get_meta("home")]])
	for m in moves:
		_walk_path(m[0], m[1])
	await wait(22.0)
	for m in moves:   # safety net
		var u: Unit = m[0]
		var end: Vector3 = m[1][-1]
		if u.global_position.distance_to(end) > 1.0 and not busy:
			if shots_mode:
				print("CASINO WALK stuck: ", u.display_name, " at ", u.global_position.snapped(Vector3.ONE * 0.1))
			u.global_position = end + Vector3(0, 0.05, 0)
			u.set_view("front")

func _walk_path(u: Unit, pts: Array) -> void:
	for p in pts:
		await walk_to(u, p, 0.7, 12.0)
	u.set_view("front")   # (Asar 11/29) he kept showing his back after walking up to the throne

# The casino is a lit room inside a dark cave: the ambient light warms up as you walk in (and dies in a blackout).
var _amb := 0.0
func _casino_air(delta: float) -> void:
	if not world_env or not leader:
		return
	var want := 0.0
	if leader.global_position.z < -10.6:
		want = 1.0 if lights_on or leader.global_position.x > 100.0 else -1.0
	_amb = move_toward(_amb, want, delta * (6.0 if not lights_on else 1.5))
	var env: Environment = world_env.environment
	var cave_col := Color(0.42, 0.36, 0.38)
	if _amb >= 0.0:
		env.ambient_light_color = cave_col.lerp(Color(0.7, 0.64, 0.6), _amb)
		env.ambient_light_energy = lerpf(0.75, 0.95, _amb)
		env.fog_density = lerpf(0.018, 0.004, _amb)
		env.glow_hdr_threshold = lerpf(_glow_base, 0.85, _amb)
		env.glow_bloom = lerpf(0.08, 0.12, _amb)
	else:
		env.ambient_light_color = cave_col
		env.ambient_light_energy = lerpf(0.75, 0.08, -_amb)
	env.ssr_enabled = Game.quality >= 2 and _amb > 0.15   # floor reflections of the moving stuff (High/Ultra)
	if lead_light:
		lead_light.light_energy = 1.5 * (1.0 if lights_on else 0.15)
	var hide_tags := Game.flag("sealsSolved") or leader.global_position.z < -10.9   # boulder tags show through walls
	for sym in boulders:
		for c in boulders[sym]["node"].get_children():
			if c is Label3D:
				c.visible = not hide_tags

# The Wheel Rat stops running: every casino light goes out for a second.
func _set_lights(on: bool) -> void:
	lights_on = on
	_casino_power(on)
	play_sound("sfx_door" if not on else "sfx_pop", -8.0, 0.5 if not on else 1.2)
	await wait(1.1 if not on else 0.3)

func _blackout() -> void:   # (Asar 11/28: he says it in the dialogue box now, not a floating label you never see)
	await run_dialogue(RS.STAFF["wheel_rat"])

# The Cage (casino step 2): the Cashier's menu, built fresh each time so the amounts match your gold/chips.
func _cage_steps() -> Array:
	var who: Dictionary = RS.CAGE_WHO
	var steps: Array = []
	if not Game.flag("cageWelcome"):
		steps.append(who.merged({ "line": RS.CAGE["welcome"] }))
		steps.append({ "do": "cage_welcome" })
	if Game.gold < 10 and Game.chips <= 0 and Game.flag("cageWelcome"):
		return [who.merged({ "line": RS.CAGE["broke"] })]
	steps.append(who.merged({ "line": RS.CAGE["hi"] }))
	var opts: Array = []
	for amt in [10, 50, 100]:
		if Game.gold >= amt:
			opts.append({ "text": "Buy %d chips (%d gold)" % [amt, amt], "steps": [{ "do": "chips_buy_%d" % amt }, who.merged({ "line": RS.CAGE["bought"] })] })
	if Game.gold > 100:
		opts.append({ "text": "Buy %d chips (all your gold)" % Game.gold, "steps": [{ "do": "chips_buy_%d" % Game.gold }, who.merged({ "line": RS.CAGE["bought"] })] })
	if Game.chips > 0 or not Game.flag("cageWelcome"):
		opts.append({ "text": "Cash out your chips", "steps": [{ "do": "chips_cash" }, who.merged({ "line": RS.CAGE["cashed"] })] })
	opts.append({ "text": "Just looking", "steps": [] })
	steps.append({ "choice": opts })
	return steps

# The chip HUD: your chips (and gold) top-right while you're in the casino.
var chip_hud: PanelContainer
var chip_lbl: Label
var _chip_pulse := 0.0

func _build_chip_hud() -> void:
	chip_hud = PanelContainer.new()
	chip_hud.anchor_left = 1.0; chip_hud.anchor_right = 1.0
	chip_hud.offset_left = -230; chip_hud.offset_right = -20; chip_hud.offset_top = 58
	chip_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_hud.add_theme_stylebox_override("panel", _plate(true))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 8)
	chip_hud.add_child(row)
	var chip := _ChipIcon.new()
	chip.custom_minimum_size = Vector2(24, 24)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	chip_lbl = _label("", Vector2.ZERO, 18, Color("#ffdf8a"), 5)
	chip_lbl.add_theme_font_override("font", UITheme.row_font())
	row.add_child(chip_lbl)
	chip_hud.pivot_offset = Vector2(210, 18)
	chip_hud.visible = false
	hud.add_child(chip_hud)
	Game.chips_changed.connect(func(_d: int): _chip_pulse = 1.0)

func _update_chip_hud(delta: float) -> void:
	if not chip_hud:
		return
	chip_hud.visible = leader != null and Game.flags.has("ratsDone") and leader.global_position.z < -10.6 and stage == "walk" \
		and MenuUI.stack.is_empty()
	if not chip_hud.visible:
		return
	chip_lbl.text = "%d chips   ·   %d gold" % [Game.chips, Game.gold]
	_chip_pulse = maxf(0.0, _chip_pulse - delta * 3.0)
	chip_hud.scale = Vector2.ONE * (1.0 + 0.15 * _chip_pulse)

class _ChipIcon extends Control:   # a red-and-white casino chip, drawn (no art needed)
	func _draw() -> void:
		var c := size / 2.0
		var r := minf(size.x, size.y) / 2.0
		draw_circle(c, r, Color("#c0392b"))
		for i in 6:
			var a := TAU * i / 6.0
			draw_line(c + Vector2(cos(a), sin(a)) * r * 0.62, c + Vector2(cos(a), sin(a)) * r * 0.98, Color.WHITE, 3.0)
		draw_circle(c, r * 0.55, Color("#f5e6c8"))
		draw_circle(c, r * 0.4, Color("#e8b923"))

func _open_shop() -> void:
	var done: String = str(Game.flags.get("ratsDone", ""))
	var stock := [["beer", "item", 6], ["bowl", "item", 12], ["cave_cheese", "item", 40],
		["thimble_helm", "gear", 90], ["toothpick_spear", "gear", 160], ["bottlecap_mail", "gear", 210]]
	if done == "trade":   # the good shelf
		stock += [["lucky_crumb", "gear", 120], ["corncob_scepter", "gear", 300]]
	await ShopUI.open_shop(self, {
		"stock": stock,
		"title": "SCROUNGE'S JUNK EMPORIUM",   # DRAFT
		"broke": "Scrounge: \"No gold? I also accept crumbs. You don't have crumbs.\"",   # DRAFT
		"discount": 0.5 if done == "king" else 1.0,
	})

# ---------------------------------------------------------------- walking between areas + saves
func can_resume() -> bool:
	return stage == "walk" and not in_side_room

func can_resume_saved() -> bool:
	return Game.flag("caveEntered")

func _resume(r: Dictionary) -> void:
	stage = "walk"
	_walk_objective()
	await super._resume(r)
	_walk_objective()
	if r.get("from", "") == "hole":
		knock(leader, 85.0, 0.01)
		play_sound("sfx_punch", -2.0, 0.55)
		shake = 0.4
		await wait(0.8)
		unknock(leader)
		await run_dialogue(RS.HOLE_AGAIN)

func arrival(from: String) -> Array:
	if from == "tunnel":
		return [TUNNEL_OUT + Vector3(2.5, 0, 0), Vector3(1, 0, 0)]
	return [LANDING, Vector3(0, 0, -1)]

func bounds_exempt() -> bool:   # the arena is built off to the side (x 200)
	return leader != null and leader.global_position.x > 100.0

func map_place() -> String:
	return "Fight Club Arena" if leader and leader.global_position.x > 100.0 else ""

func map_place_door() -> Vector3:
	return ARENA_DOOR

func map_buildings() -> Array:
	return [{ "pos": DOOR, "name": "The Three Seals" }, { "pos": STALL, "name": "Scrounge's" }, { "pos": KING_POS, "name": "Rat Hawk Casino" }]

func map_skip(u: Unit) -> bool:
	return crowd.has(u) or fighters.values().has(u)

# ---------------------------------------------------------------- automated screenshots
func _tv_tap(act: String) -> void:   # TV_LIVE_TOUR: a real press + release through the input queue
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = act
		ev.pressed = down
		Input.parse_input_event(ev)

# RUINS_CHOICE=0..4 picks the casino choice (fight / cracker / trade / lore / mog).
# Solves the puzzle with scripted pushes, the way a player would (switching to Skorn / Lykor / Xylo).
func _shot_tour() -> void:
	if OS.get_environment("TV_LIVE_TOUR") != "":   # the TV player: tune to LIVE Ch 55, flip to Ch 77, close (ebain)
		var i55 := -1
		for i in CaveTV.CHANNELS.size():
			if int(CaveTV.CHANNELS[i]["ch"]) == 55:
				i55 = i
		set_meta("cave_tv_idx", i55)
		var done := [false]
		var tv := CaveTV.new()   # (watch() skips itself in tours, so open the player directly)
		tv.lv = self
		(func(): await tv._run(); done[0] = true).call()
		await wait(3.0)
		var count := func(cls) -> int:
			var n := 0
			for c in find_children("*", "Control", true, false):
				if is_instance_of(c, cls):
					n += 1
			return n
		var a: int = count.call(TvChipotle)
		_tv_tap("ui_right")
		for k in 3:
			await get_tree().process_frame
		await wait(3.0)
		print("TV LIVE TOUR idx after flip=", tv._idx, " live=", tv._live_on(), " closed=", tv._closed)
		var b: int = count.call(TvGoblinTank)
		var a_left: int = count.call(TvChipotle)
		_tv_tap("ui_cancel")
		for k in 3:
			await get_tree().process_frame
		await wait(1.0)
		print("TV LIVE TOUR chipotle=", a, " tank=", b, " chipotle_after_flip=", a_left, " closed=", done[0], " busy=", busy)
		if done[0]:
			tv.free()
		get_tree().quit()
		return
	if OS.get_environment("TV_CHIPOTLE_TOUR") != "":   # the LIVE TV shows on their own (gemini)
		await TvChipotle.play(self)
		print("TV CHIPOTLE TOUR: done")
		get_tree().quit()
		return
	if OS.get_environment("TV_GOBLIN_TANK_TOUR") != "":
		await TvGoblinTank.play(self)
		print("TV GOBLIN TANK TOUR: done")
		get_tree().quit()
		return
	if OS.get_environment("CASINO_VIEW") != "":
		await _casino_views()
		return
	var choice := int(OS.get_environment("RUINS_CHOICE")) if OS.get_environment("RUINS_CHOICE") != "" else 1
	fade.color.a = 0.0
	Game.set_flag("caveEntered")
	for g in roamers:   # keep the patrols out of the scripted walk
		g["done"] = true
		for u in g["units"]: u.visible = false
	busy = false
	stage = "walk"
	await wait(1.5)
	await shot("c_01_landing")
	place_party(Vector3(0, 0, 14), Vector3(0, 0, -1))
	await wait(1.0)
	await shot("c_02_tunnel")
	place_party(PZ + Vector3(0, 0, 5.2), Vector3(0, 0, -1))
	await wait(1.2)
	await shot("c_03_puzzle")
	# Xylo reads the carving (SEALS_NOREAD=1: skip it; the door must open anyway, Ebain 12/02)
	if OS.get_environment("SEALS_NOREAD") == "":
		_tour_lead("xylo", CARVING + Vector3(1.2, 0, 0))
		await _tour_use("carving", 3)
	print("CAVE read=", Game.flag("sealsRead"))
	# Lykor through the crack, lever
	_tour_lead("lykor", CRACK + Vector3(-0.9, 0, 0))
	await _tour_use("crack", 1)
	await wait(1.2)
	await _tour_use("lever", 1)
	await wait(1.0)
	for k in 6:
		await advance(1, 0.5)
	await wait(1.0)
	await shot("c_04_lever")
	print("CAVE lever=", Game.flag("sealsLever"), " bowl=", boulders["bowl"]["cell"])
	# the pushes: [who, boulder, direction]
	var plan := [["xylo", "book", Vector2i(-1, 0)], ["xylo", "book", Vector2i(0, 1)], ["skorn", "spoon", Vector2i(-1, 0)],
		["skorn", "spoon", Vector2i(0, -1)], ["lykor", "bowl", Vector2i(0, -1)], ["lykor", "bowl", Vector2i(1, 0)], ["lykor", "bowl", Vector2i(0, -1)]]
	for st in plan:
		var b: Dictionary = boulders[st[1]]
		var behind: Vector3 = b["node"].global_position - Vector3(st[2].x, 0, st[2].y) * 1.3
		_tour_lead(st[0], behind)
		await wait(0.3)
		if _push_dir(st[1]) != st[2]:
			print("CAVE push dir mismatch ", st)
		start(current_interactables().filter(func(i): return i["id"] == "boulder_" + st[1])[0])
		await wait(1.6)
		for k in 8:
			if dialogue.active: await advance(1, 0.5)
		print("CAVE pushed ", st[1], " -> ", b["cell"])
	await wait(2.5)
	for k in 8:
		if dialogue.active: await advance(1, 0.5)
	await wait(1.0)
	await shot("c_05_solved")
	print("CAVE solved=", Game.flag("sealsSolved"))
	if not Game.flag("sealsSolved"):
		get_tree().quit()
		return
	place_party(Vector3(0, 0, -15.0), Vector3(0, 0, -1))
	await wait(1.5)
	for k in 14:
		if not dialogue._choices.is_empty():
			break
		await advance(1, 0.6)
	await wait(0.6)
	await shot("c_06_colony")
	dialogue._picked.emit(mini(choice, dialogue._choices.size() - 1))
	for k in 300:   # the colony fight can run a while
		await advance(1, 0.7)
		if k == 3:
			await shot("c_07_choice_%d" % choice)
		if Game.flags.has("ratsDone") and stage == "walk" and not dialogue.active:
			break
	await wait(1.5)
	await shot("c_08_after_%d" % choice)
	if true:   # Scrounge stays open after every choice now
		place_party(STALL + Vector3(0, 0, 2.0), Vector3(0, 0, -1))
		await wait(0.8)
		await _tour_use("trader", 0)
		await _tour_pick("Prize shelf")   # opens the chip shelf (shots mode buys the first prize if it can)
		await wait(0.5)
	# casino step 2: the Cage. Welcome chips, buy 50, cash out; the chip HUD should show the whole time.
	Game.add_gold(120)
	var cashier: Unit = null
	for u in crowd:
		if u.get_meta("staff") == "cashier":
			cashier = u
	place_party(cashier.global_position + Vector3(0, 0, 2.1), Vector3(0, 0, -1))
	await wait(0.8)
	var g0 := Game.gold
	await _tour_use("staff_cashier" + str(crowd.find(cashier)), 0)
	await _tour_pick("Buy 50")
	await shot("c_09_cage")
	print("CAGE welcome+buy chips=", Game.chips, " gold=", Game.gold, " (gold was ", g0, ") hud=", chip_hud.visible)
	await _tour_use("staff_cashier" + str(crowd.find(cashier)), 0)
	await _tour_pick("Cash out")
	print("CAGE cashout chips=", Game.chips, " gold=", Game.gold)
	Game.add_chips(60)
	place_party(STALL + Vector3(0, 0, 2.0), Vector3(0, 0, -1))
	await wait(0.6)
	await _tour_use("trader", 0)
	await _tour_pick("Prize shelf")
	print("PRIZE chips_left=", Game.chips, " (60 - beer 10 = 50 expected)")
	for k in 6:
		if dialogue.active: await advance(1, 0.4)
	var tvn := find_child("CaveCableTV", true, false) as Node3D
	place_party(tvn.global_position + tvn.global_transform.basis.z * 1.8 if tvn else Vector3.ZERO, Vector3(0, 0, -1))
	await wait(0.6)
	await _tour_use("tv", 0)
	await wait(0.5)
	var tv_res = load(TV_EPISODES[0])
	print("TV watched=", Game.flag("tvWatched"), " stream=", tv_res.get_class() if tv_res else "MISSING", " len=", tv_res.get_length() if tv_res and tv_res.has_method("get_length") else -1)
	tv_res = null
	print("CAVE TOUR choice=", choice, " ratsDone=", Game.flags.get("ratsDone", ""), " pet=", Game.flag("ratPet"), " gold=", Game.gold, " xp=", Game.xp,
		" crown=", Game.gear_owned.has("bottlecap_crown"))
	get_tree().quit()

# CASINO_VIEW=1: skip the puzzle and the choice, walk the casino for a few pictures (and a blackout)
func _casino_views() -> void:
	fade.color.a = 0.0
	Game.set_flag("caveEntered")
	Game.set_flag("sealsRead")
	Game.set_flag("sealsLever")
	Game.set_flag("sealsSolved")
	Game.set_flag("ratsDone", "trade")
	_apply_puzzle_state()
	_apply_colony_state()
	for g in roamers:
		g["done"] = true
		for u in g["units"]: u.visible = false
	stage = "walk"
	busy = false
	if OS.get_environment("CASINO_VIEW") == "vault":   # (12/02) the Royal Cheese Vault: locked, then with the key (autowin)
		place_party(VAULT_DOOR + Vector3(0, -1.15, 1.6), Vector3(0, 0, -1))
		await wait(1.0)
		var near := _nearest_interactable()
		print("VAULT nearest=", near.get("id", ""), " verb=", near.get("verb", ""))
		var ok: bool = near.get("id", "") == "vault"
		Game.set_flag("vaultKey")
		Game.dev_autowin = true
		var chips0 := Game.chips
		start(current_interactables().filter(func(i): return i["id"] == "vault")[0])
		for k in 40:
			await wait(0.4)
			if dialogue.active: dialogue._next.emit()
			if Game.flag("vaultDone") and not busy: break
		print("VAULT done=", Game.flag("vaultDone"), " chips +", Game.chips - chips0, " ring in bag=", Game.gear_in_bag().has("cheese_ring"))
		ok = ok and Game.flag("vaultDone") and Game.chips - chips0 == 1500
		print("VAULT TOUR: ", "ALL OK" if ok else "FAILED")
		await shot("vault_open")
		get_tree().quit()
		return
	if OS.get_environment("CASINO_VIEW") == "cage":   # Batch 4: the Cashier inside the Cage, reachable from the window
		place_party(CAGE + Vector3(0, 0, 1.3), Vector3(0, 0, -1))
		await wait(1.5)
		var near := _nearest_interactable()
		var cashier_u: Unit = null
		for u in crowd:
			if u.get_meta("staff") == "cashier":
				cashier_u = u
		print("CASINO CAGE nearest=", near.get("id", ""), " leader=", leader.global_position.snapped(Vector3.ONE * 0.1), " cashier=", cashier_u.global_position.snapped(Vector3.ONE * 0.1))
		await shot("cage_window")
		get_tree().quit()
		return
	if OS.get_environment("CASINO_LOOK") != "":   # CASINO_LOOK="x,y,z>lx,ly,lz;..." → free-camera close-ups only
		place_party(Vector3(0, 0, -14.0), Vector3(0, 0, -1))
		var lc := Camera3D.new()
		lc.fov = 50.0
		add_child(lc)
		lc.current = true
		var k := 0
		for spot in OS.get_environment("CASINO_LOOK").split(";"):
			var pl := spot.split(">")
			var a := pl[0].split_floats(",")
			var b := pl[1].split_floats(",")
			lc.global_position = Vector3(a[0], a[1], a[2])
			lc.look_at(Vector3(b[0], b[1], b[2]))
			await wait(0.8)
			k += 1
			await shot("look_%d" % k)
		get_tree().quit()
		return
	if OS.get_environment("CASINO_VIEW") == "games":   # every casino game once (casino_games.gd _auto), then quit
		Game.add_chips(200)
		place_party(TABLES[0][1] + Vector3(0, 0, 2.4), Vector3(0, 0, -1))
		for gid in (OS.get_environment("CASINO_GAMES").split(",") if OS.get_environment("CASINO_GAMES") != "" else ["squeakjack", "baccarat", "roulette", "slots", "wheel", "race"]):
			var it: Array = current_interactables().filter(func(i): return str(i["id"]).begins_with("game_" + gid))
			print("CASINO GAME interactable %s: %d" % [gid, it.size()])
			await CasinoGames.play(self, gid)
		get_tree().quit()
		return
	var quick := OS.get_environment("CASINO_VIEW") == "2"   # 2 = only the round-3 pictures + the arena
	for v in ([] if quick else [["cv_1_entrance", Vector3(0, 0, -14.0)], ["cv_2_cage", Vector3(0, 0, -42.0)], ["cv_3_west", Vector3(-12.0, 0, -24.0)],
			["cv_4_east", Vector3(12.0, 0, -24.0)], ["cv_5_back_east", Vector3(17.0, 0, -45.0)], ["cv_6_bar", Vector3(-15.0, 0, -47.0)]]):
		place_party(v[1], Vector3(0, 0, -1))
		await wait(1.6)
		await shot(v[0])
	if not quick:
		lights_on = false
		_casino_power(false)
		await wait(0.6)
		await shot("cv_7_blackout")
		await _set_lights(true)
		# the walk back up to the throne (stairs ramp) works?
		king.global_position = KING_MEET + Vector3(0, 0.05, 0)
		for i in 2:
			guards[i].global_position = KING_MEET + Vector3(-1.5 + 3.0 * i, 0.05, 0.5)
		await _return_to_throne()
		print("CASINO WALK king=", king.global_position.snapped(Vector3.ONE * 0.1), " guards=", guards[0].global_position.snapped(Vector3.ONE * 0.1), guards[1].global_position.snapped(Vector3.ONE * 0.1))
	# round 3 (Asar 11/29): the doorway, the booth, the shop, the wheel, then the arena + a Fight Club run (dev autowin)
	for v in [["cv_10_door", ARENA_DOOR + Vector3(-5.0, 0, 3.0)], ["cv_11_booth", POD_C + Vector3(1.0, 0, 7.5)],
			["cv_12_shop", STALL + Vector3(0, 0, 4.0)], ["cv_13_wheel", WHEEL_RAT + Vector3(-3.0, 0, 2.5)]]:
		place_party(v[1], Vector3(0, 0, -1))
		await wait(1.4)
		await shot(v[0])
	place_party(ARENA_IN, Vector3(0, 0, -1))
	await wait(1.5)
	await shot("cv_14_arena_top")
	var top_y := leader.global_position.y
	await walk_to(leader, Vector3(ARENA.x, 0, ARENA.z + ARENA_PIT_HALF - 0.8), 1.0, 8.0)
	await wait(0.5)
	await shot("cv_15_arena_pit")
	print("CASINO ARENA top_y=", snappedf(top_y, 0.01), " after stairs=", leader.global_position.snapped(Vector3.ONE * 0.1), " fighters=", fighters.size(), " crowd=", arena_crowd.size())
	Game.dev_autowin = true
	var gold0 := Game.gold
	var fc_done := [false]
	var solo := OS.get_environment("FC_MODE") == "solo"   # FC_MODE=solo: the 1v1 bracket with Lykor instead
	var go := func():
		if solo:
			await _fight_club_solo("lykor")
		else:
			await _fight_club()
		fc_done[0] = true
	go.call()
	for k in 120:
		if fc_done[0]:
			break
		await advance(1, 0.3)
	Game.dev_autowin = false
	print("CASINO FIGHT CLUB done=", Game.flag("fightClubDone"), " gold+", Game.gold - gold0, " belt=", Game.gear_owned.has("championship_belt"), " solo=", solo)
	# Spectate & bet (Batch 4): bet on the first fighter, first amount, watch the bout
	Game.add_chips(100)
	var chips0 := Game.chips
	var sp_done := [false]
	var go2 := func():
		await _on_action("fc_spectate")
		sp_done[0] = true
	go2.call()
	var shot_taken := false
	for k in 200:
		if sp_done[0]:
			break
		if dialogue.active and not dialogue._choices.is_empty():
			dialogue._picked.emit(0)
			await wait(0.3)
		elif dialogue.active:
			await advance(1, 0.3)
		else:
			await wait(0.3)
			if not shot_taken and fighters_busy:
				await wait(2.0)
				await shot("cv_16_undercard")
				shot_taken = true
	print("CASINO SPECTATE done=", sp_done[0], " chips ", chips0, " -> ", Game.chips, " bet=", get_meta("fc_bet", -1), " busy=", fighters_busy)
	print("CASINO VIEWS done, interactables near the Cage: ", current_interactables().size())
	get_tree().quit()

func _tour_lead(id: String, p: Vector3) -> void:
	var u := _member(id)
	if u != leader:
		set_leader(u)
	u.global_position = p
	cam_target = p

func _tour_use(id: String, lines: int) -> void:
	await wait(0.4)
	var its: Array = current_interactables().filter(func(i): return i["id"] == id)
	if its.is_empty():
		print("CAVE missing interactable ", id)
		return
	start(its[0])
	await advance(lines, 0.6)
	await wait(0.8)

func _tour_pick(text: String) -> void:   # advance to the next choice, pick the one containing text
	for k in 12:
		if not dialogue._choices.is_empty():
			break
		await advance(1, 0.5)
	var i := 0
	for c in dialogue._choices.size():
		if str(dialogue._choices[c]["text"]).find(text) >= 0:
			i = c
	dialogue._picked.emit(i)
	for k in 8:
		await advance(1, 0.5)
		if not dialogue.active and not busy:
			break
	await wait(0.6)

# footsteps: rough cave stone all the way through (11/26: step_stone_*, was Ebain's "hall" pack, which stays for the library)
func floor_at(_p: Vector3) -> String:
	return "stone"
