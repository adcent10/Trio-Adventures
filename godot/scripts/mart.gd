# Area: Metocy Mart (Scene 3, played as Xylo). Evening, foggy.
# Outside: walk up to the shop → Dulbers pops out → go inside.
# Inside: the "metocy" → choose: A everyone takes it · B Skorn first · C refuse · D Xylo inspects · E goblins (secret)
# The shop front and the shop room are real 3D builds based on Ebain's paintings (mart_exterior.jpg /
# mart_interior.jpg in assets/backdrops are the reference). Camera stays facing the shop (no camera turning here).
extends Level

const MS = preload("res://scripts/mart_script.gd")
const INT := Vector3(300, 0, 0)                    # the shop room is built off to the side
const DOOR_OUT := Vector3(-2.9, 0, -10.5)          # in front of the painted door
const COUNTER := INT + Vector3(0, 0, -3.0)
const DOOR_IN := INT + Vector3(5.2, 0, 2.8)
const EXIT_POS := Vector3(44, 0, 0)               # end of the trail to the Giant's Pass (Ebain 11/29: was x 14, right by Charis's driveway)
const TRAIL := [Vector2(18, 0), Vector2(24, 1.6), Vector2(34, -1.6), Vector2(44, 0)]   # the trail's centre line (x, z)
const TRAIL_HALF := 6.0                            # its walls sit at z ±6 past x 20
const RS = preload("res://scripts/ruins_script.gd")
const RUINS_Z := 6.2                               # the side path west to the Old Ruins (RUINS_PLAN.md)
const RUINS_EXIT_X := -15.5
const HOUSE_DOOR := Vector3(9.2, 0, -14.0)         # Charis's house = the house right of the Mart (its front door)
const HOUSE := Vector3(340, 0, 0)                  # its inside, built off to the side like the shop
const PC_SPOT := HOUSE + Vector3(-1.8, 0, -2.4)     # in front of Charis's gaming setup (back wall)

# "outside" → "arrived" (go inside) → "inside" → "after" (walk east) → "end"
var stage := "outside"
var inside := false
var dulbers: Unit
var pill: Node3D             # the metocy: Ebain's 3D pill (11/28), or the Midtocy card after the reveal
var pill_model: Node3D
var pill_card: Sprite3D       # the Midtocy picture
var pill_light: OmniLight3D
var tripping := false
var trip_overlay: ColorRect
var allies: Array[Unit] = []
var chief: Unit
var pass_sign: Node3D
var in_house := false
var charis: Unit

func _configure() -> void:
	night = true
	terrain_hills = true   # (1.0) Terrain3D ground + 3D trees (terrain_hills.gd)
	terrain_style = { "rect": Rect2(-26, -26, 84, 52) }   # shop front, Charis's house, ruins path west, trail east to the Pass gate
	light_dir = Vector3(0.5, 0.25, -0.8)
	clear_center = Vector2(0, -2)
	clear_radius = 7.0
	# the maps' path (Asar 11/29: + the side path west to the Old Ruins); it doubles back on itself
	# (the ground shader takes at most 12 points)
	path_pts = PackedVector2Array([Vector2(0, 16), Vector2(0, RUINS_Z), Vector2(-18.0, RUINS_Z), Vector2(0, RUINS_Z), Vector2(0, 6), Vector2(-1.5, -4),
		Vector2(-2.9, -11), Vector2(0, -1), Vector2(8, 0), Vector2(24, 1.6), Vector2(34, -1.6), Vector2(45, 0)])
	path_width = 1.8
	subtitle = "Scene 3 — Metocy Mart"
	party_ids = ["xylo", "lykor"] if Game.flag("skornKing") and not Game.flag("martDone") else ["xylo", "lykor", "skorn"]
	party_start = [Vector3(0, 0, 10), Vector3(-1, 0, 12), Vector3(1, 0, 12)]
	leader_id = "xylo"
	cam_locked = true
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	talk = {
		"lykor": [{ "who": "lykor", "mood": "smug", "line": "A store in the middle of nowhere. Totally normal." }], # DRAFT
		"skorn": [{ "who": "skorn", "mood": "confused", "line": "You think they got snacks?" }], # DRAFT
	}

func _build_level() -> void:
	# ---- outside: the shop as a real 3D building, built from Ebain's painting
	_shop_exterior()
	for k in 14:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(8.5, 16.0), 0, rng.randf_range(-11, 14))
		if p.x > 0 and abs(p.z) < 3.0 or p.x < 0 and abs(p.z - RUINS_Z) < 3.2:
			continue
		card("tree_%d" % (rng.randi() % 4 + 1), rng.randf_range(6.0, 9.0), p, rng.randf() < 0.5, true)
	for k in 12:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(6.5, 9.0), 0, rng.randf_range(-9, 12))
		if p.x > 0 and abs(p.z) < 3.0 or p.x < 0 and abs(p.z - RUINS_Z) < 3.0:
			continue
		if rng.randf() < 0.7:
			card("bush_%d" % (rng.randi() % 3 + 1), rng.randf_range(1.2, 2.0), p, rng.randf() < 0.5, true)
		else:
			Models.place(self, "namaqualand_boulder_05", p, rng.randf() * TAU, rng.randf_range(1.0, 1.6), true, Color(0.6, 0.62, 0.7))
	_walls(Vector3.ZERO, 9.5, -11.5, 14.0, true, true)
	_mart_props()
	_ruins_path()
	_charis_house()
	_pass_trail()
	# ---- inside: the shop room
	_build_room()
	dulbers = spawn_npc("dulbers", "Dulbers Frint", "dulbers", 1.3, DOOR_OUT + Vector3(0, 0, -0.5))
	dulbers.visible = false
	if Game.flag("goblinAllies"):
		chief = spawn_npc("chief", "Chief Bogdrinker", "goblin_chief", 1.45, Vector3(0, 0, 14))
		chief.set_meta("follow", true)
		chief.set_meta("follow_i", 0)
		allies.append(chief)
		for i in 3:
			var g := spawn_npc("goblin", "Goblin", "goblin", rng.randf_range(1.1, 1.3), Vector3(rng.randf_range(-2, 2), 0, 15 + i))
			g.set_meta("follow", true)
			g.set_meta("follow_i", i + 1)
			allies.append(g)

func _walls(c: Vector3, half_x: float, back_z: float, front_z: float, east_gap: bool, street := false) -> void:
	if street:   # the street: gaps west (path to the Old Ruins) and back-right (Charis's yard), RUINS_PLAN.md
		var g0 := RUINS_Z - 2.0
		var g1 := RUINS_Z + 2.0
		Util.static_box(self, c + Vector3(-half_x, 1, (back_z + g0) / 2.0), Vector3(0.5, 2, g0 - back_z))
		Util.static_box(self, c + Vector3(-half_x, 1, (g1 + front_z) / 2.0), Vector3(0.5, 2, front_z - g1))
		Util.static_box(self, c + Vector3(-half_x - 4.0, 1, g0), Vector3(8.0, 2, 0.5))   # the path's sides
		Util.static_box(self, c + Vector3(-half_x - 4.0, 1, g1), Vector3(8.0, 2, 0.5))
		Util.static_box(self, c + Vector3(-half_x - 8.2, 1, RUINS_Z), Vector3(0.5, 2, 4.5))
		Util.static_box(self, c + Vector3(-0.0, 1, back_z), Vector3(11.0, 2, 0.5))        # back wall, left part (x -5.5..5.5)
		Util.static_box(self, c + Vector3(-7.5, 1, back_z), Vector3(4.0, 2, 0.5))
		Util.static_box(self, c + Vector3(5.5, 1, back_z - 1.4), Vector3(0.5, 2, 2.8))    # Charis's yard sides
		Util.static_box(self, c + Vector3(half_x, 1, back_z - 1.4), Vector3(0.5, 2, 2.8))
		Util.static_box(self, c + Vector3(half_x, 1, (back_z - 2.2) / 2.0), Vector3(0.5, 2, -2.2 - back_z))
		Util.static_box(self, c + Vector3(half_x, 1, (front_z + 2.2) / 2.0), Vector3(0.5, 2, front_z - 2.2))
		# (Ebain 11/29) the east road runs on into the trail to the Giant's Pass (_pass_trail): walls widen to ±TRAIL_HALF past x 20
		var tx1 := EXIT_POS.x + 3.0
		Util.static_box(self, c + Vector3(20.0, 1, -(2.4 + TRAIL_HALF) / 2.0), Vector3(0.5, 2, TRAIL_HALF - 2.4))
		Util.static_box(self, c + Vector3(20.0, 1, (2.4 + TRAIL_HALF) / 2.0), Vector3(0.5, 2, TRAIL_HALF - 2.4))
		Util.static_box(self, c + Vector3((20.0 + tx1) / 2.0, 1, -TRAIL_HALF), Vector3(tx1 - 20.0, 2, 0.5))
		Util.static_box(self, c + Vector3((20.0 + tx1) / 2.0, 1, TRAIL_HALF), Vector3(tx1 - 20.0, 2, 0.5))
		Util.static_box(self, c + Vector3(tx1, 1, 0), Vector3(0.5, 2, TRAIL_HALF * 2.0))
		# (Asar 11/29) the east road's north side opens onto Charis's driveway so you can walk right up to the F80
		var dx0 := CharisProps.DRIVE_X - CharisProps.DRIVE_W / 2.0 - 0.15
		var dx1 := CharisProps.DRIVE_X + CharisProps.DRIVE_W / 2.0 + 0.15
		Util.static_box(self, c + Vector3((9.0 + dx0) / 2.0, 1, -2.4), Vector3(dx0 - 9.0, 2, 0.5))
		Util.static_box(self, c + Vector3((dx1 + 20.0) / 2.0, 1, -2.4), Vector3(20.0 - dx1, 2, 0.5))
		Util.static_box(self, c + Vector3(dx1 + 0.25, 1, (CharisProps.DRIVE_Z0 - 2.4) / 2.0), Vector3(0.5, 2, -2.4 - CharisProps.DRIVE_Z0))   # driveway's far side
		Util.static_box(self, c + Vector3(CharisProps.DRIVE_X, 1, CharisProps.DRIVE_Z0 - 0.3), Vector3(CharisProps.DRIVE_W + 1.0, 2, 0.5))   # its top end
		Util.static_box(self, c + Vector3(14.75, 1, 2.4), Vector3(10.5, 2, 0.5))
		Util.static_box(self, c + Vector3(0, 1, front_z), Vector3(half_x * 2, 2, 0.5))
		return
	Util.static_box(self, c + Vector3(-half_x, 1, (back_z + front_z) / 2.0), Vector3(0.5, 2, front_z - back_z))
	if east_gap:
		Util.static_box(self, c + Vector3(half_x, 1, (back_z - 2.2) / 2.0), Vector3(0.5, 2, -2.2 - back_z))
		Util.static_box(self, c + Vector3(half_x, 1, (front_z + 2.2) / 2.0), Vector3(0.5, 2, front_z - 2.2))
		Util.static_box(self, c + Vector3(18, 1, 0), Vector3(0.5, 2, 8))
		Util.static_box(self, c + Vector3(13.5, 1, -2.4), Vector3(9, 2, 0.5))
		Util.static_box(self, c + Vector3(13.5, 1, 2.4), Vector3(9, 2, 0.5))
	else:
		Util.static_box(self, c + Vector3(half_x, 1, (back_z + front_z) / 2.0), Vector3(0.5, 2, front_z - back_z))
	Util.static_box(self, c + Vector3(0, 1, back_z), Vector3(half_x * 2, 2, 0.5))
	Util.static_box(self, c + Vector3(0, 1, front_z), Vector3(half_x * 2, 2, 0.5))

# ================================================================ the shop as a real building (inspired by Ebain's painting)
const SHOP_X := -1.5          # centre of the shop front
const SHOP_FRONT := -11.3     # z of the front wall
var room_lights: Array = []   # interior lights (they go wild when everyone trips)
var glow_jars: Array = []     # blue jar material (turns pink when tripping)

