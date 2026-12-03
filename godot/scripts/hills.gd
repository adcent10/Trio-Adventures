extends Level
# The Hills (TEST AREA, Asar/Ebain 11/30): a small area of real rolling hills south of the camp, built with the
# Terrain3D add-on (addons/terrain_3d, MIT) to see whether sculpted terrain is worth using in the real areas.
# Everything is generated here from code (no saved terrain files): a height function -> Terrain3D height map,
# grass on the flats, rock on the slopes (auto shader), a painted gravel path, grass blades (Terrain3D instancer),
# a pond in the hollow, a lookout on the big hill, trees and rocks set on the ground height.
# If the add-on ever fails to load, the area falls back to the normal flat ground so nothing breaks.

const EXIT_POS := Vector3(0, 0, -30)          # back to the Old Ruins (north edge; 12/02: was the camp)
const RS = preload("res://scripts/ruins_script.gd")
# (Ebain 12/02) the Hills are part of the Ruins now: a side trail off the main path winds west to a chest with the
# Royal Cheese Vault key (Rat Hawk Casino). Flags: vaultKey (taken), vaultDone (cave: the vault's been opened).
const KEY_TRAIL := [Vector2(-5, -12), Vector2(-12, -11), Vector2(-18, -6.5), Vector2(-24, -5.5), Vector2(-29, -2.5)]
const KEY_CHEST := Vector3(-30.5, 0, -1.6)
const POND := Vector3(-17, 0, 14)             # the hollow with the pond
const LOOKOUT := Vector3(19, 0, 20)           # the big hill
const REGION := 256                           # one 256 m Terrain3D region centred on the origin
const PATH := [Vector2(0, -30), Vector2(0, -22), Vector2(-5, -12), Vector2(-3, 0), Vector2(6, 8), Vector2(14, 15), Vector2(19, 20)]
const POND_PATH := [Vector2(-3, 0), Vector2(-10, 7), Vector2(-14, 11)]
# (Ebain 11/30) real 3D trees (Gemini's CC0 models, assets/models/trees/SOURCES.md) planted with Terrain3D's
# instancer instead of the flat cut-out cards: [file, scale to roughly 8-10 m, how often]
# 11/30: merged single-mesh versions with LODs (tools/merge_trees.gd -> assets/models/trees/merged/*.scn). The oak is
# out (too many triangles to instance).
const TREES := [["silver_birch", 0.62, 2], ["olive_tree", 1.35, 2], ["scots_pine", 0.55, 3], ["norway_spruce", 0.6, 3], ["dead_quiver_trunk", 2.6, 1]]

var terrain = null                            # Terrain3D (untyped: the script still parses without the add-on)
var hnoise := FastNoiseLite.new()
var hnoise2 := FastNoiseLite.new()

func _configure() -> void:
	night = false
	light_dir = Vector3(0.55, 0.42, 0.6)
	use_ground = not ClassDB.class_exists("Terrain3D")   # flat ground only if the add-on is missing
	subtitle = "The Hills"
	party_ids = ["skorn", "lykor", "xylo"]
	leader_id = "skorn"
	zoom = 10.0
	clear_radius = 0.0
	bounds = Rect2(-46, -38, 92, 80)
	hnoise.seed = 11
	hnoise.frequency = 0.018
	hnoise.fractal_octaves = 3
	hnoise2.seed = 4
	hnoise2.frequency = 0.006
	party_start = []   # all three on the slope (spawning at y 0 would drop them under the hills)
	for o in [Vector3(0, 0, 4.5), Vector3(-1.0, 0, 3.2), Vector3(1.0, 0, 3.2)]:
		var p: Vector3 = EXIT_POS + o
		party_start.append(Vector3(p.x, height_at(p.x, p.z) + 0.4, p.z))

