extends SceneTree
# Grows the game's own 3D trees (Ebain 12/01, "better trees"): real Poly Haven bark (CC0) on generated trunks +
# branches, foliage as alpha leaf cards (assets/models/trees/gen/leaf_card_*.png: real leaf photos / painted fir
# sprays), a few hundred cards per tree, so they're light enough to plant by the hundred. Saved in the same shape as
# tools/merge_trees.gd output: assets/models/trees/merged/<name>.scn = Node3D with <name>LOD0..LOD3 MeshInstance3Ds,
# one surface per material (bark, leaves). Leaf normals point out from the crown so the foliage shades as a volume.
# Run: godot --headless --path godot --script res://tools/make_trees.gd   (MAKE_LIST=a,b to pick)

const OUT := "res://assets/models/trees/merged"
const GEN := "res://assets/models/trees/gen/"
const KINDS := ["broadleaf_a", "broadleaf_b", "spruce_gen", "pine_gen", "fir_young"]
const LOD_CARDS := [1.0, 0.55, 0.3, 0.14]     # share of the leaf cards kept per LOD (the rest grow to cover)
const LOD_SIDES := [8, 6, 4, 3]               # trunk/branch ring sides per LOD

var rng := RandomNumberGenerator.new()
var bark_tubes: Array = []    # [points: Array[Vector3], radii: Array[float], level]
var cards: Array = []         # [base, up (length = height), side (length = half width), normal, tint]
var crown_c := Vector3.ZERO

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var list: Array = KINDS
	if OS.has_environment("MAKE_LIST"):
		list = Array(OS.get_environment("MAKE_LIST").split(","))
	for k in list:
		_make(k)
	quit()

