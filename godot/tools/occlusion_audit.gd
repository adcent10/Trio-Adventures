extends SceneTree
# Camera occlusion audit (Asar 12/01). Loads an area, then for a grid of standable spots x 8 camera angles works out
# where the camera sits (same maths as Level._update_camera), runs the area's own wall fade, and lists anything still
# drawn between the camera and the party: things the fade skips (billboard cards, MultiMeshes, Sprite3D/Label3D,
# meshes over 90 m, "no_fade" ones) and Terrain3D ridges the camera pull-in missed.
#   godot --headless --path . --script res://tools/occlusion_audit.gd -- res://village.tscn
# Prints "OCC <area> <node path> hits=<n> e.g. at <spot> yaw <deg>" for the worst offenders, then "OCC DONE".

var scene := ""

func _initialize() -> void:
	scene = OS.get_environment("OCC_SCENE")
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".tscn"):
			scene = a
	_go()

func _go() -> void:
	await process_frame
	var g = root.get_node("Game")
	g.goto(scene)
	await create_timer(0.5).timeout
	var t0 := Time.get_ticks_msec()
	while current_scene == null or not ("party" in current_scene) or current_scene.party.is_empty():
		await process_frame
		if Time.get_ticks_msec() - t0 > 60000:
			print("OCC no party"); quit(); return
	print("OCC loaded ", Time.get_ticks_msec())
	await create_timer(1.5).timeout
	var lv = current_scene
	lv.busy = true
	for u in lv.party:
		u.set_physics_process(false)
	var b: Rect2 = lv.bounds
	if b.size == Vector2.ZERO:
		var p0: Vector3 = lv.leader.global_position
		b = Rect2(p0.x - 40, p0.z - 40, 80, 80)
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	var spots: Array = []
	var step := maxf(3.0, sqrt(b.size.x * b.size.y / 220.0))
	var x := b.position.x + step * 0.5
	while x < b.end.x:
		var z := b.position.y + step * 0.5
		while z < b.end.y:
			var y := _floor(lv, space, Vector3(x, 0, z))
			if not is_nan(y):
				spots.append(Vector3(x, y, z))
			z += step
		x += step
	_cache(lv)
	print("OCC geometry=%d spots=%d" % [_geo.size(), spots.size()])
	print("OCC spots ready ", Time.get_ticks_msec())
	var hits := {}     # path -> [count, example]
	var tests := 0
	var blocked := 0
	for s in spots:
		lv.leader.global_position = s
		lv.cam_target = s
		lv.focus_override = null
		for k in 8:
			var yaw: float = k * TAU / 8.0
			lv.yaw = yaw
			lv.target_yaw = yaw
			lv._update_camera(0.0)
			lv._cam_arm = 1.0
			lv._cam_lift = 0.0
			for _i in 4:
				lv._update_camera(1.0)   # settle the terrain pull-in / lift
			lv._occ_t = 0.0
			lv._occ_collect_t = 0.0 if tests == 0 else 999.0
			lv._fade_occluders(0.0)
			var from: Vector3 = lv.cam.global_position
			var to: Vector3 = s + Vector3(0, lv.cam_look_h, 0)
			tests += 1
			var any := false
			for n in _blockers(lv, from, to):
				var key := str(lv.get_path_to(n))
				if not hits.has(key):
					hits[key] = [0, "%s yaw %d" % [str(s.snapped(Vector3.ONE * 0.1)), int(rad_to_deg(yaw))], n.get_class()]
				hits[key][0] += 1
				any = true
			if lv.terrain3d != null:
				for i in range(1, 12):
					var p := to.lerp(from, i / 12.0)
					var h: float = lv.terrain3d.data.get_height(p)
					if not is_nan(h) and h > p.y + 0.3:
						var key2 := "TERRAIN"
						if not hits.has(key2):
							hits[key2] = [0, "%s yaw %d" % [str(s.snapped(Vector3.ONE * 0.1)), int(rad_to_deg(yaw))], "Terrain3D"]
						hits[key2][0] += 1
						if OS.get_environment("OCC_LIST") != "":
							print("OCC terrain-block at ", s.snapped(Vector3.ONE * 0.1), " yaw ", int(rad_to_deg(yaw)), " arm ", snappedf(lv._cam_arm, 0.01))
						any = true
						break
			if any:
				blocked += 1
	var keys := hits.keys()
	keys.sort_custom(func(a, c): return hits[a][0] > hits[c][0])
	print("OCC %s spots=%d views=%d blocked=%d (%.1f%%)" % [scene, spots.size(), tests, blocked, 100.0 * blocked / maxf(1, tests)])
	for k in keys.slice(0, 25):
		print("OCC   %5d  %-14s %s   e.g. at %s" % [hits[k][0], hits[k][2], k, hits[k][1]])
	print("OCC DONE")
	quit()

