class_name TerrainHills
# Terrain3D rollout (Ebain 11/30, 1.0): textured ground (grass, dirt paths + clearing, rock on slopes, grass blades),
# rolling hills past the walkable edge and 3D trees instead of the tree cards, built from code.
# An area opts in with `terrain_hills = true` in _configure(). Where you walk the terrain is flat at y = 0 (the box
# collision from level.gd _build_ground still does the floor; only its painted plane is skipped), so cutscenes, NPCs
# and buildings keep their positions. It only rises past the walkable edge (bounds, or map_rect()).
# Tree cards (`card("tree_N", ...)`) become instanced 3D trees at the same spot and height (add_card_tree/finish).
# Paths keep a valley out of the area (path_pts extended past both ends). Cards/Models placed out on the slopes are
# lifted onto the ground by level.card() / Models.place(). Falls back to nothing if the add-on is missing.
# Per-area look: Level.terrain_style (see DEFAULT). Trees: merged single-mesh trees (tools/merge_trees.gd).

const REGION := 256
const FLAT := 0.0      # terrain height inside the play space (= the collision floor)
# [merged tree, height in metres on the hills, how often]. An area loads only the kinds it uses (tree_kinds +
# card_trees), as mesh assets 0..n-1 in that order, then the grass blades (ids must stay contiguous).
# Poly Haven CC0 (real textures, assets/models/trees/ph/): quiver trees + searsia scrub: the Pass.
const TREES := [["silver_birch", 8.8, 2], ["olive_tree", 8.2, 1], ["scots_pine", 9.6, 3], ["norway_spruce", 9.6, 3], ["dead_quiver_trunk", 5.2, 1],
	["quiver_tree_01", 6.5, 3], ["quiver_tree_02", 5.0, 3], ["searsia_lucida", 3.2, 2]]
const FOREST := ["silver_birch", "olive_tree", "scots_pine", "norway_spruce", "dead_quiver_trunk"]
const DEFAULT := {
	"margin": 6.0,          # flat strip past the walkable edge before the slope starts
	"rise": 14.0,           # how high the hills get
	"ramp": 30.0,           # metres from foot to top
	"valley": 0.85,         # how much a path valley flattens the hills (0..1)
	"trees": 150,           # 3D trees planted on the slopes (0 = none)
	"tree_kinds": FOREST,   # TREES planted on the hills
	"grass_tint": Color(1.1, 1.2, 0.95),
	"rock_tint": Color(1, 1, 1),
	"seed": 5,
	"auto_slope": 1.2,      # lower = rock shows on gentler slopes
	"grass": 1.1,           # grass blades per square metre on the grass (0 = none)
	"dirt_tint": Color(0.95, 0.85, 0.72),
	"card_trees": ["norway_spruce", "scots_pine", "norway_spruce", "olive_tree", "scots_pine", "silver_birch"],   # what tree cards turn into
	"valleys": [],          # extra valleys: [[Vector2 from, Vector2 to], ...]
	# "rect": Rect2(...)    # the flat play space, for areas with no `bounds` (default: bounds, else map_rect())
}

static func available() -> bool:
	return ClassDB.class_exists("Terrain3D")

static func style(lv) -> Dictionary:
	var s := DEFAULT.duplicate()
	s.merge(lv.terrain_style, true)
	return s

static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(0.0001, ab.length_squared()), 0.0, 1.0)
	return p.distance_to(a + ab * t)