func _shop_exterior() -> void:
	var planks := Models.mat("weathered_planks", 1.4, Color(0.75, 0.66, 0.58))
	var beam := Models.mat("weathered_planks", 1.0, Color(0.42, 0.33, 0.27))
	var stone := Models.mat("rustic_stone_wall", 1.6, Color(0.7, 0.7, 0.75))
	var roof := Models.mat("grey_roof_tiles", 1.4, Color(0.62, 0.64, 0.7))
	var f := SHOP_FRONT
	var w := 11.0
	var d := 6.0
	var c := Vector3(SHOP_X, 0, f - d / 2.0)
	# stone footing + plank body
	Models.block(self, c + Vector3(0, 0.15, 0), Vector3(w + 0.3, 0.3, d + 0.3), stone, 0.0, true)
	Models.block(self, c + Vector3(0, 0.3 + 1.7, 0), Vector3(w, 3.4, d), planks)
	Util.static_box(self, c + Vector3(0, 1.5, 0), Vector3(w, 3.0, d))
	# timber frame on the front: posts + beams
	for x in [-w / 2.0, -2.6, -0.5, w / 2.0]:
		Models.block(self, Vector3(SHOP_X + x, 2.0, f + 0.08), Vector3(0.24, 3.4, 0.2), beam)
	for y in [0.45, 3.6]:
		Models.block(self, Vector3(SHOP_X, y, f + 0.1), Vector3(w + 0.2, 0.22, 0.22), beam)
	# gable roof (ridge runs left-right) + overhang
	var pitch := deg_to_rad(36.0)
	var run := d / 2.0 + 0.7
	var slope := run / cos(pitch)
	for s in [-1.0, 1.0]:
		var rp := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(w + 1.2, 0.16, slope)
		rp.mesh = bm
		rp.material_override = roof
		rp.position = c + Vector3(0, 3.7 + tan(pitch) * run / 2.0, s * run / 2.0)
		rp.rotation.x = s * pitch
		add_child(rp)
	for s in [-1.0, 1.0]:   # gable ends (triangles filled with planks)
		var tri := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(d, tan(pitch) * d / 2.0, 0.2)
		tri.mesh = pm
		tri.material_override = planks
		tri.position = c + Vector3(s * w / 2.0, 3.7 + tan(pitch) * d / 4.0, 0)
		tri.rotation.y = PI / 2.0
		add_child(tri)
	Models.cylinder(self, c + Vector3(-3.6, 3.6, -1.2), 0.45, 0.42, 3.0, stone, 10)   # chimney
	_smoke_at(c + Vector3(-3.6, 6.7, -1.2))
	# the door (a real one) + step
	var door := Models.place(self, "large_castle_door", Vector3(DOOR_OUT.x, 0.28, f + 0.05), 0.0, 0.72)
	door.name = "ShopDoor"
	Models.block(self, Vector3(DOOR_OUT.x, 0.12, f + 0.45), Vector3(1.8, 0.24, 0.6), stone)
	# window right of the door: glowing blue shelves behind a lattice
	_shop_window(Vector3(SHOP_X + 0.6, 1.75, f), Vector2(1.7, 1.25))
	# display window with a canvas awning and a ledge of bottles
	_shop_window(Vector3(SHOP_X + 3.3, 1.65, f), Vector2(2.0, 1.4))
	Models.block(self, Vector3(SHOP_X + 3.3, 0.85, f + 0.35), Vector3(2.4, 0.1, 0.6), beam)
	Models.place(self, "wine_bottles_01", Vector3(SHOP_X + 2.5, 0.9, f + 0.35), 0.0, 1.0)
	Models.place(self, "ceramic_vase_01", Vector3(SHOP_X + 3.9, 0.9, f + 0.3), 0.0, 1.0)
	Models.place(self, "brass_vase_01", Vector3(SHOP_X + 4.3, 0.9, f + 0.4), 0.0, 0.7)
	var canvas := Models.mat("fabric_pattern_05", 1.2, Color(0.72, 0.66, 0.52))
	var aw := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(3.0, 0.05, 1.8)
	aw.mesh = am
	aw.material_override = canvas
	aw.position = Vector3(SHOP_X + 3.3, 2.75, f + 0.85)
	aw.rotation.x = deg_to_rad(22.0)
	add_child(aw)
	for x in [1.9, 4.7]:
		Models.block(self, Vector3(SHOP_X + x, 1.25, f + 1.7), Vector3(0.12, 2.5, 0.12), beam, 0.0, true)
	# hanging sign on a bracket over the door
	Models.block(self, Vector3(DOOR_OUT.x - 0.9, 3.25, f + 0.75), Vector3(0.1, 0.1, 1.5), beam)
	var sign_board := Models.block(self, Vector3(DOOR_OUT.x - 0.9, 2.75, f + 1.35), Vector3(0.08, 0.75, 1.6), planks)
	sign_board.rotation.y = 0.0
	for side in [-1.0, 1.0]:
		var t := Label3D.new()
		t.text = "METOCY\nMART"
		t.font_size = 64
		t.pixel_size = 0.005
		t.modulate = Color(0.95, 0.85, 0.55)
		t.outline_size = 6
		t.outline_modulate = Color(0.1, 0.06, 0.03)
		t.position = Vector3(DOOR_OUT.x - 0.9 + side * 0.05, 2.78, f + 1.35)
		t.rotation.y = side * PI / 2.0
		add_child(t)
	var front_sign := Label3D.new()   # painted lettering over the door, facing the street
	front_sign.text = "METOCY MART  ·  NO REFUNDS"
	front_sign.font_size = 56
	front_sign.pixel_size = 0.006
	front_sign.modulate = Color(0.95, 0.82, 0.5)
	front_sign.outline_size = 8
	front_sign.outline_modulate = Color(0.08, 0.05, 0.02)
	front_sign.position = Vector3(SHOP_X, 3.25, f + 0.22)
	add_child(front_sign)
	# oil lamps by the door
	for x in [DOOR_OUT.x - 0.95, DOOR_OUT.x + 1.0]:
		Models.block(self, Vector3(x, 2.6, f + 0.25), Vector3(0.06, 0.06, 0.4), beam)
		Models.place(self, "vintage_oil_lamp", Vector3(x, 1.85, f + 0.42), 0.0, 0.9)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.38)
		l.light_energy = 1.6
		l.omni_range = 5.5
		l.position = Vector3(x, 2.3, f + 0.6)
		add_child(l)
		add_glow(l.position, Color(1.0, 0.7, 0.4), 5.0, func(): return 0.9)
	# the old stone town behind it
	_house(Vector3(-12.5, 0, -16.5), Vector3(6.5, 6.5, 6.0), 0.15)
	_house(Vector3(9.5, 0, -17.0), Vector3(7.0, 5.8, 6.0), -0.1)
	_house(Vector3(-1.0, 0, -24.0), Vector3(12.0, 8.0, 6.0), 0.0)
	_house(Vector3(-20.0, 0, -12.0), Vector3(6.0, 5.5, 6.0), 0.5)
	# big dead trees framing it like the painting
	card("tree_2", 11.0, Vector3(-8.6, 0, -15.0), false, false)
	card("tree_4", 10.0, Vector3(6.2, 0, -16.0), true, false)

func _shop_window(p: Vector3, size: Vector2) -> void:
	var beam := Models.mat("weathered_planks", 1.0, Color(0.4, 0.31, 0.25))
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.25, 0.5, 0.95)
	glass.emission_enabled = true
	glass.emission = Color(0.3, 0.6, 1.0)
	glass.emission_energy_multiplier = 1.6
	glow_jars.append(glass)
	var q := QuadMesh.new()
	q.size = size
	Util.add_mesh(self, q, glass, p + Vector3(0, 0, 0.12))
	for i in 3:   # bottle silhouettes on two little shelves behind the glass
		for row in 2:
			var b := CylinderMesh.new()
			b.top_radius = 0.035
			b.bottom_radius = 0.06
			b.height = 0.22
			Util.add_mesh(self, b, Util.mat(Color(0.05, 0.08, 0.15)), p + Vector3(-size.x * 0.3 + i * size.x * 0.3, -0.3 + row * 0.5, 0.15))
	for k in [-1.0, 1.0]:   # lattice + frame
		Models.block(self, p + Vector3(k * size.x / 2.0, 0, 0.18), Vector3(0.12, size.y + 0.2, 0.1), beam)
		Models.block(self, p + Vector3(0, k * size.y / 2.0, 0.18), Vector3(size.x + 0.2, 0.12, 0.1), beam)
	Models.block(self, p + Vector3(0, 0, 0.19), Vector3(0.05, size.y, 0.05), beam)
	Models.block(self, p + Vector3(0, 0, 0.19), Vector3(size.x, 0.05, 0.05), beam)
	var l := OmniLight3D.new()
	l.light_color = Color(0.35, 0.6, 1.0)
	l.light_energy = 1.4
	l.omni_range = 4.0
	l.position = p + Vector3(0, 0, 0.9)
	add_child(l)

func _house(c: Vector3, size: Vector3, rot: float) -> void:
	var stone := Models.mat("castle_wall_slates", 2.0, Color(0.55, 0.57, 0.65))
	var roof := Models.mat("grey_roof_tiles", 1.6, Color(0.5, 0.52, 0.58))
	var root := Node3D.new()
	root.position = c
	root.rotation.y = rot
	add_child(root)
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	body.mesh = bm
	body.material_override = stone
	body.position = Vector3(0, size.y / 2.0, 0)
	root.add_child(body)
	var rf := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(size.x + 0.6, size.y * 0.45, size.z + 0.6)
	rf.mesh = pm
	rf.material_override = roof
	rf.position = Vector3(0, size.y + size.y * 0.225, 0)
	root.add_child(rf)
	for k in 4:   # windows, one or two lit
		var lit := k == 1 or (k == 3 and size.x > 8.0)
		var wm := Util.mat(Color(1.0, 0.7, 0.35) if lit else Color(0.04, 0.04, 0.06))
		if lit:
			wm.emission_enabled = true
			wm.emission = Color(1.0, 0.65, 0.3)
			wm.emission_energy_multiplier = 1.2
		var q := QuadMesh.new()
		q.size = Vector2(0.8, 1.1)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = wm
		mi.position = Vector3(-size.x * 0.32 + (k % 2) * size.x * 0.64, size.y * (0.35 if k < 2 else 0.72), size.z / 2.0 + 0.02)
		root.add_child(mi)
	Util.static_box(self, c + Vector3(0, size.y / 2.0, 0), size, rot)

func _smoke_at(p: Vector3) -> void:
	var sm := CPUParticles3D.new()
	sm.amount = 10
	sm.lifetime = 4.0
	sm.mesh = Fx.quad(1.0, false)
	sm.direction = Vector3.UP
	sm.spread = 10.0
	sm.gravity = Vector3(0.2, 0.3, 0)
	sm.initial_velocity_min = 0.4
	sm.initial_velocity_max = 0.6
	sm.scale_amount_curve = Fx.curve([[0.0, 0.4], [1.0, 1.6]])
	sm.color_ramp = Fx.ramp([[0.0, Color(0.5, 0.5, 0.55, 0)], [0.2, Color(0.45, 0.45, 0.5, 0.25)], [1.0, Color(0.5, 0.5, 0.55, 0)]])
	sm.position = p
	add_child(sm)

# The shop room: plank walls, tall shelves of jars (some glowing blue), books, hanging herbs, candles
func _shop_interior() -> void:
	var dark := Models.mat("weathered_planks", 1.0, Color(0.5, 0.42, 0.36))
	var wall := Models.mat("raw_plank_wall", 2.0, Color(0.7, 0.62, 0.55))
	Models.block(self, INT + Vector3(0, 3.5, -5.0), Vector3(14, 7, 0.3), wall)                  # back wall
	for x in [-6.9, 6.9]:   # side walls; (Asar 11/23) they run on past the door toward the camera so you can't see out the sides
		Models.block(self, INT + Vector3(x, 3.5, 7.0), Vector3(0.3, 7, 25), wall)
	for z in [-3.5, -0.5, 2.5]:                                                                     # ceiling beams
		Models.block(self, INT + Vector3(0, 5.2, z), Vector3(14, 0.3, 0.3), dark)
	# tall shelves along the back wall, packed with jars
	for x in [-5.0, -2.6, 2.6, 5.0]:
		_shelf(INT + Vector3(x, 0, -4.55), 2.1, 3.4)
	_shelf(INT + Vector3(-6.45, 0, -1.8), 2.1, 3.0, PI / 2.0)
	_shelf(INT + Vector3(6.45, 0, -1.2), 2.1, 3.0, -PI / 2.0)
	# hanging herbs + a couple of skull-ish jars of… something
	for k in 9:
		var hx := -5.5 + k * 1.35
		Models.block(self, INT + Vector3(hx, 4.65, -3.5), Vector3(0.03, 0.8, 0.03), dark)
		_box_c(INT + Vector3(hx, 4.15, -3.5), Vector3(0.22, 0.45, 0.22), Color(0.32, 0.4, 0.2) if k % 2 == 0 else Color(0.45, 0.32, 0.18))
	# counter clutter: scale-ish vase, magnifying glass (for Xylo), books, oil lamp
	Models.place(self, "book_encyclopedia_set_01", COUNTER + Vector3(-0.9, 1.06, -0.45), 0.2, 1.0)
	Models.place(self, "magnifying_glass_01", COUNTER + Vector3(0.6, 1.07, -0.35), 0.0, 1.2).rotation = Vector3(-PI / 2.0, 0.5, 0)
	Models.place(self, "vintage_oil_lamp", COUNTER + Vector3(1.15, 1.06, -0.5), 0.0, 0.7)
	Models.place(self, "antique_ceramic_vase_01", INT + Vector3(-3.8, 0, -3.9), 0.0, 1.4)
	Models.place(self, "brass_vase_01", INT + Vector3(3.8, 0, -3.9), 0.0, 1.2)

