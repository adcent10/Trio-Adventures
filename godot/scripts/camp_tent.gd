# CampTent (Ebain 11/30: "make the tents 3D"): a canvas A-frame tent built in code, in the colours of Ebain's tent art
# (Skorn's green, Lykor's purple). Front flaps tied back so you see the dark inside and a bedroll, poles at both
# ends + a ridge pole, guy ropes to wooden stakes, a groundsheet. Canvas = Poly Haven rough_linen (CC0), tinted.
#   CampTent.build(parent, pos, face_toward, Color("#4f7a3c"))  → the tent's root Node3D (front faces face_toward)
class_name CampTent
extends RefCounted

const LEN := 3.0     # front to back
const HALF_W := 1.25 # ridge to eave, across
const H := 1.85      # ridge height

static func build(parent: Node, pos: Vector3, face_toward: Vector3, color: Color) -> Node3D:
	var root := Node3D.new()
	root.name = "CampTent"
	parent.add_child(root)
	root.global_position = pos
	var d := face_toward - pos
	d.y = 0.0
	root.rotation.y = atan2(d.x, d.z)   # local +z = the front (door side)
	var canvas := Models.mat("rough_linen", 1.2, color)
	canvas = canvas.duplicate()
	canvas.cull_mode = BaseMaterial3D.CULL_DISABLED
	canvas.roughness = 0.95
	var inner := Util.mat(color.darkened(0.78), 1.0)
	inner.cull_mode = BaseMaterial3D.CULL_DISABLED
	var z0 := -LEN / 2.0
	var z1 := LEN / 2.0
	# the two roof panels, sagging a little between the poles
	for side in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var seg := 8
		for i in seg:
			var za := lerpf(z0, z1, float(i) / seg)
			var zb := lerpf(z0, z1, float(i + 1) / seg)
			var sa := sin(PI * float(i) / seg) * 0.07
			var sb := sin(PI * float(i + 1) / seg) * 0.07
			var top_a := Vector3(0, H - sa, za)
			var top_b := Vector3(0, H - sb, zb)
			var bot_a := Vector3(side * HALF_W, 0.05, za)
			var bot_b := Vector3(side * HALF_W, 0.05, zb)
			var mid_a := (top_a + bot_a) * 0.5 + Vector3(-side * sa * 0.6, -sa * 0.4, 0)
			var mid_b := (top_b + bot_b) * 0.5 + Vector3(-side * sb * 0.6, -sb * 0.4, 0)
			_quad(st, top_a, top_b, mid_b, mid_a, Vector2(za, 0), Vector2(zb, 0), Vector2(zb, 0.5), Vector2(za, 0.5))
			_quad(st, mid_a, mid_b, bot_b, bot_a, Vector2(za, 0.5), Vector2(zb, 0.5), Vector2(zb, 1.1), Vector2(za, 1.1))
		st.generate_normals()
		st.set_material(canvas)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		root.add_child(mi)
	# back wall (closed) and the front: a dark doorway, flaps tied back to each side
	_tri(root, Vector3(-HALF_W, 0.05, z0), Vector3(HALF_W, 0.05, z0), Vector3(0, H, z0), canvas)
	_tri(root, Vector3(-HALF_W * 0.92, 0.04, z1 - 0.06), Vector3(HALF_W * 0.92, 0.04, z1 - 0.06), Vector3(0, H * 0.96, z1 - 0.06), inner)
	for side in [-1.0, 1.0]:   # each flap: a narrow triangle folded back against the roof, a tie at its middle
		var a := Vector3(0, H, z1)
		var b := Vector3(side * HALF_W, 0.05, z1)
		var c := Vector3(side * HALF_W * 0.55, 0.05, z1 + 0.18)
		_tri(root, a, b, c, canvas)
		var tie := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.025; tm.bottom_radius = 0.025; tm.height = 0.12
		tie.mesh = tm
		tie.material_override = Util.mat(Color(0.55, 0.45, 0.3), 0.9)
		tie.position = (a + b + c) / 3.0 + Vector3(0, 0, 0.03)
		root.add_child(tie)
	# groundsheet + a bedroll inside
	var gs := Util.mat(color.darkened(0.55), 0.95)
	Models.block(root, Vector3(0, 0.012, 0), Vector3(HALF_W * 2.15, 0.02, LEN + 0.15), gs)
	var bed := MeshInstance3D.new()
	var bm := CapsuleMesh.new()
	bm.radius = 0.24; bm.height = 1.9
	bed.mesh = bm
	bed.material_override = Util.mat(Color(0.55, 0.22, 0.12), 0.9)
	bed.rotation = Vector3(PI / 2.0, 0, 0)
	bed.scale = Vector3(1.0, 1.0, 0.45)
	bed.position = Vector3(0.25, 0.12, -0.15)
	root.add_child(bed)
	# poles: front + back uprights, the ridge pole poking out a bit
	var wood := Util.mat(Color(0.36, 0.25, 0.15), 0.85)
	for z in [z0 - 0.02, z1 + 0.02]:
		_pole(root, Vector3(0, 0, z), Vector3(0, H + 0.12, z), 0.035, wood)
	_pole(root, Vector3(0, H + 0.03, z0 - 0.12), Vector3(0, H + 0.03, z1 + 0.12), 0.03, wood)
	# guy ropes from the pole tops out to stakes, and stakes along the eaves
	var rope := Util.mat(Color(0.82, 0.76, 0.62), 0.9)
	for z in [z0, z1]:
		var top := Vector3(0, H + 0.1, z + signf(z) * 0.02)
		var stake := Vector3(0, 0.0, z + signf(z) * 1.25)
		_pole(root, top, stake + Vector3(0, 0.12, 0), 0.008, rope)
		_stake(root, stake, wood)
	for side in [-1.0, 1.0]:
		for z in [z0 + 0.15, 0.0, z1 - 0.15]:
			var eave := Vector3(side * HALF_W, 0.06, z)
			var stake := Vector3(side * (HALF_W + 0.4), 0.0, z)
			_pole(root, eave, stake + Vector3(0, 0.1, 0), 0.006, rope)
			_stake(root, stake, wood)
	return root

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	for v in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		st.set_uv(v[1])
		st.add_vertex(v[0])

static func _tri(root: Node3D, a: Vector3, b: Vector3, c: Vector3, m: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [c, Vector2(0.5, 0)]]:
		st.set_uv(v[1] * 2.0)
		st.add_vertex(v[0])
	st.generate_normals()
	st.set_material(m)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	root.add_child(mi)

static func _pole(root: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r; cm.bottom_radius = r; cm.height = a.distance_to(b)
	cm.radial_segments = 6
	mi.mesh = cm
	mi.material_override = m
	root.add_child(mi)
	var mid := (a + b) * 0.5
	var up := (b - a).normalized()
	var x := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	mi.transform = Transform3D(Basis(x, up, x.cross(up)), mid)

static func _stake(root: Node3D, p: Vector3, m: Material) -> void:
	Models.block(root, p + Vector3(0, 0.07, 0), Vector3(0.04, 0.16, 0.04), m)
