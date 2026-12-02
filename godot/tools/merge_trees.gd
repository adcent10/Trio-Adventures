extends SceneTree
# Turns each tree .glb (dozens to hundreds of separate meshes) into ONE mesh with one surface per material, plus
# simplified LODs, saved as assets/models/trees/merged/<name>.scn: root Node3D with children <name>LOD0..LOD3.
# Why: Terrain3D's instancer is a MultiMesh, so it only draws one mesh per asset (it was showing the first leaf
# mesh only). Leaf/twig materials with an alpha channel get alpha scissor (not blend) and no back-face culling.
# Run: godot --headless --path godot --script res://tools/merge_trees.gd   (re-run after changing a tree .glb)

# oak_tree left out: 625 tiny leaf pieces, the simplifier can't get it under ~190k triangles (too heavy to instance)
const TREES := ["silver_birch", "olive_tree", "scots_pine", "norway_spruce", "dead_quiver_trunk"]
const OUT := "res://assets/models/trees/merged"
const LOD_TARGETS := [1.0, 0.35, 0.12, 0.04]   # share of the full triangle count each LOD aims for
const LEAF_TARGETS := [1.0, 0.7, 0.45, 0.22]  # leaves are real geometry (no alpha cards): simplify them gently
const MAX_LOD0_TRIS := 60000                   # heavier trees (the oak is 213k) get a simplified LOD0 too

# MERGE_SRC=res://_phtrees MERGE_LIST=a,b MERGE_MAX=25000: merge other sources (e.g. Poly Haven .gltf downloads,
# res://<src>/<name>/<name>_1k.gltf) instead of the default list, with a different LOD0 triangle budget.
var src_dir := ""
var max_lod0 := MAX_LOD0_TRIS

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var list: Array = TREES
	if OS.has_environment("MERGE_LIST"):
		list = Array(OS.get_environment("MERGE_LIST").split(","))
		src_dir = OS.get_environment("MERGE_SRC")
	if OS.has_environment("MERGE_MAX"):
		max_lod0 = int(OS.get_environment("MERGE_MAX"))
	for n in list:
		_merge(n)
	quit()

func _fix_material(m: Material) -> Material:
	if not (m is BaseMaterial3D):
		return m
	var d: BaseMaterial3D = m.duplicate()
	var tex: Texture2D = d.albedo_texture
	var lname := String(d.resource_name).to_lower()
	var has_alpha := false
	if tex:
		var img := tex.get_image()
		if img:
			if img.is_compressed():
				img.decompress()
			has_alpha = img.detect_alpha() != Image.ALPHA_NONE
	if has_alpha or "foliage" in lname or "twig" in lname or "leaf" in lname:
		if has_alpha:
			d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			d.alpha_scissor_threshold = 0.5
			d.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_OFF
		d.cull_mode = BaseMaterial3D.CULL_DISABLED
	return d

func _merge(n: String) -> void:
	var src := "res://assets/models/trees/%s.glb" % n
	if src_dir != "":
		src = "%s/%s/%s_1k.gltf" % [src_dir, n, n]
	if not ResourceLoader.exists(src):
		print("MERGE skip ", n)
		return
	var scene: Node3D = load(src).instantiate()
	root.add_child(scene)   # so global transforms work
	var by_mat := {}        # original material -> SurfaceTool
	var order := []
	for mi: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		var xf := Transform3D.IDENTITY   # not inside the tree yet in _init, so walk up by hand
		var nd: Node = mi
		while nd != scene and nd is Node3D:
			xf = (nd as Node3D).transform * xf
			nd = nd.get_parent()
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var m: Material = mi.get_active_material(s)
			if not by_mat.has(m):
				var st := SurfaceTool.new()
				by_mat[m] = st
				order.append(m)
			by_mat[m].append_from(mi.mesh, s, xf)
	var im := ImporterMesh.new()
	var lod0_tris := 0
	for m in order:
		var st: SurfaceTool = by_mat[m]
		st.index()
		var arr := st.commit_to_arrays()
		if arr[Mesh.ARRAY_NORMAL] == null:
			st.generate_normals()
			arr = st.commit_to_arrays()
		lod0_tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, _fix_material(m), str(m.resource_name) if m else "")
	im.generate_lods(25.0, 60.0, [])
	var out_root := Node3D.new()
	out_root.name = n
	var lod_tris := []
	var scale0 := minf(1.0, float(max_lod0) / maxf(1.0, lod0_tris))
	for li in LOD_TARGETS.size():
		var mesh := ArrayMesh.new()
		var tris := 0
		for s in im.get_surface_count():
			var arr: Array = im.get_surface_arrays(s)
			var sname := im.get_surface_name(s).to_lower()
			var leafy := "foliage" in sname or "leaf" in sname or "needle" in sname
			var target := float((LEAF_TARGETS if leafy else LOD_TARGETS)[li]) * scale0
			if target < 0.999:
				# pick the generated LOD closest to the target share (LODs are listed from detailed to coarse)
				var full: int = (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size()
				var want := full * target
				var best: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				for k in im.get_surface_lod_count(s):
					var idx := im.get_surface_lod_indices(s, k)
					if absf(idx.size() - want) < absf(best.size() - want):
						best = idx
				arr = _compact(arr, best)
			tris += (arr[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(s, im.get_surface_material(s))
			mesh.surface_set_name(s, im.get_surface_name(s))
		lod_tris.append(tris)
		var mi := MeshInstance3D.new()
		mi.name = "%sLOD%d" % [n, li]
		mi.mesh = mesh
		out_root.add_child(mi)
		mi.owner = out_root
	var ps := PackedScene.new()
	ps.pack(out_root)
	var path := "%s/%s.scn" % [OUT, n]
	var err := ResourceSaver.save(ps, path, ResourceSaver.FLAG_COMPRESS)
	print("MERGE %s surfaces=%d tris=%s -> %s err=%d" % [n, im.get_surface_count(), str(lod_tris), path, err])
	out_root.free()
	scene.queue_free()

# keep only the vertices a simplified index list still uses (smaller files)
func _compact(arr: Array, idx: PackedInt32Array) -> Array:
	var remap := {}
	var used := PackedInt32Array()
	var new_idx := PackedInt32Array()
	new_idx.resize(idx.size())
	for i in idx.size():
		var v: int = idx[i]
		if not remap.has(v):
			remap[v] = used.size()
			used.append(v)
		new_idx[i] = remap[v]
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	for a in Mesh.ARRAY_MAX:
		var src = arr[a]
		if src == null or a == Mesh.ARRAY_INDEX:
			continue
		var per := 1
		if a == Mesh.ARRAY_TANGENT:
			per = 4
		var n_src: int = src.size()
		var verts: int = (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
		if n_src != verts * per:
			continue   # skip odd formats (custom/bones) rather than guess
		var dst = src.duplicate()
		dst.resize(used.size() * per)
		for j in used.size():
			for c in per:
				dst[j * per + c] = src[used[j] * per + c]
		out[a] = dst
	out[Mesh.ARRAY_INDEX] = new_idx
	return out