func _shelf(base: Vector3, w: float, h: float, rot := 0.0) -> void:
	var wood := Models.mat("weathered_planks", 0.9, Color(0.42, 0.32, 0.25))
	var root := Node3D.new()
	root.position = base
	root.rotation.y = rot
	add_child(root)
	var parts := []
	for s in [-1.0, 1.0]:
		parts.append([Vector3(s * w / 2.0, h / 2.0, 0), Vector3(0.08, h, 0.45)])
	var rows := 5
	for r in rows:
		parts.append([Vector3(0, 0.15 + r * (h - 0.3) / (rows - 1), 0), Vector3(w, 0.05, 0.45)])
	parts.append([Vector3(0, h / 2.0, -0.21), Vector3(w, h, 0.03)])
	for pt in parts:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = pt[1]
		mi.mesh = bm
		mi.material_override = wood
		mi.position = pt[0]
		root.add_child(mi)
	for r in rows - 1:   # jars on every shelf
		var y: float = 0.175 + r * (h - 0.3) / (rows - 1)
		var x := -w / 2.0 + 0.2
		while x < w / 2.0 - 0.15:
			var jh := randf_range(0.18, 0.42)
			var jr := randf_range(0.06, 0.12)
			var glow := randf() < 0.3
			var cm := CylinderMesh.new()
			cm.top_radius = jr * 0.85
			cm.bottom_radius = jr
			cm.height = jh
			var m: StandardMaterial3D
			if glow:
				m = _blue_glass()
			else:
				m = Util.mat([Color(0.35, 0.25, 0.15), Color(0.2, 0.25, 0.18), Color(0.45, 0.4, 0.32), Color(0.15, 0.12, 0.1)][randi() % 4])
			var mi := MeshInstance3D.new()
			mi.mesh = cm
			mi.material_override = m
			mi.position = Vector3(x, y + jh / 2.0, randf_range(-0.05, 0.08))
			root.add_child(mi)
			x += jr * 2.0 + randf_range(0.04, 0.12)
	Util.static_box(self, base + Vector3(0, h / 2.0, 0), Vector3(w, h, 0.5), rot)

var _blue_mat: StandardMaterial3D
func _blue_glass() -> StandardMaterial3D:
	if _blue_mat == null:
		_blue_mat = StandardMaterial3D.new()
		_blue_mat.albedo_color = Color(0.3, 0.6, 1.0)
		_blue_mat.emission_enabled = true
		_blue_mat.emission = Color(0.25, 0.55, 1.0)
		_blue_mat.emission_energy_multiplier = 2.2
		glow_jars.append(_blue_mat)
	return _blue_mat

func _box_c(p: Vector3, size: Vector3, c: Color) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	Util.add_mesh(self, bm, Util.mat(c), p)

# Tripping: the room's lights and glowing jars go purple/pink instead of swapping a painting
func _trip_room(on: bool) -> void:
	for l in room_lights:
		l.light_color = Color(0.85, 0.35, 1.0) if on else Color(1.0, 0.7, 0.4)
	for m in glow_jars:
		m.emission = Color(1.0, 0.3, 0.8) if on else Color(0.25, 0.55, 1.0)
		m.albedo_color = Color(1.0, 0.4, 0.85) if on else Color(0.3, 0.6, 1.0)

# Real props in front of the shop (Poly Haven, CC0): cobblestones, barrels, crates, sacks, lantern posts
func _mart_props() -> void:
	Models.patch(self, Vector3(-0.5, 0, -8.0), Vector2(19, 9), "cobblestone_floor_04", 2.2, Color(0.32, 0.33, 0.4))
	var sack := Color(0.95, 0.8, 0.6)
	Models.place(self, "wine_barrel_01", Vector3(-7.4, 0, -10.0), 0.4, 1.0, true)
	Models.place(self, "wine_barrel_01", Vector3(-6.6, 0, -9.3), 1.7, 0.95, true)
	Models.place(self, "wooden_crate_02", Vector3(-5.6, 0, -10.2), 1.5, 1.0, true)
	Models.place(self, "wooden_crate_01", Vector3(-5.6, 0.46, -10.2), 1.4, 0.95)
	Models.place(self, "compost_bag_02", Vector3(-6.0, 0, -8.9), 0.6, 1.1, false, sack)
	Models.place(self, "compost_bag_02", Vector3(-6.4, 0, -8.5), 2.3, 1.0, false, sack)
	Models.place(self, "wine_barrel_01", Vector3(6.4, 0, -10.0), 0.9, 1.0, true)
	Models.place(self, "wooden_crate_02", Vector3(7.6, 0, -9.4), 0.2, 1.0, true)
	Models.place(self, "compost_bag_02", Vector3(5.6, 0, -9.0), 1.2, 1.1, false, sack)
	Models.place(self, "wooden_crate_01", Vector3(4.6, 0, -9.8), 0.3, 1.0, true)
	Models.place(self, "wooden_bucket_01", Vector3(5.0, 0, -8.6), 0.0, 1.0)
	var post := Models.mat("weathered_planks", 1.0, Color(0.6, 0.5, 0.42))
	for x in [-4.6, 1.6]:   # lantern posts flanking the path to the door
		Models.block(self, Vector3(x, 1.1, -8.4), Vector3(0.16, 2.2, 0.16), post, 0.0, true)
		Models.block(self, Vector3(x + 0.25, 2.15, -8.4), Vector3(0.6, 0.1, 0.1), post)
		Models.place(self, "wooden_lantern_01", Vector3(x + 0.5, 1.65, -8.4), 0.0, 0.9)
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 1.2
		l.omni_range = 5.0
		l.position = Vector3(x + 0.5, 1.9, -8.4)
		add_child(l)
		add_glow(l.position, Color(1.0, 0.7, 0.4), 4.0, func(): return 0.8)

func _room_props() -> void:
	var dark := Models.mat("weathered_planks", 1.0, Color(0.55, 0.45, 0.4))
	Models.block(self, INT + Vector3(0, 0.5, -3.45), Vector3(3.4, 1.0, 0.7), dark, 0.0, true)       # the counter
	Models.block(self, INT + Vector3(0, 1.03, -3.45), Vector3(3.6, 0.06, 0.85), Models.mat("weathered_planks", 1.0))
	Models.place(self, "wooden_candlestick", INT + Vector3(-1.4, 1.06, -3.5), 0.0, 1.3)
	Models.place(self, "wooden_candlestick", INT + Vector3(1.3, 1.06, -3.4), 0.0, 1.3)
	for x in [-1.4, 1.3]:
		var c := OmniLight3D.new()
		c.light_color = Color(1.0, 0.72, 0.4)
		c.light_energy = 0.9
		c.omni_range = 3.0
		c.position = INT + Vector3(x, 1.5, -3.3)
		add_child(c)
	Models.place(self, "wine_barrel_01", INT + Vector3(-5.6, 0, -3.3), 0.3, 1.0, true)
	Models.place(self, "wine_barrel_01", INT + Vector3(-5.8, 0, -2.2), 1.4, 0.95, true)
	Models.place(self, "wine_barrel_01", INT + Vector3(5.7, 0, -3.1), 2.0, 1.0, true)
	Models.place(self, "wooden_candlestick", INT + Vector3(5.7, 0.87, -3.1), 0.0, 1.3)
	Models.place(self, "compost_bag_02", INT + Vector3(-5.4, 0, 0.4), 0.4, 1.1, false, Color(0.95, 0.8, 0.6))
	Models.place(self, "compost_bag_02", INT + Vector3(-5.9, 0, 1.0), 1.9, 1.0, false, Color(0.95, 0.8, 0.6))
	Models.place(self, "wooden_crate_02", INT + Vector3(5.4, 0, 1.6), 0.0, 1.0, true)
	Models.place(self, "wooden_crate_01", INT + Vector3(5.4, 0.46, 1.6), 0.3, 0.95)
	Models.place(self, "wooden_bookshelf_worn", INT + Vector3(-6.0, 0, -0.9), PI / 2.0, 1.0, true)
	Models.place(self, "wine_bottles_01", INT + Vector3(-5.95, 0.95, -1.2), PI / 2.0, 1.0)
	Models.place(self, "wine_bottles_01", INT + Vector3(-5.95, 1.45, -1.3), PI / 2.0, 1.0)
	Models.place(self, "brass_pot_01", INT + Vector3(-1.2, 0, 2.6), 0.0, 1.2)
	Models.place(self, "ceramic_pot", INT + Vector3(3.9, 0, -3.6), 0.6, 1.0)

func _build_room() -> void:
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(16, 1, 14)
	cs.shape = bs
	cs.position = INT + Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	add_child(floor_body)
	var pm := PlaneMesh.new()
	pm.size = Vector2(16, 30)
	Util.add_mesh(self, pm, Models.mat("old_wooden_floor_01", 2.0, Color(0.75, 0.65, 0.58)), INT + Vector3(0, 0.001, 8))
	_shop_interior()
	var wall_m := Util.mat(Color(0.1, 0.065, 0.045))
	wall_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# (11/30, 360 camera) a closed room: one-sided panels facing in (not drawn from outside), front wall included
	var wall := PlaneMesh.new()
	wall.size = Vector2(14, 12.0)
	Util.add_mesh(self, wall, wall_m, INT + Vector3(-7.0, 4, 0.2), Vector3(0, 0, -PI / 2.0))
	Util.add_mesh(self, wall, wall_m, INT + Vector3(7.0, 4, 0.2), Vector3(0, 0, PI / 2.0))
	var front := PlaneMesh.new()
	front.size = Vector2(14, 14)
	Util.add_mesh(self, front, wall_m, INT + Vector3(0, 4, 6.0), Vector3(-PI / 2.0, 0, 0))
	var shell := PlaneMesh.new()   # dark back wall + ceiling so no sky shows around the backdrop
	shell.size = Vector2(40, 20)
	Util.add_mesh(self, shell, wall_m, INT + Vector3(0, 6, -5.3), Vector3(PI / 2.0, 0, 0))
	var lid := PlaneMesh.new()
	lid.size = Vector2(40, 34)
	Util.add_mesh(self, lid, wall_m, INT + Vector3(0, 7.6, 7), Vector3(PI, 0, 0))
	_walls(INT, 6.5, -4.2, 5.5, false)
	interior_shell(INT)   # (11/30) dark all round: the camera turns 360 now
	_room_props()
	add_glow(INT + Vector3(0, 1, -1), Color(1.0, 0.72, 0.45), 10.0, func(): return 0.75, true)
	for p in [INT + Vector3(-4.5, 2, -3.5), INT + Vector3(4.5, 2, -3.5), INT + Vector3(0, 3, 0)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.7, 0.4)
		l.light_energy = 1.6
		l.omni_range = 8.0
		l.position = p
		add_child(l)
		room_lights.append(l)
	pill = Node3D.new()
	pill.position = COUNTER + Vector3(0, 1.4, 0.3)
	pill.visible = false
	add_child(pill)
	pill_model = Models.metocy(pill, 0.5)
	pill_card = Sprite3D.new()
	pill_card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pill_card.shaded = false
	pill_card.visible = false
	pill.add_child(pill_card)
	pill_light = OmniLight3D.new()
	pill_light.light_color = Color(0.4, 0.7, 1.0)
	pill_light.light_energy = 0.0
	pill_light.omni_range = 4.0
	pill_light.position = pill.position
	add_child(pill_light)

# ---------------------------------------------------------------- per frame
func _level_process(_delta: float) -> void:
	F80.process(self)   # Lykor's bubble when you walk up to the F80
	if pill.visible:
		pill.position.y = COUNTER.y + 1.4 + sin(t * 2.2) * 0.06
	if tripping:
		cam.rotation.z = sin(t * 0.9) * 0.05
		trip_overlay.color.a = 0.16 + sin(t * 1.7) * 0.06
		for u in party:
			if u.has_meta("tripping"):
				u.sprite.modulate = Color.from_hsv(fmod(t * 0.1 + u.global_position.x * 0.05, 1.0), 0.35, 1.0)
	if (stage == "outside" or stage == "arrived") and not inside and not in_house:
		_check_early_village_exit()
	elif has_meta("early_back_sign"):
		(get_meta("early_back_sign") as Label3D).visible = false
	if busy:
		return
	if (stage == "outside" or stage == "after") and not inside and not in_house and leader.global_position.x < RUINS_EXIT_X:
		stage = "end"
		_to_ruins()
	elif (stage == "outside" or stage == "arrived") and not inside and not in_house and Vector2(leader.global_position.x, leader.global_position.z - 13.0).length() < 2.2:
		stage = "end"
		_to_village()
	elif stage == "outside" and not in_house and leader.global_position.z < 1.5:
		stage = "arrived"
		_arrive()
	elif stage == "after" and leader.global_position.distance_to(EXIT_POS) < 3.0:
		stage = "end"
		_to_pass()

func _check_early_village_exit() -> void:
	var sign: Label3D = get_meta("early_back_sign") if has_meta("early_back_sign") else null
	if sign == null:
		sign = Label3D.new()
		sign.text = "Back to Goblin Village"
		sign.font_size = 40
		sign.pixel_size = 0.008
		sign.outline_size = 12
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign.modulate = Color("#ffdf8a")
		sign.position = Vector3(0, 1.6, 13.0)
		add_child(sign)
		set_meta("early_back_sign", sign)
	sign.visible = not busy and not Game.changing

