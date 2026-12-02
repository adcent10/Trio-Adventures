# Bushes3D (Ebain 11/30: "make the bushes around everywhere 3D", CC0): every "bush_*" card becomes a real Poly Haven
# shrub (CC0). level.gd card() hands the spot over here; one MultiMesh per shrub variant per area, so 100+ bushes
# cost a handful of draw calls. Each Poly Haven file holds several bushes side by side (_a, _b, ...): each is a variant.
# bush_spots (the walk-through rustle) still comes from card().
class_name Bushes3D
extends RefCounted

const ON := true
# card → [model, node name] variants. bush_big gets the big rooibos ones.
const KINDS := {
	"bush_1": [["shrub_02", "shrub_02_a"], ["shrub_02", "shrub_02_b"], ["shrub_02", "shrub_02_d"]],
	"bush_2": [["shrub_03", "shrub_03_a"], ["shrub_03", "shrub_03_b"], ["shrub_03", "shrub_03_c"], ["shrub_03", "shrub_03_d"]],
	"bush_3": [["wild_rooibos_bush", "wild_rooibos_bush_c"], ["wild_rooibos_bush", "wild_rooibos_bush_d"], ["shrub_02", "shrub_02_c"]],
	"bush_big": [["wild_rooibos_bush", "wild_rooibos_bush_a"], ["wild_rooibos_bush", "wild_rooibos_bush_b"], ["shrub_02", "shrub_02_c"]],
}
const SIZE := 0.8   # 3D shrub height vs the card's (cards had air above the leaves)

static var _mesh := {}    # "model/node" → [Mesh, height]

static func available() -> bool:
	return ON and ResourceLoader.exists("res://assets/models/shrub_02/shrub_02.gltf")

# Called from Level.card(). Returns false when it can't (the card is drawn as before).
static func add(lv: Node, card_name: String, height: float, pos: Vector3) -> bool:
	var vs: Array = KINDS.get(card_name, KINDS["bush_1"] if card_name.begins_with("bush") else [])
	if vs.is_empty() or not available():
		return false
	var h := absi(hash(Vector2i(int(pos.x * 13.0), int(pos.z * 13.0))))
	var v: Array = vs[h % vs.size()]
	var m := _shrub(v[0], v[1])
	if m.is_empty():
		return false
	var sc: float = height * SIZE / maxf(0.05, float(m[1])) * (0.9 + float(h % 21) / 100.0)
	var xf := Transform3D(Basis(Vector3.UP, float(h % 628) / 100.0).scaled(Vector3(sc, sc, sc)), pos + Vector3(0, -0.03, 0))
	var q: Dictionary = lv.get_meta("bush3d_q", {})
	var k: String = v[0] + "/" + v[1]
	if not q.has(k):
		q[k] = []
	q[k].append(xf)
	if not lv.has_meta("bush3d_q"):
		lv.set_meta("bush3d_q", q)
		_flush.call_deferred(lv)
	return true

static func _flush(lv: Node) -> void:
	if not is_instance_valid(lv) or not lv.has_meta("bush3d_q"):
		return
	var q: Dictionary = lv.get_meta("bush3d_q")
	lv.remove_meta("bush3d_q")
	for k in q:
		var parts: PackedStringArray = String(k).split("/")
		var m := _shrub(parts[0], parts[1])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m[0]
		mm.instance_count = q[k].size()
		for i in q[k].size():
			mm.set_instance_transform(i, q[k][i])
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Bushes_" + parts[1]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if Game.quality >= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lv.add_child(mmi)

static func _shrub(model: String, node_name: String) -> Array:
	var k := model + "/" + node_name
	if _mesh.has(k):
		return _mesh[k]
	_mesh[k] = []
	var p := "res://assets/models/%s/%s.gltf" % [model, model]
	if not ResourceLoader.exists(p):
		return []
	var root: Node = (load(p) as PackedScene).instantiate()
	var mi := root.find_child(node_name, true, false) as MeshInstance3D
	if mi == null:
		for c in root.find_children("*", "MeshInstance3D", true, false):
			if c.name.begins_with(node_name):
				mi = c
				break
	if mi == null or mi.mesh == null:
		root.free()
		return []
	# bake the node's rotation/scale (not its spot in the file) into one mesh; leaves as alpha scissor (no sorting)
	var b := mi.global_transform.basis if mi.is_inside_tree() else _basis_to_root(mi)
	var am := ArrayMesh.new()
	for s in mi.mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.append_from(mi.mesh, s, Transform3D(b, Vector3.ZERO))
		var mat: Material = mi.get_active_material(s)
		if mat is BaseMaterial3D:
			mat = mat.duplicate()
			if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.4
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER   # dither out right in front of the camera,
			mat.distance_fade_min_distance = 2.5                                 # like the old cards' fade_near
			mat.distance_fade_max_distance = 6.0
		st.set_material(mat)
		st.commit(am)
	var aabb := am.get_aabb()
	_mesh[k] = [am, aabb.size.y]
	root.free()
	return _mesh[k]

static func _basis_to_root(n: Node) -> Basis:
	var b := Basis()
	var cur := n
	while cur is Node3D:
		b = (cur as Node3D).basis * b
		cur = cur.get_parent()
	return b
