# Pictures of the Cave TV screen (TV redesign checks, 11/30): opens CaveTV on a stub level, saves
# /tmp/tv_ui/<n>.png: 0 = plain, 1 = guide open, 2 = paused, 3 = fullscreen.
#   xvfb-run -a godot --path godot --rendering-driver opengl3 --audio-driver Dummy res://tools/tv_render/tv_ui_shot.tscn
#   (TV_UI_NESTED=1 = the ChudFlix version from Charis's PC)
extends Node

class Stub:
	extends Node3D
	var busy := false
	var interact_cooldown := 0.0
	func freeze_all(_on: bool) -> void:
		pass
	func play_sound(_id: String, _db := 0.0, _p := 1.0, _l := false) -> AudioStreamPlayer:
		return null

func _ready() -> void:
	Game.title_mode = false
	var lv := Stub.new()
	add_child(lv)
	var cam := Camera3D.new()
	lv.add_child(cam)
	var tv := CaveTV.new()
	tv.lv = lv
	tv.nested = OS.get_environment("TV_UI_NESTED") != ""
	lv.set_meta("cave_tv_idx", int(OS.get_environment("TV_UI_CH")) if OS.get_environment("TV_UI_CH") != "" else 3)
	tv._run()
	DirAccess.make_dir_recursive_absolute("/tmp/tv_ui")
	await get_tree().create_timer(2.5).timeout
	await _shot(0)
	tv._show_guide(true)
	tv._guide_select(tv._idx + 2)
	await get_tree().create_timer(0.8).timeout
	await _shot(1)
	tv._show_guide(false)
	tv._toggle_pause()
	await get_tree().create_timer(0.8).timeout
	await _shot(2)
	tv._toggle_pause()
	tv._toggle_fullscreen()
	await get_tree().create_timer(0.8).timeout
	await _shot(3)
	get_tree().quit()

func _shot(n: int) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("/tmp/tv_ui/%d.png" % n)
	print("SHOT ", n)