func _to_village() -> void:
	busy = true
	freeze_all(true)
	await fade_out(0.6)
	Game.travel("res://village.tscn", "mart", leader.id)

func _to_ruins() -> void:
	busy = true
	freeze_all(true)
	await fade_out(0.7)
	if Game.flag("ruinsStarted"):
		Game.travel("res://ruins.tscn", "mart", leader.id)
	else:
		Game.goto("res://ruins.tscn")

func _to_pass() -> void:
	busy = true
	freeze_all(true)
	if Game.flag("giantDone"):   # the giant's already handled: walk straight back into the pass
		await fade_out(0.6)
		Game.travel("res://pass.tscn", "mart", leader.id)
		return
	await fade_out(1.0)
	Game.goto("res://pass.tscn")

# maps: the shop is the one building; inside it (built off to the side at INT) the maps say so
func map_buildings() -> Array:
	return [{ "pos": Vector3(SHOP_X, 0, SHOP_FRONT - 3.0), "name": "Metocy Mart" }, { "pos": Vector3(-17.5, 0, RUINS_Z), "name": "To the Old Ruins" }]

func map_place() -> String:
	if leader and leader.global_position.x > 320.0:
		return "Charis's House"
	return "Metocy Mart" if leader and leader.global_position.x > 200.0 else ""

func map_place_door() -> Vector3:
	return HOUSE_DOOR if in_house else DOOR_OUT

func _level_interactables() -> Array:
	if in_house:   # Charis's house: open before the Mart scene and after it (Ebain 11/24)
		var f80_list: Array = F80.interactables(self)
		var quest_shelf := f80_list.any(func(i): return i["id"] == "f80_shelf")   # the questline's shelf step wins
		var list: Array = [
			{ "id": "house_exit", "label": "outside", "verb": "Go", "pos": HOUSE + Vector3(0, 0, 3.6), "h": 2.2, "r": 1.8, "steps": [{ "do": "house_out" }] },
			{ "id": "pc", "label": "Charis's PC", "verb": "Use", "pos": PC_SPOT, "h": 1.5, "r": 1.6, "steps": [{ "do": "charis_pc" }] },   # Asar 11/28: his desktop (charis_inspect.gd)
			{ "id": "charis_cat", "label": "Morgana", "verb": "Pet", "pos": HOUSE + Vector3(0.5, 0.0, -2.3), "h": 0.9, "r": 1.6, "steps": [{ "do": "pet_morgana" }] },
		]
		if not quest_shelf:
			list.append({ "id": "charis_shelf", "label": "Charis's collector shelf", "verb": "Look at", "pos": HOUSE + Vector3(-4.2, 0, -3.2), "h": 2.2, "r": 1.6, "steps": [{ "do": "charis_shelf" }] })   # Asar 11/28
		return list + f80_list   # (Charis's questline 11/28: he's outside by his car now, not in here)
	var house_door := { "id": "house_door", "label": "Charis's house", "verb": "Go inside" if Game.flag("f80Started") else "Knock on", "pos": HOUSE_DOOR + Vector3(0, 0, 0.9), "h": 2.4, "r": 1.8, "steps": F80.door_steps() }   # locked until Charis's quest starts (Ebain 11/28)
	if stage == "after":
		if inside:
			return [{ "id": "shop_exit", "label": "outside", "verb": "Go", "pos": DOOR_IN, "h": 2.2, "r": 1.8, "steps": [{ "do": "shop_out" }] }]
		return [{ "id": "door", "label": "Metocy Mart", "verb": "Go inside", "pos": DOOR_OUT, "h": 2.4, "r": 2.6, "steps": [{ "do": "shop_in" }] }, house_door] + F80.interactables(self)
	if stage == "arrived":   # Dulbers comes out when you try the door
		return [
			{ "id": "door", "label": "Metocy Mart", "verb": "Go inside", "pos": DOOR_OUT, "h": 2.4, "r": 3.0, "steps": MS.DULBERS_OUT + [{ "do": "enter_shop" }] + MS.SHOP },
			house_door,
		] + F80.interactables(self)   # Charis's questline works before the Mart scene too (Ebain 11/29)
	return []

# ---------------------------------------------------------------- story
func _begin() -> void:
	busy = true
	fade_in(1.5)
	await wait(0.8)
	if not Game.flag("martIntro"):   # (11/30) back from the village before the Mart scene: no second intro
		Game.set_flag("martIntro")
		await run_dialogue(MS.INTRO)
	else:
		busy = false
	objective("Walk up to the shop.", DOOR_OUT)

func _arrive() -> void:
	if not Game.flag("martArrived"):   # (Ebain 11/30) the "I can feel it" banter plays once, even after walking back or a reload
		Game.set_flag("martArrived")
		focus_override = Vector3(-1.5, 0, -6.5)
		await run_dialogue(MS.ARRIVE)
		focus_override = null
	objective("Go inside the Metocy Mart.", DOOR_OUT)

func _on_action(n: String) -> void:
	match n:
		"shop_in":
			await _shop_in()
		"shop_out":
			await _shop_out()
		"house_in":
			await _house_in()
		"house_out":
			await _house_out()
		"charis_talk":
			var first := not Game.flag("charisMet")
			Game.set_flag("charisMet")
			await run_nested(RS.CHARIS_HI if first else RS.CHARIS_AGAIN)
		"dulbers_appears":
			Game.set_flag("dulbersMet")   # achievement "Hey guys it's your boy"
			dulbers.global_position = DOOR_OUT
			dulbers.visible = true
			_poof(DOOR_OUT, Color(0.6, 0.5, 0.9))
			hop(dulbers, 0.5)
			await walk_to(dulbers, leader.global_position + Vector3(-0.8, 0, -2.4), 1.0, 2.5)
			char_label(dulbers, "Dulbers Frint (Not Trustworthy)", 3.5, 1.7)
			await wait(0.4)
		"go_inside":
			await walk_to(dulbers, DOOR_OUT, 1.2, 3.0)
			dulbers.visible = false
		"enter_shop":
			await _enter_shop()
		"show_pill":
			pill.visible = true
			pill.scale = Vector3.ZERO
			create_tween().tween_property(pill, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			create_tween().tween_property(pill_light, "light_energy", 1.5, 0.5)
			char_label(pill, "Metocy (Allegedly)", 3.5, 0.35)
			ui_sfx.play()
			await wait(0.6)
		"skorn_bursts_in":
			whoosh_sfx.play()
			var ws: Dictionary = await CamFX.whip(self, DOOR_IN + Vector3(0, 1.3, 0))   # (Ebain 12/02) whip-pan hard to the entrance
			var sk := add_to_party("skorn", DOOR_IN)
			shake = 0.3
			char_label(sk, "Skorn (Former King)", 3.0)
			CamFX.track(self, ws, sk)   # follows him in, and holds for "THEY HAD KICKED ME OUT."
			await walk_to(sk, INT + Vector3(2.4, 0, 1.6), 1.5, 2.5)
		"take_it":
			await _pills_to(party.map(func(u): return u))
			pill.visible = false
			pill_light.light_energy = 0.0
		"trip_start":
			Game.set_flag("skornTripped")
			await _trip(party, true)
		"skorn_trip":
			Game.set_flag("skornTripped")
			await _pills_to([_member("skorn")])
			pill.visible = false
			pill_light.light_energy = 0.0
			await _trip([_member("skorn")], false)
		"reveal_midtocy":
			pill_card.texture = load("res://assets/items/midtocy.png")
			pill_card.pixel_size = 0.6 / 792.0
			pill_card.visible = true
			pill_model.visible = false
			pill.visible = true
			pill_light.light_color = Color(0.7, 0.3, 0.9)
			pill_light.light_energy = 1.5
			char_label(pill, "Midtocy (Off-Brand)", 3.5, 0.4, Color("#c79bff"))
			shake = 0.2
			await wait(0.6)
		"transform":
			await _transform()
		"fight_dulbers":
			await _fight_dulbers()
		"trip_end":
			await _trip_end()
		"dulbers_vanish", "dulbers_escape":
			_poof(dulbers.global_position, Color(0.6, 0.4, 0.9))
			whoosh_sfx.play()
			dulbers.visible = false
			pill.visible = false
			pill_light.light_energy = 0.0
			if n == "dulbers_escape" or n == "dulbers_vanish":
				Game.set_flag("dulbersEscaped", n == "dulbers_escape")
			await wait(0.6)
		"skorn_pockets", "give_midtocy":
			Game.set_flag("hasMidtocy")
			pill.visible = false
			pill_light.light_energy = 0.0
			ui_sfx.play()
			show_toast("Skorn pocketed: Midtocy (throwable)")
			await wait(0.5)
		"kicked_out":
			await _kicked_out()
		"show_pass_sign":
			_show_pass_sign()
		"pass_sign_pan":   # (Ebain 12/02) kicked out: hold on the shut door, then a slow deadpan pan to the sign that was right there
			_show_pass_sign(false)
			await CamFX.pan(self, DOOR_OUT + Vector3(0, 1.4, 0), Vector3(6.5, 1.3, -2.6), 1.2, 2.2)
			await wait(0.6)
			await wait(0.8)
		"xylo_lore":
			await _xylo_lore()
		"goblins_taste":
			for g in allies:
				hop(g, 0.4)
			await wait(0.6)
		"goblin_chase":
			await _goblin_chase()
		"goblins_go_home":
			Game.set_flag("goblinAllies", false)
			for g in allies:
				g.remove_meta("follow")
				g.set_meta("goal", DOOR_IN + Vector3(1.5, 0, 0))
				g.set_meta("goal_speed", 1.0)
			await wait(1.8)
			for g in allies:
				g.visible = false
		"leave":
			await _leave()
		"charis_shelf", "charis_pc":   # Asar 11/28: look at his shelf up close / use his PC (charis_inspect.gd)
			var ci := CharisInspect.new(self)
			add_child(ci)
			if n == "charis_shelf":
				await ci.shelf()
			else:
				await ci.pc(HOUSE + Vector3(-1.8, 1.15, -3.95))
			ci.queue_free()
		"pet_morgana":
			play_sound("f80_meow", -4.0)
			show_toast("Morgana purrs. (Bahgoots.)", 2.2)
			Game.achieve("bahgoots")
		_:
			if n.begins_with("f80_"):   # Charis's F80 questline (f80.gd)
				await F80.action(self, n)

func _member(id: String) -> Unit:
	for u in party:
		if u.id == id:
			return u
	return null

func _poof(p: Vector3, color := Color(0.8, 0.75, 0.7)) -> void:
	play_sound("sfx_pop", -4.0)
	var f := Fx.poof(color)
	f.position = p + Vector3(0, 0.6, 0)
	add_child(f)
	f.emitting = true
	get_tree().create_timer(1.5).timeout.connect(f.queue_free)

func _enter_shop() -> void:
	stage = "inside"
	objective("")
	play_sound("sfx_door", -4.0)
	await fade_out(0.5)
	inside = true
	var spots := [INT + Vector3(0, 0, 1.2), INT + Vector3(-2.3, 0, 1.8), INT + Vector3(2.3, 0, 1.8)]
	for i in party.size():
		party[i].global_position = spots[i]
		party[i].set_view("back")
	for i in allies.size():
		allies[i].global_position = INT + Vector3(-4.5 + i * 1.2, 0, 3.6)
	follow_enabled = false
	dulbers.global_position = COUNTER + Vector3(1.4, 0, 0.4)
	dulbers.visible = true
	focus_override = INT + Vector3(0, 0, 0.0)
	cam_target = focus_override
	zoom = 8.5
	cam_height = 0.38
	cam_look_h = 1.8
	fade_in(0.5)
	await wait(0.5)

func _pills_to(targets: Array) -> void:
	for u in targets:
		var m: Node3D
		if pill_card.visible:
			var card := Sprite3D.new()
			card.texture = pill_card.texture
			card.pixel_size = pill_card.pixel_size * 0.5
			card.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			card.shaded = false
			add_child(card)
			m = card
		else:
			m = Models.metocy(self, 0.2, 1.0)
		m.global_position = pill.global_position
		var tw := create_tween()
		tw.tween_property(m, "global_position", u.global_position + Vector3(0, 1.6, 0), 0.4)
		tw.tween_callback(m.queue_free)
		await wait(0.12)
	ui_sfx.play()
	await wait(0.5)

func _trip(who: Array, whole_room: bool) -> void:
	whoosh_sfx.pitch_scale = 0.5
	whoosh_sfx.play()
	shake = 0.4
	for u in who:
		var tex: Texture2D = load("res://assets/characters/%s_tweaking.png" % u.id)
		u.set_pose(tex, CHAR_HEIGHT[u.id])
		u.set_meta("tripping", true)
	if whole_room:
		_trip_room(true)
	if trip_overlay == null:
		trip_overlay = ColorRect.new()
		trip_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		trip_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		trip_overlay.color = Color(0.55, 0.2, 0.85, 0.0)
		hud.add_child(trip_overlay)
		hud.move_child(trip_overlay, 0)
	tripping = true
	if not whole_room:
		trip_overlay.visible = false
	await wait(0.8)
	whoosh_sfx.pitch_scale = 1.0

func _trip_end() -> void:
	tripping = false
	cam.rotation.z = 0.0
	if trip_overlay:
		trip_overlay.color.a = 0.0
	_trip_room(false)
	for u in party:
		if u.has_meta("tripping"):
			u.remove_meta("tripping")
			u.set_pose(load("res://assets/characters/%s.png" % u.id), CHAR_HEIGHT[u.id])
			for v in ["back", "side"]:
				var p := "res://assets/characters/%s_%s.png" % [u.id, v]
				if ResourceLoader.exists(p):
					u.views[v] = load(p)
	await wait(0.4)

func _transform() -> void:
	shake = 0.8
	whoosh_sfx.pitch_scale = 0.4
	whoosh_sfx.play()
	_poof(dulbers.global_position, Color(0.5, 0.15, 0.6))
	var flash := ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.7, 0.2, 1.0, 0.8)
	hud.add_child(flash)
	create_tween().tween_property(flash, "color:a", 0.0, 0.7)
	get_tree().create_timer(0.8).timeout.connect(flash.queue_free)
	dulbers.set_pose(load("res://assets/characters/dulbers_demon.png"), 2.7)
	dulbers.set_meta("tint", Color(1.1, 0.95, 1.1))
	char_label(dulbers, "Dulbers Frint (Demon Form, Still Not Trustworthy)", 4.0, 3.0, Color("#c79bff"))
	await wait(1.0)
	whoosh_sfx.pitch_scale = 1.0

