extends SceneTree
# Area look-around pictures (Asar 12/02): loads AV_SCENE, then from a few spots takes pictures at 4 camera angles
# into AV_DIR (name_<spot>_<yaw>.png). Needs a real renderer (xvfb + --rendering-driver opengl3).
func _initialize() -> void:
	_go()
func _go() -> void:
	await process_frame
	var g = root.get_node("Game")
	var scene := OS.get_environment("AV_SCENE")
	var dir := OS.get_environment("AV_DIR")
	g.goto(scene)
	await create_timer(0.5).timeout
	while current_scene == null or not ("party" in current_scene) or current_scene.party.is_empty():
		await process_frame
	await create_timer(2.0).timeout
	var lv = current_scene
	lv.busy = true
	var spots: Array = [lv.leader.global_position]
	var b: Rect2 = lv.bounds
	if b.size != Vector2.ZERO:
		for f in ([Vector2(0.3, 0.3), Vector2(0.7, 0.7)] if OS.get_environment("AV_MORE") != "" else []):
			var p: Vector2 = b.position + b.size * f
			spots.append(Vector3(p.x, lv.leader.global_position.y, p.y))
	var name := scene.get_file().get_basename()
	for si in spots.size():
		lv.leader.global_position = spots[si]
		lv.cam_target = spots[si]
		for k in 4:
			lv.target_yaw = k * TAU / 4.0
			lv.yaw = lv.target_yaw
			for _f in 6:
				await process_frame
			root.get_viewport().get_texture().get_image().save_png("%s/%s_%d_%d.png" % [dir, name, si, k])
	print("AV DONE ", name)
	quit()