# floor height a unit could stand on at p (NaN = no floor / inside something)
func _floor(lv, space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var y := NAN
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 40, p.z), Vector3(p.x, -20, p.z))
	var r := space.intersect_ray(q)
	if not r.is_empty() and (r["normal"] as Vector3).y > 0.7:
		y = (r["position"] as Vector3).y
	if lv.terrain3d != null:
		var h: float = lv.terrain3d.data.get_height(Vector3(p.x, 0, p.z))
		if not is_nan(h) and (is_nan(y) or h > y):
			y = h
	if is_nan(y) or y > 6.0:
		return NAN
	# room for a body: nothing solid between knee and head height
	var sh := SphereShape3D.new()
	sh.radius = 0.35
	var sq := PhysicsShapeQueryParameters3D.new()
	sq.shape = sh
	for hh in [0.6, 1.3]:
		sq.transform = Transform3D(Basis(), Vector3(p.x, y + hh, p.z))
		if not space.intersect_shape(sq, 1).is_empty():
			return NAN
	return y

var _geo: Array = []   # [node, inv, local box, world centre, radius, multimesh transforms or null]

func _cache(lv) -> void:
	_geo.clear()
	for vi in lv.find_children("*", "GeometryInstance3D", true, false):
		var gi := vi as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		var p := gi.get_parent()
		var unit := false
		while p and p != lv:
			if p.has_method("set_view") and "hp" in p:
				unit = true
				break
			p = p.get_parent()
		if unit:
			continue
		var box: AABB = gi.get_aabb()
		var wb: AABB = gi.global_transform * box
		if maxf(wb.size.x, maxf(wb.size.y, wb.size.z)) < 0.6:
			continue
		var mms = null
		if gi is MultiMeshInstance3D:
			var mm: MultiMesh = (gi as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			mms = []
			for i in mm.instance_count:
				mms.append((gi.global_transform * mm.get_instance_transform(i)).affine_inverse())
			box = mm.mesh.get_aabb()
		if gi is SpriteBase3D or gi is Label3D:
			box = AABB(box.position - Vector3(0, 0, 0.1), box.size + Vector3(0, 0, 0.2))
		_geo.append([gi, gi.global_transform.affine_inverse(), box, wb.get_center(), wb.size.length() * 0.5, mms])

# visual things still drawn on the camera -> look-point line (faded / hidden ones and the party don't count)
func _blockers(lv, from: Vector3, to: Vector3) -> Array:
	var out: Array = []
	var mid := (from + to) * 0.5
	var half := from.distance_to(to) * 0.5
	for g in _geo:
		if (g[3] as Vector3).distance_to(mid) > half + float(g[4]):
			continue
		var gi: GeometryInstance3D = g[0]
		if not is_instance_valid(gi) or not gi.visible or gi.transparency > 0.5 or lv._occ_on.has(gi.get_instance_id()):
			continue
		var box: AABB = g[2]
		if g[5] != null:
			for inv in g[5]:
				if box.intersects_segment(inv * from, inv * to):
					out.append(gi)
					break
			continue
		var inv2: Transform3D = g[1]
		if box.intersects_segment(inv2 * from, inv2 * to):
			out.append(gi)
	return out