func _fight_dulbers() -> void:
	# Whoever took the midtocy fights tripping (path A: everyone, path B: just Skorn)
	var all_trip := true
	for u in party:
		if not u.has_meta("tripping"):
			all_trip = false
	var mods := { "tripping": "party" if all_trip else "skorn" }
	await fight("dulbers", { "enemies": [dulbers], "mods": mods })
	Game.set_flag("dulbersDead")   # Ebain 11/24: beating him here counts as killing him (no summit ambush on this run)
	dulbers.set_pose(load("res://assets/characters/dulbers_demon.png"), 2.7)

func _kicked_out() -> void:
	Game.set_flag("dulbersEscaped")
	await fade_out(0.5)
	inside = false
	pill.visible = false
	pill_light.light_energy = 0.0
	dulbers.visible = false
	for g in allies:
		g.global_position = Vector3(rng.randf_range(-2, 2), 0, -5.0)
	place_party(Vector3(-1.5, 0, -6.0), Vector3(0, 0, 1))
	focus_override = Vector3(1.0, 0, -5.0)
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	shake = 0.3
	fade_in(0.5)
	await wait(0.6)

func _show_pass_sign(poof := true) -> void:
	# same wooden post sign as the rest (Ebain 11/24), not the old card + floating text
	pass_sign = wood_sign("sign_mart_pass", "GIANT'S PASS  →", Vector3(6.5, 1.25, -2.6), 0.0, 1.7, 0.5, true)
	if poof:
		_poof(Vector3(6.5, 0, -2.6))
	focus_override = Vector3(3.5, 0, -4.0)

func _xylo_lore() -> void:
	var xy := _member("xylo")
	char_label(xy, "Deloye Lore, Vol. ∞", 4.0, 2.4, Color("#ffd27a"))
	var runes := CPUParticles3D.new()
	runes.amount = 40
	runes.lifetime = 1.4
	runes.mesh = Fx.quad(0.12, true)
	runes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	runes.emission_sphere_radius = 1.0
	runes.direction = Vector3.UP
	runes.spread = 40.0
	runes.gravity = Vector3(0, 0.5, 0)
	runes.initial_velocity_min = 0.2
	runes.initial_velocity_max = 0.6
	runes.color_ramp = Fx.ramp([[0.0, Color(1, 0.85, 0.45, 0)], [0.3, Color(1, 0.85, 0.45, 1)], [1.0, Color(1, 0.85, 0.45, 0)]])
	runes.position = xy.global_position + Vector3(0, 1.2, 0)
	add_child(runes)
	get_tree().create_timer(6.0).timeout.connect(runes.queue_free)
	await wait(0.8)

func _goblin_chase() -> void:
	dialogue.hide_box()
	shake = 0.6
	for g in allies:
		g.remove_meta("follow")
		g.set_meta("goal", dulbers.global_position)
		g.set_meta("goal_speed", 1.6)
	await wait(0.8)
	for k in 5:
		_poof(dulbers.global_position + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-0.5, 0.5)), Color(0.75, 0.68, 0.55))
		_sfx(Util.noise_burst(90, 0.6, 1.0), -4.0).play()
		await wait(0.25)
	Game.set_flag("dulbersDead")
	dulbers.visible = false
	pill.visible = false
	pill_light.light_energy = 0.0
	await wait(0.8)
	for g in allies:
		g.remove_meta("goal")
	dialogue.show_box()

func _leave() -> void:
	if inside:
		await fade_out(0.5)
		inside = false
		for g in allies:
			if g.visible:
				g.global_position = Vector3(0, 0, -6)
		place_party(Vector3(-1.5, 0, -6.0), Vector3(0, 0, 1))
		fade_in(0.5)
	if tripping:
		await _trip_end()
	dulbers.visible = false
	pill.visible = false
	stage = "after"
	focus_override = null
	follow_enabled = true
	switch_enabled = true
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	if pass_sign == null:
		_show_pass_sign()
		focus_override = null
	objective("Head east toward the Giant's Pass.", EXIT_POS)
	Game.set_flag("martDone")
	F80.after_mart(self)   # (Ebain 12/02) Dulbers pulled you in over Charis's keys: they're by the door now

# ---------------------------------------------------------------- coming back later (Game.travel / saves)
# Dulbers is gone (escaped, beaten or vanished) in every ending, so the shop is just empty and you can walk in.
func can_resume() -> bool:
	return stage == "after" and not inside and not in_house

func free_roam() -> bool:
	return stage == "after"

func can_resume_saved() -> bool:
	return Game.flag("martDone") or Game.pending_resume.get("dev", "") == "charis_house"   # dev menu: Charis's House

func _resume(r: Dictionary) -> void:
	inside = false
	dulbers.visible = false
	pill.visible = false
	pill_light.light_energy = 0.0
	stage = "after"
	focus_override = null
	follow_enabled = true
	switch_enabled = true
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	if pass_sign == null:
		_show_pass_sign()
		focus_override = null
	objective("Head east toward the Giant's Pass.", EXIT_POS)
	await super._resume(r)
	for i in allies.size():
		allies[i].global_position = leader.global_position + Vector3(-1.2 + i * 0.8, 0, 1.6)
	if r.get("dev", "") == "charis_house":   # dev menu (Alt+F1): straight inside Charis's house, no flags changed
		await _house_in()

func back_exit() -> Dictionary:
	if stage == "after" and not inside and not in_house:
		return { "pos": Vector3(0, 0, 13.0), "r": 2.2, "scene": "res://village.tscn", "name": "Goblin Village" }
	return {}

func arrival(from: String) -> Array:
	if from == "village":
		return [Vector3(0, 0, 8.5), Vector3(0, 0, -1)]
	if from == "pass":
		return [EXIT_POS + Vector3(-5.5, 0, 0), Vector3(-1, 0, 0)]
	if from == "ruins":
		return [Vector3(-12.5, 0, RUINS_Z), Vector3(1, 0, 0)]
	return super.arrival(from)

# the empty shop: walk in and out freely once Dulbers is gone
# (Asar 11/24) indoors the star points at the way out (it used to point at the road through the wall); back
# outside it goes back to where it was. Also clear the follow trails on every teleport (see TIPS).
var _star_out := Vector3.INF
func _star_indoors(door: Vector3) -> void:
	_star_out = objective_at
	if objective_at.is_finite():
		objective(objective_lbl.text.trim_prefix("Objective: "), door)
	for u in party:
		u.trail.clear()

func _star_outdoors() -> void:
	if _star_out.is_finite() and objective_at.is_finite():
		objective(objective_lbl.text.trim_prefix("Objective: "), _star_out)
	_star_out = Vector3.INF
	for u in party:
		u.trail.clear()

func _shop_in() -> void:
	busy = true
	await fade_out(0.4)
	inside = true
	place_party(INT + Vector3(0, 0, 1.8), Vector3(0, 0, -1))
	for i in allies.size():
		allies[i].global_position = INT + Vector3(-4.5 + i * 1.2, 0, 3.6)
	focus_override = null
	zoom = 8.5
	cam_height = 0.38
	cam_look_h = 1.8
	cam_target = leader.global_position
	fade_in(0.4)
	_star_indoors(DOOR_IN)
	show_toast("Metocy Mart (Dulbers is gone) (still NO REFUNDS)", 2.0)
	busy = false

func _shop_out() -> void:
	busy = true
	await fade_out(0.4)
	inside = false
	place_party(DOOR_OUT + Vector3(0, 0, 1.6), Vector3(0, 0, 1))
	for i in allies.size():
		allies[i].global_position = DOOR_OUT + Vector3(-1.5 + i * 0.9, 0, 2.6)
	_star_outdoors()
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	cam_target = leader.global_position
	fade_in(0.4)
	busy = false

# ---------------------------------------------------------------- the Old Ruins path + Charis's house (RUINS_PLAN.md)
func _ruins_path() -> void:
	Models.patch(self, Vector3(-13.5, 0, RUINS_Z), Vector2(9.0, 3.2), "cobblestone_floor_04", 2.0, Color(0.6, 0.6, 0.66), 0.0, 0.45)
	wood_sign("sign_mart_ruins", "OLD RUINS\n(DEFINITELY NO TRAPS)", Vector3(-8.2, 1.25, RUINS_Z + 2.6), 0.5, 1.7, 0.56, true)   # DRAFT
	for k in 6:   # the path's edges: bushes and a few rocks
		var x := -11.0 - k * 1.3
		card("bush_%d" % (1 + k % 3), rng.randf_range(1.1, 1.6), Vector3(x, 0, RUINS_Z + 2.6), k % 2 == 0, true)
		card("bush_%d" % (1 + (k + 1) % 3), rng.randf_range(1.1, 1.6), Vector3(x - 0.6, 0, RUINS_Z - 2.6), k % 2 == 1, true)
	for k in 5:
		card("tree_%d" % (1 + k % 4), rng.randf_range(7.0, 9.0), Vector3(-18.5 + rng.randf_range(-1, 1), 0, RUINS_Z - 4.0 + k * 2.0), k % 2 == 0, true)

# ---------------------------------------------------------------- the trail to the Giant's Pass (Ebain 11/29)
# The east road used to end at x 14, right at the mouth of Charis's driveway. Now it runs on ~26 m east through a
# lantern-lit wood: a winding dirt trail (TRAIL, painted by path_pts), mossy rocks and ferns on its edges, a fence on
# the outer bend, a bench by a stump, fireflies, and a timber gate at the end with the Pass's lava glowing behind it.
func _trail_z(x: float) -> float:
	for i in TRAIL.size() - 1:
		var a: Vector2 = TRAIL[i]
		var b: Vector2 = TRAIL[i + 1]
		if x <= b.x:
			var t := clampf((x - a.x) / maxf(0.01, b.x - a.x), 0.0, 1.0)
			return lerpf(a.y, b.y, smoothstep(0.0, 1.0, t))
	return TRAIL[TRAIL.size() - 1].y