# ---------------------------------------------------------------- materials
func _bark(id: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "bark"
	m.albedo_texture = load(GEN + id + "_diff_1k.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(GEN + id + "_nor_gl_1k.jpg")
	m.roughness_texture = load(GEN + id + "_rough_1k.jpg")
	return m

func _leaves(file: String, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.resource_name = "leaves"
	m.albedo_texture = load(GEN + file)
	m.albedo_color = tint
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.45
	m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.85
	m.backlight_enabled = true            # light through the leaves
	m.backlight = Color(0.32, 0.4, 0.18)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

# ---------------------------------------------------------------- growth helpers
func _tube(pts: Array, radii: Array, level: int) -> void:
	bark_tubes.append([pts, radii, level])

# a gently curving limb from p along dir: returns its points
func _limb(p: Vector3, dir: Vector3, length: float, segs: int, droop: float, wobble: float) -> Array:
	var pts := [p]
	var d := dir.normalized()
	for i in segs:
		d = (d + Vector3(rng.randf_range(-wobble, wobble), -droop, rng.randf_range(-wobble, wobble))).normalized()
		p += d * (length / segs)
		pts.append(p)
	return pts

func _card(base: Vector3, up: Vector3, h: float, w: float, tint: Color) -> void:
	var u := up.normalized()
	var side := u.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized())
	if side.length() < 0.1:
		side = u.cross(Vector3.RIGHT)
	cards.append([base, u * h, side.normalized() * (w * 0.5), tint])

# a flat-ish card lying along a branch (fir sprays): side is horizontal-ish, rolled a little
func _flat_card(base: Vector3, along: Vector3, h: float, w: float, roll: float, tint: Color) -> void:
	var u := along.normalized()
	var side := u.cross(Vector3.UP)
	if side.length() < 0.1:
		side = Vector3.RIGHT
	side = side.normalized().rotated(u, roll)
	cards.append([base, u * h, side * (w * 0.5), tint])

func _leaf_tint() -> Color:
	var t := rng.randf_range(0.82, 1.08)
	return Color(t * rng.randf_range(0.92, 1.02), t, t * rng.randf_range(0.9, 1.0))

# ---------------------------------------------------------------- tree kinds
func _grow(kind: String) -> void:
	bark_tubes.clear()
	cards.clear()
	match kind:
		"broadleaf_a", "broadleaf_b":   # round crown (a) / taller, narrower crown (b)
			var tall := kind == "broadleaf_b"
			rng.seed = 101 if not tall else 202
			var ht := 9.0 if tall else 7.5
			var trunk := _limb(Vector3.ZERO, Vector3(0.05, 1, 0.02), ht * (0.55 if tall else 0.45), 6, 0.0, 0.05)
			_tube(trunk, [0.32, 0.27, 0.24, 0.22, 0.2, 0.18, 0.16], 0)
			var top: Vector3 = trunk[trunk.size() - 1]
			crown_c = top + Vector3(0, ht * (0.18 if tall else 0.2), 0)
			var n_limbs := 7 if tall else 6
			for i in n_limbs:
				var a := TAU * i / n_limbs + rng.randf_range(-0.2, 0.2)
				var at: Vector3 = trunk[3 + i % 4]
				var up_amt := rng.randf_range(0.9, 1.6) if tall else rng.randf_range(0.5, 1.1)
				var dir := Vector3(cos(a), up_amt, sin(a))
				var ln := rng.randf_range(2.4, 3.4) * (0.85 if tall else 1.0)
				var limb := _limb(at, dir, ln, 5, -0.02, 0.18)
				_tube(limb, [0.13, 0.11, 0.09, 0.07, 0.05, 0.03], 1)
				for j in range(2, limb.size()):
					if rng.randf() < 0.85:   # side twigs
						var tw := _limb(limb[j], (limb[j] - limb[j - 1]).normalized() + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(0.0, 0.6), rng.randf_range(-0.8, 0.8)), rng.randf_range(0.9, 1.5), 3, 0.03, 0.2)
						_tube(tw, [0.045, 0.035, 0.022, 0.012], 2)
						for q in range(1, tw.size()):
							for c in 2:
								_card(tw[q], (tw[q] - tw[q - 1]).normalized() + Vector3(rng.randf_range(-0.7, 0.7), rng.randf_range(0.1, 0.9), rng.randf_range(-0.7, 0.7)), rng.randf_range(1.3, 1.9), rng.randf_range(1.3, 1.9), _leaf_tint())
					for c in 2:   # cards on the limb itself
						_card(limb[j], (limb[j] - limb[j - 1]).normalized() + Vector3(rng.randf_range(-0.6, 0.6), 0.5, rng.randf_range(-0.6, 0.6)), rng.randf_range(1.5, 2.1), rng.randf_range(1.5, 2.1), _leaf_tint())
			# a full, round canopy: cards over a lumpy shell round the crown, facing out
			var rad := Vector3(2.6, 2.0, 2.6) if not tall else Vector3(2.1, 2.7, 2.1)
			for c in 70:
				var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.55, 1), rng.randf_range(-1, 1)).normalized()
				var p := crown_c + dir * rad * rng.randf_range(0.55, 1.0)
				_card(p - dir * 0.6, dir + Vector3(0, 0.6, 0), rng.randf_range(1.6, 2.2), rng.randf_range(1.6, 2.2), _leaf_tint())
		"spruce_gen", "fir_young":   # a cone of drooping whorls of flat sprays
			var young := kind == "fir_young"
			rng.seed = 303 if not young else 404
			var ht := 5.0 if young else 12.0
			var trunk := _limb(Vector3.ZERO, Vector3.UP, ht, 10, 0.0, 0.01)
			var radii := []
			for i in trunk.size():
				radii.append(lerpf(0.26 if not young else 0.12, 0.02, float(i) / (trunk.size() - 1)))
			_tube(trunk, radii, 0)
			crown_c = Vector3(0, ht * 0.45, 0)
			var y := 0.9 if not young else 0.35
			var whorl := 0
			while y < ht - 0.4:
				var f := y / ht
				var reach := (1.0 - f) * ht * 0.32 + 0.35
				var n := 7 if not young else 6
				for i in n:
					var a := TAU * (i + 0.5 * (whorl % 2)) / n + rng.randf_range(-0.2, 0.2)
					var dir := Vector3(cos(a), rng.randf_range(-0.15, 0.1), sin(a))
					var br := _limb(Vector3(0, y, 0), dir, reach, 3, 0.06, 0.05)
					_tube(br, [0.05 * (1.0 - f) + 0.015, 0.03, 0.018, 0.01], 2)
					var segs := br.size() - 1
					for q in segs:   # sprays overlapping along the branch, drooping at the tips
						var along: Vector3 = (br[q + 1] - br[q]).normalized() + Vector3(0, -0.15, 0)
						for roll in [-0.45, 0.45]:   # two layers, rolled apart: no gaps from the side
							_flat_card(br[q], along, reach / segs * 2.0, reach / segs * 1.7 + 0.45, roll + rng.randf_range(-0.2, 0.2), _leaf_tint() * Color(0.9, 0.95, 0.9))
				y += (0.42 if not young else 0.28) * rng.randf_range(0.85, 1.15)
				whorl += 1
			for c in 3:   # the leader at the top
				_card(Vector3(0, ht - 0.9, 0), Vector3(rng.randf_range(-0.2, 0.2), 1, rng.randf_range(-0.2, 0.2)), 1.2, 0.8, _leaf_tint())
		"pine_gen":   # Scots-pine-ish: long bare trunk, an umbrella crown of upward needle clumps
			rng.seed = 505
			var ht := 13.0
			var trunk := _limb(Vector3.ZERO, Vector3(0.04, 1, 0.0), ht * 0.78, 8, 0.0, 0.035)
			_tube(trunk, [0.3, 0.27, 0.24, 0.21, 0.18, 0.15, 0.12, 0.09, 0.06], 0)
			var top: Vector3 = trunk[trunk.size() - 1]
			crown_c = top + Vector3(0, 0.6, 0)
			for i in 14:
				var a := TAU * i * 0.382 + rng.randf_range(-0.2, 0.2)   # golden-angle spread
				var at: Vector3 = trunk[5 + i % 4]
				var limb := _limb(at, Vector3(cos(a), rng.randf_range(0.35, 0.8), sin(a)), rng.randf_range(1.6, 2.6), 4, 0.02, 0.2)
				_tube(limb, [0.09, 0.07, 0.05, 0.035, 0.02], 1)
				for j in range(2, limb.size()):
					for c in 4:   # needle clumps standing up + flat sprays along the limb
						_card(limb[j] + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)), Vector3(rng.randf_range(-0.8, 0.8), 1, rng.randf_range(-0.8, 0.8)), rng.randf_range(1.5, 2.1), rng.randf_range(1.2, 1.7), _leaf_tint() * Color(0.92, 0.95, 0.88))
					_flat_card(limb[j - 1], limb[j] - limb[j - 1], 1.6, 1.4, rng.randf_range(-0.4, 0.4), _leaf_tint())
			for c in 6:
				_card(top + Vector3(rng.randf_range(-0.6, 0.6), 0.2, rng.randf_range(-0.6, 0.6)), Vector3(rng.randf_range(-0.4, 0.4), 1, rng.randf_range(-0.4, 0.4)), 1.3, 1.0, _leaf_tint())

