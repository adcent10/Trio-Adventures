# Checks every camera shot of the Diddy Chud music video (pass_musical.gd) against the Pass's rocks: a camera
# inside a rock (or closer than MIN_CLEAR m to one) shows the canyon half see-through (Ebain 11/28).
# Since the 12/01 rebuild it also checks the sculpted terrain: every camera at least TERRAIN_CLEAR m above the ground
# under it, and nothing but air between the lens and what the shot is aimed at (TERRAIN BLOCKS).
#   godot --headless --path godot --script res://tools/test_chud_cams.gd   → "CHUD CAMS: ALL OK" or the bad shots
extends SceneTree

const MIN_CLEAR := 0.8
const SAMPLES := 12
const BACK_NEAR := 12.0   # m: seeing a rock's back this close = inside it or behind a cliff face
const TERRAIN_CLEAR := 0.5   # m: camera above the Terrain3D ground under it (the floor is flat, low hero shots are fine)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	change_scene_to_file("res://pass.tscn")
	for i in 30:
		await process_frame
	var lv := current_scene
	print("scene loaded: ", lv)
	# give every rock real (trimesh) collision on a layer of its own, so rays can find its surface
	var n_rocks := 0
	for mi in lv.find_children("*", "MeshInstance3D", true, false):
		var p: Node = mi
		var is_rock := false
		while p != null and p != lv:
			if String(p.name).begins_with("rock_") or String(p.scene_file_path).contains("/rock_"):
				is_rock = true
				break
			p = p.get_parent()
		if not is_rock:
			continue
		var body := StaticBody3D.new()
		body.collision_layer = 1 << 19
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.set_faces((mi as MeshInstance3D).mesh.get_faces())
		shape.backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
		n_rocks += 1
	print("collision added")
	for i in 3:
		await physics_frame
	var cm: Node = load("res://scripts/pass_musical.gd").new()   # (loaded late: it uses the Game autoload)
	cm.lv = lv
	cm._build_shots()
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	var dirs: Array = []
	for d in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
			Vector3(1, 1, 1), Vector3(-1, 1, 1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
			Vector3(1, -1, 1), Vector3(-1, -1, 1), Vector3(1, -1, -1), Vector3(-1, -1, -1)]:
		dirs.append((d as Vector3).normalized())
	var terr = lv.get("terrain3d")
	var bad := 0
	for si in cm.shots.size():
		var s: Dictionary = cm.shots[si]
		var worst := 1e9
		var inside := false
		var worst_p := Vector3.ZERO
		for k in SAMPLES + 1:
			var u := float(k) / SAMPLES
			var p: Vector3 = s["p0"].lerp(s["p1"], u)
			var backs := 0
			for d in dirs:
				var q := PhysicsRayQueryParameters3D.create(p, p + d * 40.0, 1 << 19)
				q.hit_back_faces = true
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					continue
				var dist := p.distance_to(hit["position"])
				if (hit["normal"] as Vector3).dot(d) > 0.0 and dist < BACK_NEAR:
					backs += 1   # the back of a rock: the camera is inside it or behind a one-sided cliff face
				if dist < worst:
					worst = dist
					worst_p = p
			if backs >= 1:
				inside = true
				worst_p = p
		if terr != null:   # the sculpted canyon: under the lens, or in the way of the aim
			var tmsg := ""
			for k in SAMPLES + 1:
				var u := float(k) / SAMPLES
				var p: Vector3 = s["p0"].lerp(s["p1"], u)
				var l: Vector3 = s["l0"].lerp(s["l1"], u)
				var gy: float = terr.data.get_height(p)
				if not is_nan(gy) and p.y - gy < TERRAIN_CLEAR:
					tmsg = "camera %.1f m from the ground at %s" % [p.y - gy, p]
					break
				var n := int(p.distance_to(l) / 0.5)
				for j in range(1, n):
					var q := p.lerp(l, float(j) / n)
					if q.distance_to(l) < 8.0:   # (the last few m are the target's own surface, e.g. a volcano rim)
						break
					var qy: float = terr.data.get_height(q)
					if not is_nan(qy) and qy > q.y + 0.3:
						tmsg = "TERRAIN BLOCKS the aim at %s (ground %.1f over the line)" % [q, qy - q.y]
						break
				if tmsg != "":
					break
			if tmsg != "":
				bad += 1
				print("BAD SHOT %d  t %.1f-%.1f  %s" % [si, s["t0"], s["t1"], tmsg])
				continue
		if inside or worst < MIN_CLEAR:
			bad += 1
			print("BAD SHOT %d  t %.1f-%.1f  %s  at %s  (clearance %.2f m)" % [si, s["t0"], s["t1"],
				"INSIDE/BEHIND A ROCK" if inside else "too close", worst_p, worst])
	print("rocks checked: %d, shots: %d" % [n_rocks, cm.shots.size()])
	print("CHUD CAMS: ALL OK" if bad == 0 else "CHUD CAMS: %d BAD" % bad)
	cm.free()
	quit()