func _pass_trail() -> void:
	var trng := RandomNumberGenerator.new()
	trng.seed = 8044   # same trail every time
	var post := Models.mat("weathered_planks", 1.0, Color(0.6, 0.5, 0.42))
	var warm := Color(1.0, 0.7, 0.4)
	# --- lantern posts, alternating sides of the trail
	var lamp_x := [21.5, 26.0, 30.5, 35.0, 39.5]
	for i in lamp_x.size():
		var x: float = lamp_x[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(x, 0, _trail_z(x) + side * 2.1)
		Models.block(self, p + Vector3(0, 1.1, 0), Vector3(0.16, 2.2, 0.16), post, 0.0, true)
		Models.block(self, p + Vector3(0, 2.15, -side * 0.25), Vector3(0.1, 0.1, 0.6), post)
		Models.place(self, "wooden_lantern_01", p + Vector3(0, 1.65, -side * 0.5), 0.0, 0.9)
		var l := OmniLight3D.new()
		l.light_color = warm
		l.light_energy = 1.9
		l.omni_range = 7.5
		l.position = p + Vector3(0, 1.9, -side * 0.5)
		add_child(l)
		add_glow(l.position, warm, 4.0, func(): return 0.8)
	# --- the edges: little stones lining both sides, ferns, bushes and mossy rocks a step further out
	for k in 34:
		var x := 19.0 + k * 0.75
		for side in [-1.0, 1.0]:
			if trng.randf() < 0.35:
				continue
			var z: float = _trail_z(x) + side * trng.randf_range(1.35, 1.6)
			Models.place(self, "rock_07" if trng.randf() < 0.5 else "rock_09", Vector3(x, 0, z), trng.randf() * TAU, trng.randf_range(0.04, 0.07), false, Color(0.62, 0.62, 0.68))
	for k in 18:
		var x := 19.5 + k * 1.4 + trng.randf_range(-0.4, 0.4)
		var side := -1.0 if k % 2 == 0 else 1.0
		var z: float = _trail_z(x) + side * trng.randf_range(2.6, 3.6)
		var r := trng.randf()
		if r < 0.4:
			Models.place(self, "fern_02", Vector3(x, 0, z), trng.randf() * TAU, trng.randf_range(0.9, 1.3))
		elif r < 0.75:
			card("bush_%d" % (trng.randi() % 3 + 1), trng.randf_range(1.1, 1.8), Vector3(x, 0, z), trng.randf() < 0.5, true)
		else:
			Models.place(self, "rock_moss_set_01" if trng.randf() < 0.5 else "rock_moss_set_02", Vector3(x, 0, z), trng.randf() * TAU, trng.randf_range(0.7, 1.0))
	for k in 8:   # flowers (iceplant) in clumps along the inside of the bends
		var x := 22.0 + k * 2.6
		Models.place(self, "crystalline_iceplant", Vector3(x, 0, _trail_z(x) + (2.0 if k % 2 == 0 else -2.0) * 1.15), trng.randf() * TAU, trng.randf_range(1.0, 1.5))
	# --- the wood: tall trees past the walls on both sides, a few closer in, boulders between them
	# (tall trees only on the far side: the camera looks from the south, so trees on the near side hide the trail)
	for k in 20:
		var x := 20.5 + k * 1.35 + trng.randf_range(-0.5, 0.5)
		card("tree_%d" % (trng.randi() % 4 + 1), trng.randf_range(7.0, 10.0), Vector3(x, 0, -trng.randf_range(TRAIL_HALF + 0.3, TRAIL_HALF + 4.5)), trng.randf() < 0.5, true)
	for k in 6:
		var x := 22.0 + k * 3.9 + trng.randf_range(-0.8, 0.8)
		card("tree_%d" % (trng.randi() % 4 + 1), trng.randf_range(6.0, 8.0), Vector3(x, 0, _trail_z(x) - trng.randf_range(4.0, 5.0)), trng.randf() < 0.5, true, 0.45)
	for k in 12:   # the near side: low bushes along the wall
		var x := 20.5 + k * 2.2 + trng.randf_range(-0.5, 0.5)
		card("bush_%d" % (trng.randi() % 3 + 1), trng.randf_range(1.0, 1.6), Vector3(x, 0, TRAIL_HALF - trng.randf_range(0.3, 1.2)), trng.randf() < 0.5, true)
	for k in 6:
		var x := 23.0 + k * 3.8
		var side := -1.0 if k % 2 == 0 else 1.0
		Models.place(self, "namaqualand_boulder_05" if k % 2 == 0 else "namaqualand_boulder_03", Vector3(x, 0, side * trng.randf_range(4.8, 5.6)), trng.randf() * TAU, trng.randf_range(1.0, 1.5) if side < 0 else trng.randf_range(0.6, 0.9), true, Color(0.6, 0.62, 0.7))
	# --- a split-rail fence on the outer edge of the first bend (z +)
	var fence := Models.mat("weathered_planks", 1.0, Color(0.5, 0.42, 0.36))
	var fx := 22.5
	while fx < 29.5:
		var z0 := _trail_z(fx) + 2.4
		var z1 := _trail_z(fx + 1.4) + 2.4
		Models.block(self, Vector3(fx, 0.5, z0), Vector3(0.12, 1.0, 0.12), fence)
		var mid := Vector3(fx + 0.7, 0, (z0 + z1) / 2.0)
		var yaw := atan2(1.4, z1 - z0)
		for h in [0.45, 0.85]:
			Models.block(self, mid + Vector3(0, h, 0), Vector3(0.06, 0.07, Vector2(1.4, z1 - z0).length() + 0.1), fence, yaw)
		fx += 1.4
	# --- a rest stop on the second bend: a bench, a stump and its own lantern on the ground
	var bench_p := Vector3(33.0, 0, _trail_z(33.0) - 3.1)
	Models.place(self, "painted_wooden_bench", bench_p, PI, 1.0, true, Color(0.7, 0.6, 0.5))
	Models.place(self, "tree_stump_01", bench_p + Vector3(1.5, 0, -0.2), 0.7, 1.0, true)
	Models.place(self, "Lantern_01", bench_p + Vector3(1.5, 0.55, -0.2), 0.0, 0.8)
	var bl := OmniLight3D.new()
	bl.light_color = warm
	bl.light_energy = 0.8
	bl.omni_range = 3.5
	bl.position = bench_p + Vector3(1.5, 0.9, -0.2)
	add_child(bl)
	add_glow(bl.position, warm, 2.5, func(): return 0.7)
	wood_sign("sign_trail_nap", "GIANT'S PASS  →\n(HE'S NAPPING. KEEP IT DOWN.)", Vector3(37.5, 1.25, _trail_z(37.5) + 2.6), -0.3, 1.9, 0.62, true)   # DRAFT
	# --- the gate at the end: two timber posts, a beam, lanterns, cliffs either side, the Pass's lava glowing behind
	var gx := EXIT_POS.x + 1.2
	var dark := Models.mat("dark_wooden_planks", 0.8, Color(0.45, 0.34, 0.28))
	for side in [-1.0, 1.0]:
		Models.block(self, Vector3(gx, 1.6, side * 1.9), Vector3(0.32, 3.2, 0.32), dark, 0.0, true)
		Models.place(self, "wooden_lantern_01", Vector3(gx - 0.3, 2.3, side * 1.9), 0.0, 0.9)
		var gl := OmniLight3D.new()
		gl.light_color = warm
		gl.light_energy = 1.2
		gl.omni_range = 5.0
		gl.position = Vector3(gx - 0.4, 2.5, side * 1.9)
		add_child(gl)
	Models.block(self, Vector3(gx, 3.3, 0), Vector3(0.36, 0.34, 4.6), dark)
	wood_sign("sign_trail_gate", "GIANT'S PASS", Vector3(gx - 0.1, 2.75, 2.25), 0.0, 1.8, 0.5)   # on the front post, facing the camera
	# the ridge past the gate: big boulders stacked into cliffs on both sides, a gap in the middle the trail goes through,
	# trees on top and behind, so the world doesn't just end at the gate
	for k in 9:
		var z := 3.2 + k * 1.6
		for side in [-1.0, 1.0]:
			var near: bool = side > 0.0   # the camera's side: lower and further back so the gate stays in view
			var bz: float = side * (z + (2.5 if near else 0.0) + trng.randf_range(-0.3, 0.3))
			var bx: float = gx + (5.5 if near else 3.0) + trng.randf_range(-0.6, 1.2) + k * 0.35
			var bs: float = (trng.randf_range(1.6, 2.2) if near else trng.randf_range(2.6, 3.6)) + k * 0.25
			Models.place(self, "namaqualand_boulder_05" if (k + int(side)) % 2 == 0 else "namaqualand_boulder_03", Vector3(bx, -0.3, bz), trng.randf() * TAU, bs, false, Color(0.42, 0.38, 0.4))
	for k in 14:
		var side := -1.0 if k % 2 == 0 else 1.0
		card("tree_%d" % (trng.randi() % 4 + 1), trng.randf_range(8.0, 11.0), Vector3(gx + trng.randf_range(6.0, 12.0), 0, side * trng.randf_range(4.0, 16.0)), trng.randf() < 0.5, false)
	var lava := OmniLight3D.new()   # the Pass is lava: an orange glow over the hill past the gate
	lava.light_color = Color(1.0, 0.42, 0.15)
	lava.light_energy = 2.2
	lava.omni_range = 11.0
	lava.position = Vector3(gx + 5.0, 3.0, 0)
	add_child(lava)
	add_glow(Vector3(gx + 3.0, 1.5, 0), Color(1.0, 0.45, 0.2), 6.0, func(): return 0.55 + 0.1 * sin(t * 1.3))
	if Game.ambient_fx:
		var em := CPUParticles3D.new()   # embers drifting up past the gate
		em.amount = 22
		em.lifetime = 4.0
		em.mesh = Fx.quad(0.05, true)
		em.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		em.emission_box_extents = Vector3(1.5, 0.2, 3.5)
		em.position = Vector3(gx + 2.5, 0.5, 0)
		em.gravity = Vector3(-0.1, 0.35, 0)
		em.direction = Vector3.UP
		em.spread = 25.0
		em.initial_velocity_min = 0.3
		em.initial_velocity_max = 0.8
		em.color_ramp = Fx.ramp([[0.0, Color(1, 0.75, 0.3, 0)], [0.15, Color(1, 0.8, 0.4, 1)], [1.0, Color(1, 0.35, 0.1, 0)]])
		add_child(em)
		var ff := CPUParticles3D.new()   # fireflies over the trail
		ff.amount = 40
		ff.lifetime = 7.0
		ff.mesh = Fx.quad(0.07, true)
		ff.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		ff.emission_box_extents = Vector3(12.0, 1.0, 5.0)
		ff.position = Vector3(31.0, 1.3, 0)
		ff.gravity = Vector3.ZERO
		ff.direction = Vector3.UP
		ff.spread = 180.0
		ff.initial_velocity_min = 0.08
		ff.initial_velocity_max = 0.3
		var fc := Color(0.85, 1.0, 0.45)
		ff.color_ramp = Fx.ramp([[0.0, Color(fc, 0)], [0.2, fc], [0.35, Color(fc, 0.2)], [0.5, fc], [0.8, Color(fc, 0.9)], [1.0, Color(fc, 0)]])
		add_child(ff)

func _charis_house() -> void:
	# a door + sign on the front of the house right of the Mart (mart.gd _house at 9.5, -17)
	var rot := -0.1
	Models.block(self, HOUSE_DOOR + Vector3(0, 1.0, 0), Vector3(1.1, 2.0, 0.1), Models.mat("dark_wooden_planks", 0.8, Color(0.5, 0.38, 0.3)), rot)
	# (no sign over her door: Ebain 11/24)
	var porch := OmniLight3D.new()
	porch.light_color = Color(1.0, 0.72, 0.42)
	porch.light_energy = 1.2
	porch.omni_range = 4.0
	porch.position = HOUSE_DOOR + Vector3(0.9, 2.3, 0.6)
	add_child(porch)
	add_glow(HOUSE_DOOR + Vector3(0, 1, 0.8), Color(1.0, 0.75, 0.45), 4.0, func(): return 0.7)
	Models.patch(self, Vector3(7.5, 0, -12.8), Vector2(4.2, 3.0), "cobblestone_floor_04", 1.6, Color(0.6, 0.6, 0.66), 0.0, 0.3)
	# the inside: a cozy room off to the side (bed, table, shelves, rug, fireplace, plants)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14, 1, 12)
	cs.shape = bs
	cs.position = HOUSE + Vector3(0, -0.5, 0)
	floor_body.add_child(cs)
	add_child(floor_body)
	var pm := PlaneMesh.new()
	pm.size = Vector2(14, 30)
	Util.add_mesh(self, pm, Models.mat("old_wooden_floor_01", 2.0, Color(0.72, 0.62, 0.55)), HOUSE + Vector3(0, 0.001, 9))
	var wall := Models.mat("clay_plaster", 2.0, Color(0.78, 0.7, 0.62))
	var beam := Models.mat("dark_wood", 1.0, Color(0.5, 0.4, 0.32))
	Models.block(self, HOUSE + Vector3(0, 3.0, -4.5), Vector3(12, 6, 0.3), wall)
	for x in [-6.0, 6.0]:   # (11/30, 360 camera) side walls just the room's depth; walls in the camera's way fade
		Models.block(self, HOUSE + Vector3(x, 3.0, 0.25), Vector3(0.3, 6, 9.8), wall)
	for x in [-3.6, 3.6]:   # the front wall either side of the door (x -1.2..1.2)
		Models.block(self, HOUSE + Vector3(x, 3.0, 5.0), Vector3(4.8, 6, 0.3), wall)
	Models.block(self, HOUSE + Vector3(0, 4.6, 5.0), Vector3(2.4, 2.8, 0.3), wall)
	Models.block(self, HOUSE + Vector3(0, 1.6, 5.08), Vector3(2.4, 3.2, 0.1), Util.mat(Color(0.05, 0.035, 0.03)))   # the doorway
	for z in [-3.0, 0.0]:
		Models.block(self, HOUSE + Vector3(0, 4.6, z), Vector3(12, 0.25, 0.25), beam)
	var dark := Util.mat(Color(0.08, 0.055, 0.045))
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var shell := PlaneMesh.new()
	shell.size = Vector2(40, 20)
	Util.add_mesh(self, shell, dark, HOUSE + Vector3(0, 6, -4.7), Vector3(PI / 2.0, 0, 0))
	var lid := PlaneMesh.new()
	lid.size = Vector2(40, 34)
	Util.add_mesh(self, lid, dark, HOUSE + Vector3(0, 6.5, 7), Vector3(PI, 0, 0))
	_walls(HOUSE, 5.6, -4.2, 4.6, false)
	interior_shell(HOUSE)   # (11/30) dark all round: the camera turns 360 now
	Models.block(self, HOUSE + Vector3(-1.5, 0.01, 0.6), Vector3(4.2, 0.02, 2.8), Models.mat("quatrefoil_jacquard_fabric", 1.0, Color(0.85, 0.6, 0.65)))   # rug
	Models.place(self, "GothicBed_01", HOUSE + Vector3(3.8, 0, -2.8), 0.0, 1.0, true, Color(0.9, 0.8, 0.85))
	Models.place(self, "round_wooden_table_01", HOUSE + Vector3(-2.0, 0, 0.4), 0.0, 1.0, true)
	Models.place(self, "painted_wooden_chair_01", HOUSE + Vector3(-3.1, 0, 0.6), PI / 2.0, 1.0, false, Color(0.55, 0.42, 0.35))
	Models.place(self, "painted_wooden_chair_01", HOUSE + Vector3(-0.9, 0, 0.2), -PI / 2.0, 1.0, false, Color(0.55, 0.42, 0.35))
	# (the empty bookshelf that stood here is now Charis's collector shelf: CharisProps, Asar 11/25)
	Models.place(self, "planter_pot_clay", HOUSE + Vector3(5.3, 0, 2.6), 0.0, 1.2)
	Models.place(self, "planter_pot_clay", HOUSE + Vector3(-5.3, 0, 2.8), 0.0, 1.0)
	Models.place(self, "wooden_lantern_01", HOUSE + Vector3(-2.0, 0.78, 0.4), 0.0, 0.7)
	Models.place(self, "stone_fire_pit", HOUSE + Vector3(1.2, 0, -3.4), 0.0, 1.0)
	var fire := Fx.flames(0.6)
	fire.position = HOUSE + Vector3(1.2, 0.25, -3.4)
	add_child(fire)
	for lp in [HOUSE + Vector3(1.2, 1.2, -3.0), HOUSE + Vector3(-2.0, 2.2, 0.6)]:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.68, 0.4)
		l.light_energy = 1.5
		l.omni_range = 7.0
		l.position = lp
		add_child(l)
	add_glow(HOUSE + Vector3(0, 1, -1), Color(1.0, 0.72, 0.45), 9.0, func(): return 0.75, true)
	_gaming_setup(HOUSE + Vector3(-1.8, 0, -3.75))
	CharisProps.build_outside(self)   # Asar 11/25: driveway + his car, his cat, the collector shelf (charis_props.gd)
	CharisProps.build_inside(self, HOUSE)
	charis = spawn_npc("charis", "Charis", "charis", 1.75, HOUSE + Vector3(1.8, 0, -1.2))
	var tag := Label3D.new()
	tag.text = "Charis"   # her art is in (Ebain 11/24)
	tag.font_size = 30
	tag.pixel_size = 0.0065
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#ffcf9a")
	tag.position = Vector3(0, 2.0, 0)
	charis.add_child(tag)
	F80.place_charis(self)   # by his car while it's broken, at Rat Hawk after (f80.gd)

