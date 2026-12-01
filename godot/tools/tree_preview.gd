extends SceneTree
# Side-by-side picture of merged trees (assets/models/trees/merged/*.scn) in daylight, to judge them.
#   PREVIEW_TREES=a,b,c PREVIEW_LOD=0 SHOT=/tmp/trees.png xvfb-run ... godot --path godot ... --script res://tools/tree_preview.gd
# Each tree is scaled to 9 m tall. PREVIEW_LOD picks which LOD mesh to show (0..3).

var frame := 0

func _initialize() -> void:
	var names: PackedStringArray = OS.get_environment("PREVIEW_TREES").split(",")
	var lod := int(OS.get_environment("PREVIEW_LOD")) if OS.has_environment("PREVIEW_LOD") else 0
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.75, 0.9)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.62, 0.65)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	w.add_child(sun)
	sun.look_at_from_position(Vector3.ZERO, Vector3(-0.5, -0.8, -0.4), Vector3.UP)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.3, 0.42, 0.2)
	ground.material_override = gm
	w.add_child(ground)
	var gap := 10.0
	var x0 := -gap * (names.size() - 1) / 2.0
	for i in names.size():
		var ps: PackedScene = load("res://assets/models/trees/merged/%s.scn" % names[i])
		if ps == null:
			continue
		var inst := ps.instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			if not mi.name.ends_with("LOD%d" % lod):
				continue
			var m: MeshInstance3D = mi.duplicate()
			var h := maxf(0.1, m.mesh.get_aabb().size.y)
			m.scale = Vector3.ONE * (9.0 / h)
			m.position = Vector3(x0 + i * gap, 0, 0)
			w.add_child(m)
		inst.free()
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.look_at_from_position(Vector3(0, 6, gap * names.size() * 0.42 + 4), Vector3(0, 4.5, 0), Vector3.UP)
	cam.current = true

func _process(_d: float) -> bool:
	frame += 1
	if frame == 30:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("SHOT") if OS.has_environment("SHOT") else "/tmp/trees.png")
		print("PREVIEW saved")
		quit()
	return false