func _kind_mats(kind: String) -> Array:
	if kind.begins_with("broadleaf"):
		return [_bark("bark_brown_02", Color(0.95, 0.9, 0.85)), _leaves("leaf_card_broad.png", Color(0.86, 0.9, 0.78))]
	return [_bark("pine_bark", Color(1, 0.95, 0.9)), _leaves("leaf_card_needle.png", Color(1, 1, 1))]

# ---------------------------------------------------------------- meshing
func _make(kind: String) -> void:
	_grow(kind)
	var mats := _kind_mats(kind)
	var root := Node3D.new()
	root.name = kind
	var counts := []
	for li in 4:
		var am := ArrayMesh.new()
		# bark
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var sides: int = LOD_SIDES[li]
		for tb in bark_tubes:
			if int(tb[2]) > (2 if li == 0 else (1 if li < 3 else 0)):
				continue   # thin twigs drop out of the far LODs
			_add_tube(st, tb[0], tb[1], sides)
		st.generate_tangents()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays())
		am.surface_set_material(0, mats[0])
		# leaves: keep a share of the cards and grow them to cover
		var keep: float = LOD_CARDS[li]
		var grow := 1.0 / sqrt(keep)
		var sl := SurfaceTool.new()
		sl.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 0
		var r2 := RandomNumberGenerator.new()
		r2.seed = 9
		for c in cards:
			if r2.randf() > keep:
				continue
			_add_card(sl, c, grow)
			n += 1
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sl.commit_to_arrays())
		am.surface_set_material(1, mats[1])
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.name = "%sLOD%d" % [kind, li]
		root.add_child(mi)
		mi.owner = root
		counts.append(am.get_faces().size() / 3)
	var ps := PackedScene.new()
	ps.pack(root)
	var path := "%s/%s.scn" % [OUT, kind]
	var err := ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	print("TREE %s tris=%s cards=%d -> %s err=%d" % [kind, str(counts), cards.size(), path, err])
	root.free()