# Charis's gaming setup (Ebain 11/24): desk, two glowing monitors, RGB tower + keyboard, gaming chair. Built from
# boxes so it costs nothing; the screens and RGB are emissive so they glow in the dark room.
func _gaming_setup(c: Vector3) -> void:
	var wood := Models.mat("dark_wood", 1.0, Color(0.32, 0.26, 0.24))
	var black := Util.mat(Color(0.06, 0.06, 0.07))
	Models.block(self, c + Vector3(0, 0.76, 0), Vector3(2.2, 0.06, 0.8), wood)                  # desk top
	for x in [-1.0, 1.0]:
		Models.block(self, c + Vector3(x, 0.37, 0), Vector3(0.06, 0.74, 0.74), black)          # legs
	Util.static_box(self, c + Vector3(0, 0.4, 0), Vector3(2.2, 0.8, 0.8))
	var screens := [[-0.5, 0.12, Color(0.35, 0.6, 1.0)], [0.5, -0.12, Color(0.75, 0.4, 1.0)]]
	for sc in screens:
		var mon := Node3D.new()
		add_child(mon)
		mon.global_position = c + Vector3(sc[0], 0.79, -0.18)
		mon.rotation.y = sc[1]
		var frame := MeshInstance3D.new()
		var fm := BoxMesh.new(); fm.size = Vector3(0.92, 0.54, 0.04)
		frame.mesh = fm; frame.material_override = black; frame.position = Vector3(0, 0.42, 0)
		mon.add_child(frame)
		var glass := MeshInstance3D.new()
		var gm := QuadMesh.new(); gm.size = Vector2(0.86, 0.48)
		glass.mesh = gm
		var em := StandardMaterial3D.new()
		em.albedo_color = sc[2]
		em.emission_enabled = true
		em.emission = sc[2]
		em.emission_energy_multiplier = 1.6
		glass.material_override = em
		glass.position = Vector3(0, 0.42, 0.021)
		mon.add_child(glass)
		var stand := MeshInstance3D.new()
		var sm := BoxMesh.new(); sm.size = Vector3(0.06, 0.16, 0.06)
		stand.mesh = sm; stand.material_override = black; stand.position = Vector3(0, 0.08, 0)
		mon.add_child(stand)
	# keyboard (RGB strip) + mouse
	Models.block(self, c + Vector3(-0.1, 0.80, 0.18), Vector3(0.7, 0.03, 0.22), black)
	var rgb := StandardMaterial3D.new()
	rgb.albedo_color = Color(1.0, 0.3, 0.8)
	rgb.emission_enabled = true
	rgb.emission = Color(1.0, 0.3, 0.8)
	rgb.emission_energy_multiplier = 2.0
	Models.block(self, c + Vector3(-0.1, 0.816, 0.18), Vector3(0.66, 0.005, 0.18), rgb)
	Models.block(self, c + Vector3(0.45, 0.80, 0.2), Vector3(0.08, 0.03, 0.12), black)
	# tower with a glowing side panel, next to the desk
	Models.block(self, c + Vector3(1.4, 0.45, -0.05), Vector3(0.28, 0.9, 0.6), black)
	var glow := rgb.duplicate() as StandardMaterial3D
	glow.albedo_color = Color(0.3, 0.9, 1.0)
	glow.emission = Color(0.3, 0.9, 1.0)
	Models.block(self, c + Vector3(1.255, 0.45, -0.05), Vector3(0.01, 0.75, 0.5), glow)
	Util.static_box(self, c + Vector3(1.4, 0.45, -0.05), Vector3(0.3, 0.9, 0.6))
	# gaming chair (pink, Charis's colors) pulled out a bit
	var seat := Util.mat(Color(0.75, 0.3, 0.55))
	var ch := c + Vector3(-0.2, 0, 0.95)
	Models.block(self, ch + Vector3(0, 0.25, 0), Vector3(0.1, 0.5, 0.1), black)
	Models.block(self, ch + Vector3(0, 0.03, 0), Vector3(0.6, 0.05, 0.6), black)
	Models.block(self, ch + Vector3(0, 0.52, 0), Vector3(0.6, 0.12, 0.58), seat)
	Models.block(self, ch + Vector3(0, 0.98, 0.27), Vector3(0.56, 0.86, 0.1), seat)
	Models.block(self, ch + Vector3(0, 1.3, 0.25), Vector3(0.3, 0.14, 0.08), black)
	# the screens light the wall
	var l := OmniLight3D.new()
	l.light_color = Color(0.55, 0.5, 1.0)
	l.light_energy = 0.9
	l.omni_range = 3.5
	l.position = c + Vector3(0, 1.3, 0.5)
	add_child(l)

func _house_in() -> void:
	busy = true
	await fade_out(0.4)
	in_house = true
	place_party(HOUSE + Vector3(0, 0, 2.6), Vector3(0, 0, -1))
	for i in allies.size():
		allies[i].global_position = HOUSE + Vector3(-4.0 + i * 1.0, 0, 3.4)
	zoom = 8.5
	cam_height = 0.38
	cam_look_h = 1.8
	cam_target = leader.global_position
	fade_in(0.4)
	_star_indoors(HOUSE + Vector3(0, 0, 3.6))
	show_toast("Charis's House", 1.6)
	busy = false

func _house_out() -> void:
	busy = true
	await fade_out(0.4)
	in_house = false
	place_party(HOUSE_DOOR + Vector3(-1.2, 0, 2.6), Vector3(0, 0, -1))   # followers land on the street side, not in the wall
	for i in allies.size():
		allies[i].global_position = HOUSE_DOOR + Vector3(-2.0 + i * 0.8, 0, 2.4)
	_star_outdoors()
	zoom = 11.0
	cam_height = 0.3
	cam_look_h = 2.6
	cam_target = leader.global_position
	fade_in(0.4)
	busy = false

# ---------------------------------------------------------------- automated screenshots (MART_CHOICE=0..4)
func _shot_tour() -> void:
	for f in OS.get_environment("MART_FLAGS").split(",", false):   # (12/02) e.g. MART_FLAGS=skornKing
		Game.set_flag(f)
	if OS.get_environment("MART_TOUR") == "f80":   # just the questline: skip straight to free roam after the Mart scene
		fade.color.a = 0.0
		busy = false
		if OS.get_environment("F80_BEFORE") == "":   # F80_BEFORE=1: do the questline before the Mart scene
			Game.set_flag("martDone")
		if OS.get_environment("DULBERS_DEAD") != "":
			Game.set_flag("dulbersDead")
		await _resume({ "pos": Vector3(0, 0, 6), "from": "", "leader": "xylo" })
		if OS.get_environment("F80_BEFORE") != "":
			stage = "arrived"
		await _f80_tour()
		get_tree().quit()
		return
	if OS.get_environment("MART_TOUR") == "charis":   # Asar 11/28: the shelf + PC close-ups in Charis's house
		fade.color.a = 0.0
		busy = false
		Game.set_flag("martDone")
		Game.set_flag("f80Started")
		await _resume({ "pos": Vector3(0, 0, 6), "from": "", "leader": "xylo" })
		await _house_in()
		await wait(0.5)
		var ids: Array = current_interactables().map(func(i): return i["id"])
		print("CHARIS TOUR ids=", ids)
		var ci := CharisInspect.new(self)
		add_child(ci)
		await ci.shelf()
		print("CHARIS TOUR shelf items=", ci._items.size(), " busy_after=", busy)
		ci.queue_free()
		ci = CharisInspect.new(self)
		add_child(ci)
		await ci.pc(HOUSE + Vector3(-1.8, 1.15, -3.95))
		ci.queue_free()
		print("CHARIS TOUR: ALL OK" if not busy else "CHARIS TOUR: stuck busy")
		get_tree().quit()
		return
	var choice := int(OS.get_environment("MART_CHOICE")) if OS.get_environment("MART_CHOICE") != "" else 0
	if choice == 4:
		Game.set_flag("goblinAllies")
	var tag := "abcde"[choice]
	fade.color.a = 0.0
	busy = false
	await wait(1.5)
	await shot("m_01_street")
	place_party(Vector3(0, 0, 3.0), Vector3(0, 0, -1))
	await wait(0.6)
	place_party(Vector3(0, 0, 1.0), Vector3(0, 0, -1))
	await wait(1.4)
	await advance(2)
	await wait(1.5)
	if dulbers.visible:
		print("MART TOUR BUG dulbers out before the door")
	# Charis's house before the Mart scene (Ebain 11/24)
	place_party(HOUSE_DOOR + Vector3(-0.6, 0, 1.8), Vector3(0, 0, -1))
	await wait(0.8)
	var hd0: Array = current_interactables().filter(func(i): return i["id"] == "house_door")
	print("MART TOUR house door before mart: ", not hd0.is_empty())
	if not hd0.is_empty():   # (Charis's questline 11/28) locked: "Somebody's gooning in there."
		start(hd0[0])
		await advance(1, 0.6)
		await wait(0.6)
		print("MART TOUR before-mart door locked: in_house=", in_house)
	place_party(DOOR_OUT + Vector3(0, 0, 1.5), Vector3(0, 0, -1))
	await wait(1.0)
	start(current_interactables().filter(func(i): return i["id"] == "door")[0])
	await wait(2.5)
	await shot("m_02_dulbers")
	for k in 25:   # Dulbers' lines, then the shop, up to the choice
		if not dialogue._choices.is_empty():
			break
		await advance(1, 0.6)
	await shot("m_03_inside")
	await wait(1.0)
	await shot("m_04_choice")
	var opts: Array = dialogue._choices
	dialogue._picked.emit(min(choice, opts.size() - 1))
	await wait(1.0)
	for k in 26:
		await advance(1, 0.7)
		if k == 6:
			await shot("m_05_%s_mid" % tag)
		if not dialogue.panel.visible and dialogue.active:
			await wait(5.0)
			await shot("m_06_%s_action" % tag)
		if k == 12:
			await shot("m_07_%s_late" % tag)
	await wait(2.0)
	await shot("m_08_%s_after" % tag)
	place_party(EXIT_POS + Vector3(-2.5, 0, 0), Vector3(1, 0, 0))
	await wait(2.5)
	await shot("m_09_%s_end" % tag)
	# Charis's house (RUINS_PLAN.md): knock, talk, leave
	if stage != "after":   # the tour's own steps don't always reach free roam: finish the scene first
		busy = false
		await _leave()
	# Charis's house after the Mart scene: still locked until his questline starts (the questline itself: MART_TOUR=f80)
	if stage != "after" and stage != "arrived":
		busy = false
		await _leave()
	await wait(1.0)
	var hd: Array = current_interactables().filter(func(i): return i["id"] == "house_door")
	var car_it: Array = current_interactables().filter(func(i): return i["id"] == "f80_car")
	print("MART TOUR after: house door locked=", not hd.is_empty() and hd[0]["steps"] == F80.FS.DOOR_LOCKED, " f80 car=", not car_it.is_empty())
	await _shop_in()   # the shop room by its door, facing out (the side walls used to stop short)
	place_party(INT + Vector3(0, 0, 4.9), Vector3(0, 0, 1))
	await wait(1.2)
	await shot("m_11_shop_by_door")
	get_tree().quit()