# ---------------------------------------------------------------- the shape of the land (metres)
func _seg_dist(p: Vector2, pts: Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
	return best

func height_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := hnoise.get_noise_2d(x, z) * 3.2 + hnoise2.get_noise_2d(x, z) * 4.0 + 1.0
	h += 9.0 * exp(-p.distance_squared_to(Vector2(LOOKOUT.x, LOOKOUT.z)) / 160.0)      # the big hill
	h -= 3.2 * exp(-p.distance_squared_to(Vector2(POND.x, POND.z)) / 70.0)            # the hollow
	h += 4.0 * exp(-p.distance_squared_to(Vector2(-28, -16)) / 120.0)                 # a second, smaller hill
	# ridges all round the edge so the area feels closed in
	var edge := maxf(maxf(-46.0 - x, x - 46.0), maxf(-38.0 - z, z - 42.0))
	h += smoothstep(-8.0, 6.0, edge) * 14.0
	# soften the path into the slope and flatten the arrival spot
	var d := minf(_seg_dist(p, PATH), _seg_dist(p, KEY_TRAIL))
	h = lerpf(h, h * 0.75 + 0.3, 1.0 - smoothstep(1.0, 4.0, d))
	h = lerpf(h, h * 0.35, 1.0 - smoothstep(3.0, 10.0, p.distance_to(Vector2(EXIT_POS.x, EXIT_POS.z))))   # gentle, not a pit
	return h

func ground_y(p: Vector3) -> float:
	if terrain:
		var y: float = terrain.data.get_height(p)
		if not is_nan(y):
			return y
	return 0.0 if use_ground else height_at(p.x, p.z)

func on_ground(p: Vector3, lift := 0.0) -> Vector3:
	return Vector3(p.x, ground_y(p) + lift, p.z)

# ---------------------------------------------------------------- build
func _build_level() -> void:
	if not use_ground:
		_build_terrain()
	_build_dressing()

func _tex(name: String, uv: float) -> Resource:
	var ta = ClassDB.instantiate("Terrain3DTextureAsset")
	ta.name = name
	ta.albedo_texture = load("res://assets/terrain/%s_albedo_height.png" % name)
	ta.normal_texture = load("res://assets/terrain/%s_normal_rough.png" % name)
	ta.uv_scale = uv
	return ta

func _build_terrain() -> void:
	terrain = ClassDB.instantiate("Terrain3D")
	terrain.name = "Terrain3D"
	terrain.region_size = REGION
	terrain.free_editor_textures = false   # (we never save the assets to a file)
	add_child(terrain)
	terrain.material.world_background = 0   # Terrain3DMaterial.NONE: nothing outside the region
	terrain.material.auto_shader_enabled = true
	terrain.material.set_shader_param("auto_slope", 1.4)
	terrain.material.set_shader_param("auto_height_reduction", 0.05)
	terrain.material.set_shader_param("auto_base_texture", 0)
	terrain.material.set_shader_param("auto_overlay_texture", 1)
	terrain.material.set_shader_param("blend_sharpness", 0.9)
	var grass_ta = _tex("grass", 0.18)
	grass_ta.albedo_color = Color(1.25, 1.35, 1.1)   # the grass photo reads muddy on terrain
	terrain.assets.set_texture_asset(0, grass_ta)
	terrain.assets.set_texture_asset(1, _tex("rock", 0.12))
	terrain.assets.set_texture_asset(2, _tex("dirt", 0.22))
	terrain.set_collision_mode(3)   # Terrain3DCollision.FULL_GAME: the whole (small) area is solid
	# height map: one pixel per metre
	var img := Image.create_empty(REGION, REGION, false, Image.FORMAT_RF)
	var half := REGION / 2
	for iz in REGION:
		for ix in REGION:
			img.set_pixel(ix, iz, Color(height_at(ix - half, iz - half), 0, 0, 1))
	terrain.data.import_images([img, null, null], Vector3(-half, 0, -half), 0.0, 1.0)
	# the gravel path: texture 2, auto shader off along it
	for pts in [PATH, POND_PATH, KEY_TRAIL]:
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var n := int(a.distance_to(b) / 0.5) + 1
			for k in n + 1:
				var c := a.lerp(b, float(k) / n)
				for ox in range(-2, 3):
					for oz in range(-2, 3):
						if Vector2(ox, oz).length() > 2.1:
							continue
						var q := Vector3(c.x + ox * 0.5, 0, c.y + oz * 0.5)
						terrain.data.set_control_base_id(q, 2)
						terrain.data.set_control_auto(q, false)
	terrain.data.update_maps()
	# grass blades on the gentle slopes, off the path
	var grass = ClassDB.instantiate("Terrain3DMeshAsset")
	grass.name = "Grass"
	grass.set_generated_type(1)   # TYPE_TEXTURE_CARD
	grass.generated_size = Vector2(0.9, 0.55)
	grass.generated_faces = 3
	grass.height_offset = 0.25
	grass.lod0_range = 40.0
	var gm: StandardMaterial3D = grass.material_override
	gm.albedo_texture = load("res://assets/terrain/grass_blades.png")
	gm.albedo_color = Color(0.85, 0.95, 0.8)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gm.alpha_scissor_threshold = 0.4
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain.assets.set_mesh_asset(0, grass)
	var xf: Array[Transform3D] = []
	var gr := RandomNumberGenerator.new()
	gr.seed = 77
	for k in 9000:
		var p := Vector3(gr.randf_range(-40, 40), 0, gr.randf_range(-32, 36))
		if _seg_dist(Vector2(p.x, p.z), PATH) < 1.6 or _seg_dist(Vector2(p.x, p.z), POND_PATH) < 1.6 or _seg_dist(Vector2(p.x, p.z), KEY_TRAIL) < 1.6 or Vector2(p.x - POND.x, p.z - POND.z).length() < 6.5:
			continue
		var nrm: Vector3 = terrain.data.get_normal(p)
		if is_nan(nrm.y) or nrm.y < 0.86:
			continue
		p.y = terrain.data.get_height(p)
		var s := gr.randf_range(0.6, 1.2)
		xf.append(Transform3D(Basis(Vector3.UP, gr.randf() * TAU).scaled(Vector3(s, s, s)), p))
	terrain.instancer.add_transforms(0, xf)
	for i in TREES.size():   # mesh ids 1.. = the trees
		var path := "res://assets/models/trees/merged/%s.scn" % TREES[i][0]
		if not ResourceLoader.exists(path):
			continue
		var ma = ClassDB.instantiate("Terrain3DMeshAsset")
		ma.name = TREES[i][0]
		ma.set_scene_file(load(path))
		ma.lod0_range = 22.0
		ma.lod1_range = 45.0
		ma.lod2_range = 85.0
		ma.lod3_range = 160.0
		ma.shadow_impostor = 2   # LOD0/1 take their shadows from the cheap LOD2
		terrain.assets.set_mesh_asset(i + 1, ma)

func _build_dressing() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 2611
	# the pond in the hollow
	var water := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(13, 11)
	water.mesh = pm
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.22, 0.38, 0.45, 0.82)
	wm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wm.roughness = 0.05
	wm.metallic = 0.25
	water.material_override = wm
	water.position = Vector3(POND.x, ground_y(POND) + 1.1, POND.z)
	add_child(water)
	for k in 10:   # reeds + rocks round the edge
		var a := k * TAU / 10.0 + r.randf_range(-0.2, 0.2)
		var p := POND + Vector3(cos(a) * 6.3, 0, sin(a) * 5.4)
		if k % 3 == 0:
			Models.place(self, "rock_moss_set_01", on_ground(p, -0.1), r.randf() * TAU, r.randf_range(0.6, 0.9))
		else:
			Models.place(self, "fern_02", on_ground(p), r.randf() * TAU, r.randf_range(0.9, 1.3))
	# trees: scattered, thicker towards the ridges, none on the path or in the pond. 3D models through the Terrain3D
	# instancer (+ an invisible trunk to bump into); the old cut-out cards only if the add-on's missing
	var tree_xf := {}   # mesh id -> Array[Transform3D]
	var bag := []
	for i in TREES.size():
		for n in TREES[i][2]:
			bag.append(i)
	var placed := 0
	var tries := 0
	while placed < 90 and tries < 1500:
		tries += 1
		var p := Vector3(r.randf_range(-44, 44), 0, r.randf_range(-36, 40))
		var pp := Vector2(p.x, p.z)
		if _seg_dist(pp, PATH) < 3.0 or _seg_dist(pp, POND_PATH) < 3.0 or _seg_dist(pp, KEY_TRAIL) < 3.0 or pp.distance_to(Vector2(KEY_CHEST.x, KEY_CHEST.z)) < 4.0 or pp.distance_to(Vector2(POND.x, POND.z)) < 8.0:
			continue
		if pp.distance_to(Vector2(LOOKOUT.x, LOOKOUT.z)) < 6.0 or pp.distance_to(Vector2(EXIT_POS.x, EXIT_POS.z)) < 6.0:
			continue
		var edge := maxf(absf(p.x) / 44.0, absf(p.z - 2.0) / 38.0)
		if r.randf() > 0.25 + edge * 0.8:
			continue
		var gp := on_ground(p, -0.15)
		if terrain:
			var ti: int = bag[r.randi() % bag.size()]
			var sc: float = TREES[ti][1] * r.randf_range(0.85, 1.2)
			var xf := Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc, sc)), gp)
			if not tree_xf.has(ti + 1):
				tree_xf[ti + 1] = []
			tree_xf[ti + 1].append(xf)
			Util.static_cyl(self, gp, 0.45, 3.0)
		else:
			card("tree_%d" % (r.randi() % 4 + 1), r.randf_range(6.5, 9.5), on_ground(p), r.randf() < 0.5, true, 0.45)
		placed += 1
	for id in tree_xf:
		var arr: Array[Transform3D] = []
		arr.assign(tree_xf[id])
		terrain.instancer.add_transforms(id, arr)
	for k in 28:
		var p := Vector3(r.randf_range(-40, 40), 0, r.randf_range(-32, 36))
		if _seg_dist(Vector2(p.x, p.z), PATH) < 2.2 or _seg_dist(Vector2(p.x, p.z), KEY_TRAIL) < 2.2 or Vector2(p.x - KEY_CHEST.x, p.z - KEY_CHEST.z).length() < 3.0:
			continue
		if k % 2 == 0:
			card("bush_%d" % (r.randi() % 3 + 1), r.randf_range(1.2, 2.0), on_ground(p), r.randf() < 0.5, true)
		else:
			Models.place(self, "boulder_01", on_ground(p, -0.2), r.randf() * TAU, r.randf_range(0.7, 1.6), true)
	# the lookout on top of the big hill: bench, lantern post, sign
	var top := on_ground(LOOKOUT)
	Models.place(self, "painted_wooden_bench", top + Vector3(0, 0, 1.6), PI, 1.0, true)
	Models.place(self, "Lantern_01", top + Vector3(1.6, 0, 1.4), 0.0, 0.9)
	wood_sign("sign_hills_lookout", "LOOKOUT", top + Vector3(-1.8, 1.2, 0.8), 0.2, 1.4, 0.45, true)
	wood_sign("sign_hills_test", "THE HILLS", on_ground(EXIT_POS + Vector3(2.6, 0, 3.0), 1.25), -0.2, 1.7, 0.5, true)
	# (Ebain 12/02) the key trail: a little sign where it leaves the path, lanterns along it, the chest at the end
	wood_sign("sign_hills_trail", "←  ???", on_ground(Vector3(-6.5, 0, -14.2), 1.25), 0.3, 1.2, 0.45, true)   # DRAFT
	for lp in [Vector2(-14, -9.0), Vector2(-22, -3.6)]:
		Models.place(self, "Lantern_01", on_ground(Vector3(lp.x, 0, lp.y)), 0.0, 0.8)
	chest_node = Models.place(self, "treasure_chest", on_ground(KEY_CHEST), 0.9, 0.7)
	if not Game.flag("vaultKey"):
		chest_glow = OmniLight3D.new()
		chest_glow.light_color = Color(1.0, 0.85, 0.4)
		chest_glow.light_energy = 1.2
		chest_glow.omni_range = 4.0
		add_child(chest_glow)
		chest_glow.global_position = on_ground(KEY_CHEST, 1.2)
	Util.static_box(self, on_ground(KEY_CHEST, 0.4), Vector3(1.0, 0.8, 0.7), 0.9)

