class_name TerrainHills
# Terrain3D rollout (Ebain 11/30, 1.0): rolling hills + a 3D forest AROUND an outdoor area, built from code.
# An area opts in with `terrain_hills = true` in _configure(). The play space is untouched: the normal flat ground
# (level.gd GROUND_SHADER plane + box collision) still does the floor, the terrain sits just under it there and only
# rises past the walkable edge (bounds, or map_rect()), so cutscenes, NPCs and buildings keep their positions.
# Paths keep a valley out of the area (path_pts extended past both ends). Cards/Models placed out on the slopes are
# lifted onto the ground by level.card() / Models.place(). Falls back to nothing if the add-on is missing.
# Per-area look: Level.terrain_style (see DEFAULT). Trees: merged single-mesh trees (tools/merge_trees.gd).

const REGION := 256
const UNDER := -0.08   # terrain height inside the play space: hidden just under the flat ground plane
const TREES := [["silver_birch", 0.62, 2], ["olive_tree", 1.35, 1], ["scots_pine", 0.55, 3], ["norway_spruce", 0.6, 3], ["dead_quiver_trunk", 2.6, 1]]
const DEFAULT := {
	"margin": 6.0,          # flat strip past the walkable edge before the slope starts
	"rise": 14.0,           # how high the hills get
	"ramp": 30.0,           # metres from foot to top
	"valley": 0.85,         # how much a path valley flattens the hills (0..1)
	"trees": 150,           # 3D trees planted on the slopes (0 = none)
	"tree_kinds": [],       # names from TREES to use (empty = all)
	"grass_tint": Color(1.1, 1.2, 0.95),
	"rock_tint": Color(1, 1, 1),
	"seed": 5,
	"valleys": [],          # extra valleys: [[Vector2 from, Vector2 to], ...]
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
		return UNDER
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var h := smoothstep(0.0, float(s["ramp"]), d) * float(s["rise"]) * (0.55 + 0.9 * n)
	if vpts.size() >= 2:
		var vd := _path_dist(p, vpts)
		h *= 1.0 - float(s["valley"]) * (1.0 - smoothstep(pw * 1.5, pw * 1.5 + 12.0, vd))
	h += smoothstep(REGION * 0.5 - 30.0, REGION * 0.5 - 4.0, maxf(absf(x), absf(z))) * 10.0   # hide the region edge
	return maxf(UNDER, h - 0.15 * (1.0 - smoothstep(0.0, 3.0, d)))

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
	var rect: Rect2 = lv.bounds if lv.bounds.size != Vector2.ZERO else lv.map_rect()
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
	t.material.set_shader_param("auto_slope", 1.2)
	t.material.set_shader_param("auto_height_reduction", 0.05)
	t.material.set_shader_param("auto_base_texture", 0)
	t.material.set_shader_param("auto_overlay_texture", 1)
	t.material.set_shader_param("blend_sharpness", 0.9)
	var gt: Color = s["grass_tint"]
	var rt: Color = s["rock_tint"]
	if lv.night:
		gt *= Color(0.55, 0.6, 0.8)
		rt *= Color(0.55, 0.6, 0.8)
	t.assets.set_texture_asset(0, _tex("grass", 0.18, gt))
	t.assets.set_texture_asset(1, _tex("rock", 0.12, rt))
	t.set_collision_mode(0)   # no collision: the flat ground does the floor and nobody walks onto the hills
	var img := Image.create_empty(REGION, REGION, false, Image.FORMAT_RF)
	var half := REGION / 2
	for iz in REGION:
		for ix in REGION:
			img.set_pixel(ix, iz, Color(height_at(ix - half, iz - half, rect, s, vpts, lv.path_width, noise), 0, 0, 1))
	t.data.import_images([img, null, null], Vector3(-half, 0, -half), 0.0, 1.0)
	_plant_trees(lv, t, s, rect, vpts)
	return t

static func _plant_trees(lv, t, s: Dictionary, rect: Rect2, vpts: PackedVector2Array) -> void:
	var want: int = int(float(s["trees"]) * [0.35, 0.7, 1.0, 1.0][clampi(Game.quality, 0, 3)])   # fewer on Low/Medium
	if want <= 0:
		return
	var kinds: Array = s["tree_kinds"]
	var bag := []
	for i in TREES.size():
		var path := "res://assets/models/trees/merged/%s.scn" % TREES[i][0]
		if (not kinds.is_empty() and not kinds.has(TREES[i][0])) or not ResourceLoader.exists(path):
			continue
		var ma = ClassDB.instantiate("Terrain3DMeshAsset")
		ma.name = TREES[i][0]
		ma.set_scene_file(load(path))
		ma.lod0_range = 14.0
		ma.lod1_range = 30.0
		ma.lod2_range = 60.0
		ma.lod3_range = 140.0
		ma.shadow_impostor = 2
		t.assets.set_mesh_asset(i, ma)
		for n in TREES[i][2]:
			bag.append(i)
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
		var ti: int = bag[r.randi() % bag.size()]
		var sc: float = TREES[ti][1] * r.randf_range(0.85, 1.25)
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
		for i in TREES.size():
			var ma = t.assets.get_mesh_asset(i)
			if ma:
				n += ma.get_instance_count()
	return n
