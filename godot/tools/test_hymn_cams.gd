# Checks every fixed camera shot of the Hymn of Metocin Mattias music video (summit_musical.gd) against the Summit's
# sculpted terrain and collision: every camera at least TERRAIN_CLEAR m above the ground under it, nothing but air
# between the lens and what it's aimed at (the last 8 m don't count), and no collision shape (the tower, walls,
# boulders) touching the lens. Tracking shots ride along with the trio on the flat floor and aren't checked.
#   godot --headless --path godot --audio-driver Dummy --script res://tools/test_hymn_cams.gd  → "HYMN CAMS: ALL OK"
extends SceneTree

const SAMPLES := 16
const TERRAIN_CLEAR := 0.5

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	change_scene_to_file("res://summit.tscn")
	for i in 40:
		await process_frame
	var lv := current_scene
	for i in 3:
		await physics_frame
	var cm: Node = load("res://scripts/summit_musical.gd").new()   # (loaded late: it uses the Game autoload)
	cm.lv = lv
	cm._build_shots()
	var terr = lv.get("terrain3d")
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 0.6
	var bad := 0
	var checked := 0
	for si in cm.shots.size():
		var s: Dictionary = cm.shots[si]
		if s["track"]:
			continue
		checked += 1
		var msg := ""
		for k in SAMPLES + 1:
			var u := float(k) / SAMPLES
			var p: Vector3 = s["p0"].lerp(s["p1"], u)
			var l: Vector3 = s["l0"].lerp(s["l1"], u)
			if terr != null:
				var gy: float = terr.data.get_height(p)
				if not is_nan(gy) and p.y - gy < TERRAIN_CLEAR:
					msg = "camera %.1f m from the ground at %s" % [p.y - gy, p]
					break
				var n := int(p.distance_to(l) / 0.5)
				for j in range(1, n):
					var q := p.lerp(l, float(j) / n)
					if q.distance_to(l) < 8.0:
						break
					var qy: float = terr.data.get_height(q)
					if not is_nan(qy) and qy > q.y + 0.3:
						msg = "TERRAIN BLOCKS the aim at %s (ground %.1f over the line)" % [q, qy - q.y]
						break
				if msg != "":
					break
			var pq := PhysicsShapeQueryParameters3D.new()
			pq.shape = ball
			pq.transform = Transform3D(Basis(), p)
			if not space.intersect_shape(pq, 1).is_empty():
				msg = "lens inside a collision shape at %s" % p
				break
		if msg != "":
			bad += 1
			print("BAD SHOT %d  t %.1f-%.1f  %s" % [si, s["t0"], s["t1"], msg])
	print("shots: %d (%d fixed checked)" % [cm.shots.size(), checked])
	print("HYMN CAMS: ALL OK" if bad == 0 else "HYMN CAMS: %d BAD" % bad)
	cm.free()
	quit()