func _after_build() -> void:
	if terrain and cam:
		terrain.set_camera(cam)

# keep everyone standing on the slope (place_party puts followers at the leader's height)
func place_party(p: Vector3, facing := Vector3(0, 0, 1)) -> void:
	super.place_party(on_ground(p, 0.3), facing)
	for u in party:
		u.global_position = on_ground(u.global_position, 0.3)

func arrival(_from: String) -> Array:
	return [EXIT_POS + Vector3(0, 0, 4.5), Vector3(0, 0, 1)]

func back_exit() -> Dictionary:
	return { "pos": EXIT_POS, "r": 2.2, "scene": "res://ruins.tscn", "name": "the Old Ruins" }

var chest_node: Node3D
var chest_glow: OmniLight3D

func _level_interactables() -> Array:
	if Game.flag("vaultKey"):
		return []
	return [{ "id": "key_chest", "label": "the chest", "verb": "Open", "pos": on_ground(KEY_CHEST), "h": 1.1, "r": 1.9, "steps": RS.HILLS_CHEST }]

func _on_action(n: String) -> void:
	if n == "hills_take_key":
		Game.set_flag("vaultKey")
		play_sound("f80_keys", -2.0)
		show_toast("Got: Royal Cheese Vault Key (Tab). The vault's in Rat Hawk Casino.", 3.0) # DRAFT
		if chest_glow:
			chest_glow.queue_free()
			chest_glow = null