# ---- Charis's F80 questline tour (MART_TOUR=f80, DULBERS_DEAD=1 for the other keys ending). Prints "F80 TOUR: ALL OK".
func _tour_it(id: String) -> Dictionary:
	var l: Array = current_interactables().filter(func(i): return i["id"] == id)
	if l.is_empty():
		print("F80 TOUR BUG: no interactable ", id, " (stage=", stage, " in_house=", in_house, ")")
		return {}
	return l[0]

# Press E on `id`, then click through: each choice/hub takes the next index from `picks` (-1 = last option).
func _tour_talk(id: String, picks: Array) -> void:
	var it := _tour_it(id)
	if it.is_empty():
		return
	start(it)
	var guard := 0
	await wait(0.3)
	while (busy or dialogue.active) and guard < 400:
		guard += 1
		await wait(0.25)
		if not dialogue._choices.is_empty():
			var k: int = picks.pop_front() if not picks.is_empty() else 0
			if k < 0:
				k = dialogue._choices.size() - 1
			dialogue._picked.emit(k)
		elif dialogue.active:
			dialogue._next.emit()
	if guard >= 400:
		print("F80 TOUR BUG: stuck talking to ", id)

# Click through whatever dialogue is running (or starts) until it's over; choices take the next index from `picks`.
func _tour_click(picks: Array) -> void:
	var guard := 0
	while (busy or dialogue.active) and guard < 900:
		guard += 1
		await wait(0.25)
		if not dialogue._choices.is_empty():
			var k: int = picks.pop_front() if not picks.is_empty() else 0
			if k < 0:
				k = dialogue._choices.size() - 1
			dialogue._picked.emit(mini(k, dialogue._choices.size() - 1))
		elif dialogue.active:
			dialogue._next.emit()
	if guard >= 900:
		print("F80 TOUR BUG: stuck in a dialogue")

# Walk to `to` for real (move_and_collide, walls count) and return the id E would use when you stop.
func _tour_walk(to: Vector3) -> String:
	leader.frozen = true
	for u in party:
		if u != leader:
			leader.add_collision_exception_with(u)
	for k in 80:
		var d := to - leader.global_position
		d.y = 0
		if d.length() < 0.5:
			break
		var c := leader.move_and_collide(d.normalized() * minf(0.35, d.length()))
		if c:   # slide along walls like real walking
			leader.move_and_collide(c.get_remainder().slide(c.get_normal()))
		await wait(0.03)
	for u in party:
		if u != leader:
			leader.remove_collision_exception_with(u)
	leader.frozen = false
	await wait(0.2)
	var n := _nearest_interactable()
	return n.get("id", "")

func _f80_tour() -> void:
	var ok := true
	if stage != "after" and stage != "arrived":
		busy = false
		await _leave()
	follow_enabled = true
	# the door is locked before you meet Charis
	place_party(HOUSE_DOOR + Vector3(-0.6, 0, 1.8), Vector3(0, 0, -1))
	await wait(0.6)
	await _tour_talk("house_door", [])
	ok = ok and not in_house
	# walk up from the street (no teleport): Lykor's bubble, and E has to land on the car
	place_party(Vector3(3, 0, -3), Vector3(0, 0, -1))
	await wait(0.6)
	var walk_id := await _tour_walk(F80.CAR_POS)
	print("F80 TOUR walked up to the car: E = ", walk_id, " at ", leader.global_position.snapped(Vector3.ONE * 0.1))
	ok = ok and walk_id == "f80_car"
	await wait(0.6)
	await shot("f80_01_walk_up")
	# E on the car: Charis barges out → hub: Stage 2?, What's wrong → We got you
	await _tour_talk("f80_car", [1, 3, 0])
	print("F80 TOUR met=", Game.flag("f80Met"), " started=", Game.flag("f80Started"), " quest=", Game.quest_state(F80.QUEST))
	ok = ok and Game.flag("f80Started") and charis.visible
	await shot("f80_02_charis_out")
	print("F80 TOUR tracker:\n     ", F80.tracker())
	# the parts: product (Haggle's), tool (troll chest)
	Game.add_gold(40)
	F80.got_part(self, "f80Product", "Product that actually works")
	var cid := await _tour_walk(F80.CHARIS_SPOT)
	print("F80 TOUR walked up to Charis: E = ", cid, " leader=", leader.global_position.snapped(Vector3.ONE * 0.1), " charis=", charis.global_position.snapped(Vector3.ONE * 0.1), " vis=", charis.visible, " ids=", current_interactables().map(func(i): return i["id"]))
	ok = ok and cid == "f80_charis"
	await _tour_talk("f80_charis", [-1])   # only the product: "Great. Now it's just a shiny lawn ornament." → Leave
	F80.got_part(self, "f80Tool", "Crank locking tool")
	await _tour_talk("f80_charis", [])     # both: go grab the crank hub
	# the house: shelf gag + the crank hub
	place_party(HOUSE_DOOR + Vector3(-0.6, 0, 1.8), Vector3(0, 0, -1))
	await wait(0.4)
	await _tour_talk("house_door", [])
	ok = ok and in_house
	place_party(Vector3(340, 0, 2.5), Vector3(0, 0, -1))   # just inside the door
	await wait(0.5)
	var sid := await _tour_walk(F80.SHELF)
	print("F80 TOUR walked to the shelf: E = ", sid)
	ok = ok and sid == "f80_shelf"
	await _tour_talk("f80_shelf", [])
	await shot("f80_03_dont_touch_that")
	var hid := await _tour_walk(F80.TABLE)
	print("F80 TOUR walked to the table: E = ", hid)
	ok = ok and hid == "f80_hub"
	await _tour_talk("f80_hub", [])
	ok = ok and Game.flag("f80Hub")
	await _tour_talk("house_exit", [])
	# (Ebain 12/02) keys first: hand in the parts without the keys → just the "Get the keys first!" prompt
	place_party(F80.CHARIS_SPOT + Vector3(-1.2, 0, 1.4), Vector3(0, 0, -1))
	await wait(0.4)
	await _tour_talk("f80_charis", [])
	print("F80 TOUR no keys yet: fixed=", Game.flag("f80Fixed"), " hunt=", has_meta("f80_hunt"), " toast=", toast.text)
	ok = ok and not Game.flag("f80Fixed") and has_meta("f80_hunt") and toast.text == F80.FS.KEYS_FIRST["line"]
	await shot("f80_04_keys_first")
	# follow Morgana: stay close to him until he stops at the end
	var hunt: Node = get_meta("f80_hunt") if has_meta("f80_hunt") else null
	var guard := 0
	while hunt and is_instance_valid(hunt) and not hunt.waiting_keys and guard < 240:
		guard += 1
		var cat: Node3D = get_meta("f80_cat")
		leader.global_position = cat.global_position + Vector3(1.5, 0, 1.5)
		await wait(0.25)
	print("F80 TOUR hunt end: waiting=", hunt.waiting_keys if hunt else null, " dulbers=", hunt.dulbers_mode if hunt else null)
	await shot("f80_05_keys")
	if hunt and hunt.dulbers_mode:   # (12/02) before the Mart scene: Dulbers pops out on his own and pulls you in
		Game.dev_autowin = true
		var picks := [0] + ([int(OS.get_environment("MART_CHOICE"))] if OS.get_environment("MART_CHOICE") != "" else [])
		var g2 := 0
		while not dialogue.active and g2 < 40:
			g2 += 1
			await wait(0.25)
		print("F80 TOUR Dulbers popped out on his own: ", dialogue.active, " met=", Game.flag("dulbersMet"))
		ok = ok and dialogue.active and Game.flag("dulbersMet")
		await _tour_click(picks)
		print("F80 TOUR after the Mart scene: martDone=", Game.flag("martDone"), " keysMart=", Game.flag("f80KeysMart"), " inside=", inside)
		ok = ok and Game.flag("martDone") and Game.flag("f80KeysMart") and not inside
		await shot("f80_05b_keys_door")
		var kd := await _tour_walk(F80.KEYS_DOOR_SPOT + Vector3(0.3, 0, 1.2))
		print("F80 TOUR walked to the keys by the door: E = ", kd)
		ok = ok and kd == "f80_keys"
		await _tour_talk("f80_keys", [])
	else:
		var kid := await _tour_walk(F80.CAT_PATH[-1])
		print("F80 TOUR walked to the keys: E = ", kid)
		ok = ok and kid == "f80_keys"
		await _tour_talk("f80_keys", [])
	ok = ok and Game.flag("f80Keys")
	# back to Charis with everything: narrator line + the video (skipped headless) → the trio in the car at the Mart
	place_party(F80.CHARIS_SPOT + Vector3(-1.2, 0, 1.4), Vector3(0, 0, -1))
	await wait(0.4)
	print("F80 TOUR tracker before the fix:\n     ", F80.tracker())
	await _tour_talk("f80_charis", [])
	await wait(1.5)
	print("F80 TOUR fixed=", Game.flag("f80Fixed"), " done=", Game.flag("f80Done"), " in car=", car_drive != null and car_drive.driving, " charis visible=", charis.visible, " prop car gone=", not has_meta("f80_prop_car") or not is_instance_valid(get_meta("f80_prop_car")))
	ok = ok and Game.flag("f80Fixed") and Game.flag("f80Done") and car_drive != null and car_drive.driving and not charis.visible
	await shot("f80_05c_in_the_car")
	ok = ok and Game.flag("charisInCar")
	if car_drive and car_drive.driving:   # out, so the drive test below starts on foot: Charis says bye and poofs (12/02)
		car_drive.exit()
		await wait(0.5)
		var saw := dialogue.active
		await _tour_click([])
		print("F80 TOUR got out: Charis said bye=", saw, " still in car=", Game.flag("charisInCar"), " his poof unit gone=", not npcs.any(func(u): return is_instance_valid(u) and u.id == "charis_ride"))
		ok = ok and saw and not Game.flag("charisInCar")
	print("F80 TOUR quest note=", Game.quests.get(F80.QUEST, {}).get("note", ""))
	ok = ok and car_drive != null and car_drive.car != null
	if car_drive and car_drive.car:
		place_party(Vector3(4, 0, 0.5), Vector3(0, 0, -1))
		await wait(0.3)
		await _tour_talk("car_drive", [])
		ok = ok and car_drive.driving
		auto_dir = Vector3(1, 0, 0)
		await wait(1.2)
		auto_dir = Vector3.ZERO
		await shot("f80_06_driving")
		print("F80 TOUR drove to ", leader.global_position.snapped(Vector3.ONE * 0.1), " car at ", car_drive.car.global_position.snapped(Vector3.ONE * 0.1))
		car_drive._radio_play("prophecy_of_metocy")
		ok = ok and car_drive.is_radio_on()
		await _tour_talk("car_exit", [])
		ok = ok and not car_drive.driving and not car_drive.is_radio_on() and party.all(func(u): return u.visible)
		print("F80 TOUR parked at ", Game.flags.get("car_pos"), " area=", Game.flags.get("car_area"))
	print("F80 TOUR: ", "ALL OK" if ok else "FAILED")

const PLANK_SHADER := """
shader_type spatial;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h(float n) { return fract(sin(n * 91.345) * 47453.12); }
void fragment() {
	vec2 p = wpos.xz;
	float row = floor(p.y / 0.35);
	float x = p.x + h(row) * 3.0;
	float board = floor(x / 2.2);
	float grain = sin((p.y * 40.0) + sin(x * 3.0) * 2.0) * 0.5 + 0.5;
	vec3 base = mix(vec3(0.20, 0.13, 0.08), vec3(0.30, 0.20, 0.12), h(row * 7.0 + board));
	base *= 0.85 + grain * 0.15;
	float seam = smoothstep(0.0, 0.02, fract(p.y / 0.35)) * smoothstep(0.0, 0.02, fract(x / 2.2));
	ALBEDO = base * mix(0.4, 1.0, seam);
	ROUGHNESS = 0.8;
}
"""

# footsteps (Ebain's sfx pack): wood floor in the shop and Charis's house (built off to the side), grass outside
func floor_at(p: Vector3) -> String:
	return "wood" if p.x > 200.0 else "grass"