func _add_tube(st: SurfaceTool, pts: Array, radii: Array, sides: int) -> void:
	var n := pts.size()
	var vlen := 0.0
	var prev_side := Vector3.RIGHT
	for i in n - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var d0: Vector3 = ((pts[mini(i + 1, n - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var d1: Vector3 = ((pts[mini(i + 2, n - 1)] as Vector3) - p0).normalized()
		var r0: float = radii[mini(i, radii.size() - 1)]
		var r1: float = radii[mini(i + 1, radii.size() - 1)]
		var s0 := d0.cross(prev_side).cross(d0).normalized()
		if s0.length() < 0.5:
			s0 = d0.cross(Vector3.FORWARD).normalized()
		var s1 := d1.cross(s0).cross(d1).normalized()
		prev_side = s0
		var seg := p0.distance_to(p1)
		var v0 := vlen
		vlen += seg / (TAU * maxf(0.05, r0)) * 2.0
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var q := [[a0, p0, d0, s0, r0, v0], [a1, p0, d0, s0, r0, v0], [a1, p1, d1, s1, r1, vlen], [a0, p1, d1, s1, r1, vlen]]
			var vv := []
			for e in q:
				var ax: Vector3 = e[2]
				var nrm: Vector3 = (e[3] as Vector3).rotated(ax, e[0])
				vv.append([(e[1] as Vector3) + nrm * float(e[4]), nrm, Vector2(float(e[0]) / TAU * 2.0, e[5])])
			for t in [0, 2, 1, 0, 3, 2]:
				st.set_normal(vv[t][1])
				st.set_uv(vv[t][2])
				st.add_vertex(vv[t][0])

func _add_card(st: SurfaceTool, c: Array, grow: float) -> void:
	var base: Vector3 = c[0]
	var up: Vector3 = (c[1] as Vector3) * grow
	var side: Vector3 = (c[2] as Vector3) * grow
	var tint: Color = c[3]
	var corners := [base - side, base + side, base + side + up, base - side + up]
	var uvs := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for t in [0, 1, 2, 0, 2, 3]:
		var p: Vector3 = corners[t]
		var nrm := ((p - crown_c).normalized() + Vector3(0, 0.35, 0)).normalized()   # crown-shaped shading
		st.set_color(tint)
		st.set_normal(nrm)
		st.set_uv(uvs[t])
		st.add_vertex(p)