# path polyline; an end that reaches the walkable edge is pushed 60 m further out, so the valley leads off the map
static func _valley_pts(lv, rect: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array(lv.path_pts)
	if pts.size() >= 2:
		var inner := rect.grow(-8.0)
		var a0: Vector2 = pts[0]
		var a1: Vector2 = pts[1]
		var b0: Vector2 = pts[pts.size() - 1]
		var b1: Vector2 = pts[pts.size() - 2]
		if not inner.has_point(a0):
			pts.insert(0, a0 + (a0 - a1).normalized() * 60.0)
		if not inner.has_point(b0):
			pts.append(b0 + (b0 - b1).normalized() * 60.0)
	for e in lv.terrain_style.get("valleys", []):   # extra [from, to] valleys (Vector2s), e.g. a road with no path_pts
		pts.append(Vector2(INF, INF))
		pts.append(e[0])
		pts.append(e[1])
	return pts

static func _path_dist(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		if is_inf(pts[i].x) or is_inf(pts[i + 1].x):
			continue   # gap between separate valleys
		best = minf(best, _seg_dist(p, pts[i], pts[i + 1]))
	return best

static func height_at(x: float, z: float, rect: Rect2, s: Dictionary, vpts: PackedVector2Array, pw: float, noise: FastNoiseLite) -> float:
	var p := Vector2(x, z)
	var dx := maxf(rect.position.x - x, x - rect.end.x)
	var dz := maxf(rect.position.y - z, z - rect.end.y)
	var d := Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length() if (dx > 0.0 or dz > 0.0) else maxf(dx, dz)
	if d <= 0.0:
		return FLAT
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := smoothstep(0.0, float(s["ramp"]), d) * float(s["rise"]) * (0.55 + 0.9 * n)
	if vpts.size() >= 2:
		var vd := _path_dist(p, vpts)
		h *= 1.0 - float(s["valley"]) * (1.0 - smoothstep(pw * 1.5, pw * 1.5 + 12.0, vd))
	h += smoothstep(REGION * 0.5 - 30.0, REGION * 0.5 - 4.0, maxf(absf(x), absf(z))) * 10.0   # hide the region edge
	return maxf(FLAT, h)

static func _tex(name: String, uv: float, tint: Color) -> Resource:
	var ta = ClassDB.instantiate("Terrain3DTextureAsset")
	ta.name = name
	ta.albedo_texture = load("res://assets/terrain/%s_albedo_height.png" % name)
	ta.normal_texture = load("res://assets/terrain/%s_normal_rough.png" % name)
	ta.uv_scale = uv
	ta.albedo_color = tint
	return ta

# Builds the terrain under `lv` (call before the area's own dressing). Returns the Terrain3D node, or null.
static func build(lv) -> Node:
	if not available():
		return null
	var s := style(lv)
	var rect: Rect2 = s["rect"] if s.has("rect") else (lv.bounds if lv.bounds.size != Vector2.ZERO else lv.map_rect())
	var vpts := _valley_pts(lv, rect)
	rect = rect.grow(float(s["margin"]))
	var noise := FastNoiseLite.new()
	noise.seed = int(s["seed"])
	noise.frequency = 0.025
	noise.fractal_octaves = 3
	var t = ClassDB.instantiate("Terrain3D")
	t.name = "TerrainHills"
	t.region_size = REGION
	t.free_editor_textures = false
	lv.add_child(t)
	t.material.world_background = 0
	t.material.auto_shader_enabled = true
	t.material.set_shader_param("auto_slope", float(s["auto_slope"]))
	t.material.set_shader_param("auto_height_reduction", 0.05)
	t.material.set_shader_param("auto_base_texture", 0)
	t.material.set_shader_param("auto_overlay_texture", 1)
	t.material.set_shader_param("blend_sharpness", 0.9)
	var gt: Color = s["grass_tint"]
	var rt: Color = s["rock_tint"]
	if lv.night:
		gt *= Color(0.55, 0.6, 0.8)
		rt *= Color(0.55, 0.6, 0.8)
	var dt: Color = s["dirt_tint"]
	if lv.night:
		dt *= Color(0.55, 0.6, 0.8)
	t.assets.set_texture_asset(0, _tex("grass", 0.18, gt))
	t.assets.set_texture_asset(1, _tex("rock", 0.12, rt))
	t.assets.set_texture_asset(2, _tex("dirt", 0.22, dt))
	t.set_collision_mode(0)   # no collision: the flat ground does the floor and nobody walks onto the hills
	var img := Image.create_empty(REGION, REGION, false, Image.FORMAT_RF)
	var half := REGION / 2
	for iz in REGION:
		for ix in REGION:
			img.set_pixel(ix, iz, Color(height_at(ix - half, iz - half, rect, s, vpts, lv.path_width, noise), 0, 0, 1))
	t.data.import_images([img, null, null], Vector3(-half, 0, -half), 0.0, 1.0)
	_load_tree_assets(lv, t)
	_paint(lv, t, s, rect, noise)
	_plant_trees(lv, t, s, rect, vpts)
	return t

# dirt where the old ground shader showed it: the clearing (clear_radius round clear_center) and along path_pts
static func _paint(lv, t, s: Dictionary, rect: Rect2, noise: FastNoiseLite) -> void:
	var pts := PackedVector2Array(lv.path_pts)
	var area := rect.grow(4.0)
	var grass_xf: Array[Transform3D] = []
	var gr := RandomNumberGenerator.new()
	gr.seed = int(s["seed"]) + 101
	var per_m2: float = float(s["grass"]) * [0.3, 0.65, 1.0, 1.0][clampi(Game.quality, 0, 3)]
	for iz in range(int(area.position.y), int(area.end.y) + 1):
		for ix in range(int(area.position.x), int(area.end.x) + 1):
			var p := Vector2(ix, iz)
			var m := 1.0 - smoothstep(lv.clear_radius - 1.5, lv.clear_radius + 2.0, p.distance_to(lv.clear_center))
			if pts.size() >= 2:
				var dd := _path_dist(p, pts)
				m = maxf(m, 1.0 - smoothstep(lv.path_width * 0.6, lv.path_width * 1.4, dd))
			m += (noise.get_noise_2d(ix * 3.1, iz * 3.1)) * 0.35
			var q := Vector3(ix, 0, iz)
			if m > 0.08:   # grass base, dirt overlay, blended so the edges are soft (1 px = 1 m)
				t.data.set_control_auto(q, false)
				t.data.set_control_base_id(q, 0)
				t.data.set_control_overlay_id(q, 2)
				t.data.set_control_blend(q, smoothstep(0.08, 0.75, m))
			if m < 0.45 and per_m2 > 0.0:
				var n := int(per_m2) + (1 if gr.randf() < per_m2 - int(per_m2) else 0)
				for k in n:
					var g := Vector3(ix + gr.randf_range(-0.5, 0.5), 0, iz + gr.randf_range(-0.5, 0.5))
					var gs := gr.randf_range(0.6, 1.15)
					grass_xf.append(Transform3D(Basis(Vector3.UP, gr.randf() * TAU).scaled(Vector3(gs, gs, gs)), g))
	t.data.update_maps()
	if grass_xf.is_empty():
		return
	var grass = ClassDB.instantiate("Terrain3DMeshAsset")
	grass.name = "Grass"
	grass.set_generated_type(1)   # TYPE_TEXTURE_CARD
	grass.generated_size = Vector2(0.9, 0.55)
	grass.generated_faces = 3
	grass.height_offset = 0.25
	grass.lod0_range = 35.0
	grass.cast_shadows = 0
	var gm: StandardMaterial3D = grass.material_override
	gm.albedo_texture = load("res://assets/terrain/grass_blades.png")
	gm.albedo_color = Color(0.85, 0.95, 0.8) * (Color(0.5, 0.55, 0.75) if lv.night else Color.WHITE)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	gm.alpha_scissor_threshold = 0.4
	gm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gid: int = lv.get_meta("grass_id", 0)
	t.assets.set_mesh_asset(gid, grass)
	t.instancer.add_transforms(gid, grass_xf)

# the merged 3D trees this area uses as mesh assets 0..n-1 (meta "tree_ids" name -> id, "tree_h" natural heights,
# "grass_id" = n for the grass blades)
static func _load_tree_assets(lv, t) -> void:
	var s := style(lv)
	var want: Array = []
	for k in Array(s["tree_kinds"]) + Array(s["card_trees"]):
		if not want.has(k) and _row(k).size() > 0:
			want.append(k)
	var heights := {}
	var ids := {}
	for kind in want:
		var path := "res://assets/models/trees/merged/%s.scn" % kind
		if not ResourceLoader.exists(path):
			continue
		var i := ids.size()
		var ps: PackedScene = load(path)
		var inst := ps.instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			if mi.name.ends_with("LOD0"):
				heights[kind] = maxf(0.3, mi.mesh.get_aabb().size.y)
			for k in mi.mesh.get_surface_count():   # dither out when the camera gets close (like the old cards)
				var m = mi.mesh.surface_get_material(k)
				if m is BaseMaterial3D:
					m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					m.distance_fade_min_distance = 3.5
					m.distance_fade_max_distance = 8.0
		inst.free()
		var ma = ClassDB.instantiate("Terrain3DMeshAsset")
		ma.name = kind
		ma.set_scene_file(ps)
		ma.lod0_range = 22.0
		ma.lod1_range = 45.0
		ma.lod2_range = 85.0
		ma.lod3_range = 160.0
		ma.shadow_impostor = 2
		t.assets.set_mesh_asset(i, ma)
		ids[kind] = i
	lv.set_meta("tree_h", heights)
	lv.set_meta("tree_ids", ids)
	lv.set_meta("grass_id", ids.size())
	lv.set_meta("tree_xf", {})

static func _row(name: String) -> Array:
	for row in TREES:
		if row[0] == name:
			return row
	return []

static func _tree_id(lv, name: String) -> int:
	return int(lv.get_meta("tree_ids", {}).get(name, -1))

# level.card() calls this for "tree_N" cards: queue a 3D tree the same height at the same spot. False = keep the card.
static func add_card_tree(lv, card_name: String, height: float, pos: Vector3, collide_r: float) -> bool:
	var heights: Dictionary = lv.get_meta("tree_h", {})
	var kinds: Array = style(lv)["card_trees"]
	if heights.is_empty() or kinds.is_empty():
		return false
	var h := absi(hash(Vector2i(int(pos.x * 7.0), int(pos.z * 7.0))))
	var kind: String = kinds[(h + card_name.hash()) % kinds.size()]
	var id := _tree_id(lv, kind)
	if id < 0 or not heights.has(kind):
		return false
	var sc: float = height / float(heights[kind]) * 1.1
	var xf := Transform3D(Basis(Vector3.UP, float(h % 628) / 100.0).scaled(Vector3(sc, sc, sc)), pos + Vector3(0, -0.1, 0))
	var all: Dictionary = lv.get_meta("tree_xf")
	if not all.has(id):
		all[id] = []
	all[id].append(xf)
	if collide_r > 0.0:
		Util.static_cyl(lv, pos, collide_r)
	return true

static func finish(lv) -> void:
	var t = lv.terrain3d
	var all: Dictionary = lv.get_meta("tree_xf", {})
	for id in all:
		var arr: Array[Transform3D] = []
		arr.assign(all[id])
		t.instancer.add_transforms(id, arr)
	lv.set_meta("tree_xf", {})

static func _plant_trees(lv, t, s: Dictionary, rect: Rect2, vpts: PackedVector2Array) -> void:
	var want: int = int(float(s["trees"]) * [0.35, 0.7, 1.0, 1.0][clampi(Game.quality, 0, 3)])   # fewer on Low/Medium
	if want <= 0:
		return
	var heights: Dictionary = lv.get_meta("tree_h", {})
	var bag := []
	for kind in s["tree_kinds"]:
		var row := _row(kind)
		if row.is_empty() or _tree_id(lv, kind) < 0:
			continue
		for n in row[2]:
			bag.append(kind)
	if bag.is_empty():
		return
	var r := RandomNumberGenerator.new()
	r.seed = int(s["seed"]) * 31 + 7
	var outer := rect.grow(70.0)
	var xfs := {}
	var placed := 0
	var tries := 0
	while placed < want and tries < want * 20:
		tries += 1
		var p := Vector3(r.randf_range(outer.position.x, outer.end.x), 0, r.randf_range(outer.position.y, outer.end.y))
		var p2 := Vector2(p.x, p.z)
		if rect.grow(1.5).has_point(p2) or absf(p.x) > REGION * 0.5 - 6.0 or absf(p.z) > REGION * 0.5 - 6.0:
			continue
		if vpts.size() >= 2 and _path_dist(p2, vpts) < lv.path_width * 1.5 + 2.5:
			continue
		var y: float = t.data.get_height(p)
		if is_nan(y) or y < 0.3:
			continue
		var nrm: Vector3 = t.data.get_normal(p)
		if is_nan(nrm.y) or nrm.y < 0.7:
			continue
		var kind: String = bag[r.randi() % bag.size()]
		var ti := _tree_id(lv, kind)
		var sc: float = float(_row(kind)[1]) / float(heights.get(kind, 1.0)) * r.randf_range(0.85, 1.25)
		if not xfs.has(ti):
			xfs[ti] = []
		xfs[ti].append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(sc, sc, sc)), Vector3(p.x, y - 0.15, p.z)))
		placed += 1
	for id in xfs:
		var arr: Array[Transform3D] = []
		arr.assign(xfs[id])
		t.instancer.add_transforms(id, arr)

static func count_trees(t) -> int:
	var n := 0
	if t:
		for i in 16:
			var ma = t.assets.get_mesh_asset(i)
			if ma and ma.name != "Grass":
				n += ma.get_instance_count()
	return n