func can_resume() -> bool:
	return true

# --shots: look at it from the arrival spot, the pond and the lookout
func _shot_tour() -> void:
	fade.color.a = 0.0
	busy = false
	await wait(1.5)
	await shot("hills_01_arrive")
	# (12/02) the key trail: walk to the chest, open it
	place_party(KEY_CHEST + Vector3(1.6, 0, -0.6), Vector3(-1, 0, 0))
	await wait(0.8)
	await shot("hills_05_key_chest")
	var kc := current_interactables().filter(func(i): return i["id"] == "key_chest")
	if not kc.is_empty():
		start(kc[0])
		for k in 10:
			await wait(0.5)
			if dialogue.active: dialogue._next.emit()
	print("HILLS key=", Game.flag("vaultKey"))
	for spot in [["hills_02_pond", POND + Vector3(5, 0, -6)], ["hills_03_path", Vector3(-3, 0, 0)], ["hills_04_lookout", LOOKOUT + Vector3(-3, 0, -5)]]:
		place_party(spot[1], Vector3(0, 0, 1))
		cam_target = leader.global_position
		await wait(1.2)
		await shot(spot[0])
	var trees := 0
	if terrain:
		for i in TREES.size():
			var ma = terrain.assets.get_mesh_asset(i + 1)
			if ma: trees += ma.get_instance_count()
	print("HILLS TOUR: ", "ALL OK" if Game.flag("vaultKey") else "FAILED (no key)", " trees=", trees, " terrain=", terrain != null, " leader_y=%.2f ground=%.2f" % [leader.global_position.y, ground_y(leader.global_position)])
	get_tree().quit()
