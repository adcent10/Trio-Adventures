extends SceneTree
# Pulled-back pictures of an area, to judge the Terrain3D hills (1.0 rollout). xvfb + opengl:
#   VIEW_SCENE=res://trail.tscn SHOT_DIR=/tmp/v godot --path godot ... --script res://tools/terrain_view.gd
# Writes <area>_view_<yaw>.png at 4 camera angles, zoomed out (no depth-of-field blur).

var lv = null
var frame := 0
var shot_i := 0
const YAWS := [0.0, 1.57, 3.14, 4.71]

func _initialize() -> void:
	change_scene_to_file(OS.get_environment("VIEW_SCENE") if OS.has_environment("VIEW_SCENE") else "res://main.tscn")

func _process(_d: float) -> bool:
	frame += 1
	if lv == null:
		if current_scene and current_scene.has_method("area_key") and current_scene.get("cam") != null:
			lv = current_scene
			frame = 0
		return false
	lv.zoom = float(OS.get_environment("VIEW_ZOOM")) if OS.has_environment("VIEW_ZOOM") else 24.0
	if lv.cam.attributes:
		lv.cam.attributes.dof_blur_far_enabled = false
	lv.cam.far = 400.0
	lv.target_yaw = YAWS[shot_i]
	lv.yaw = YAWS[shot_i]
	if frame == 25:
		var dir := OS.get_environment("SHOT_DIR") if OS.has_environment("SHOT_DIR") else "/tmp"
		var img := root.get_viewport().get_texture().get_image()
		var name := "%s/%s_view_%d.png" % [dir, lv.area_key(), shot_i]
		img.save_png(name)
		print("VIEW ", name, " terrain=", lv.get("terrain3d") != null)   # (no class names here: --script compiles before autoloads)
		shot_i += 1
		frame = 10
		if shot_i >= YAWS.size():
			quit()
	return false
