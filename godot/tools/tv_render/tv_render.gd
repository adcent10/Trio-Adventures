# Renders Cave Cable TV's two in-engine shows (Ch 55 Chipotle, Ch 77 Goblin Tank) as plain videos (Ebain 11/30:
# "I don't wanna have to interact with it, it should play like the rest of the videos").
# It plays the show's script on its own: the route picks below at every choice, each line voiced from voice_index
# with a caption, a slow camera push on every shot. Godot's Movie Maker records it; ffmpeg makes the .ogv.
#   xvfb-run -a godot --path godot --rendering-driver opengl3 --write-movie /tmp/tv.avi --fixed-fps 30 \
#     --resolution 960x540 res://tools/tv_render/tv_render.tscn      (env TV_SHOW=chipotle|goblin_tank)
#   TV_STILLS=1: one picture per camera preset into /tmp/tv_stills/<show>_<cam>.png, then quit (framing checks).
# Then: ffmpeg -i /tmp/tv.avi -c:v libtheora -q:v 6 -c:a libvorbis -q:a 5 godot/assets/video/tv_<show>.ogv
extends Node

# Route per show (Ebain 11/30: "render to video, you pick the funniest route"): option index at each choice.
const PICKS := {
	"chipotle": [0, 0],          # Lykor mogs the worker for double chicken → Skorn crashes out, sneeze guard on fire, goblin quits
	"goblin_tank": [1, 2, 2],    # Skorn invests 1 gold → Mattias calls Dulbers' bluff → Mattias outbids everyone ("Pops?!")
}

class StubLevel:
	extends Node
	var _cache := {}
	func play_sound(id: String, db := 0.0, pitch := 1.0, loop := false) -> AudioStreamPlayer:
		if not _cache.has(id):
			var p := "res://assets/sounds/%s.ogg" % id
			_cache[id] = load(p) if ResourceLoader.exists(p) else null
		var st: AudioStream = _cache[id]
		if st == null:
			return null
		var a := AudioStreamPlayer.new()
		a.stream = st
		a.volume_db = db
		a.pitch_scale = pitch
		add_child(a)
		a.play()
		a.finished.connect(a.queue_free)
		return a

var show: Control
var lvl: StubLevel
var cap: Label
var cap_box: PanelContainer
var voice: AudioStreamPlayer
var key := ""

func _ready() -> void:
	Game.title_mode = false
	key = OS.get_environment("TV_SHOW")
	if key == "":
		key = "chipotle"
	lvl = StubLevel.new()
	add_child(lvl)
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	show = (TvChipotle.new() if key == "chipotle" else TvGoblinTank.new())
	layer.add_child(show)
	show._setup(lvl, show.CH_NUM, false)
	if is_instance_valid(show._dlg):
		show._dlg.queue_free()
	_build_caption(layer)
	voice = AudioStreamPlayer.new()
	add_child(voice)
	await get_tree().process_frame
	if OS.get_environment("TV_STILLS") != "":
		await _stills()
	else:
		await _play()
	get_tree().quit()

func _build_caption(layer: CanvasLayer) -> void:
	var cc := CenterContainer.new()   # full-width strip at the bottom; the box sizes to the text and stays centred
	cc.anchor_left = 0.0; cc.anchor_right = 1.0; cc.anchor_top = 1.0; cc.anchor_bottom = 1.0
	cc.offset_top = -150; cc.offset_bottom = -26
	layer.add_child(cc)
	cap_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.64)
	sb.set_corner_radius_all(5)
	sb.content_margin_left = 18; sb.content_margin_right = 18; sb.content_margin_top = 6; sb.content_margin_bottom = 8
	cap_box.add_theme_stylebox_override("panel", sb)
	cc.add_child(cap_box)
	cap = Label.new()
	cap.add_theme_font_size_override("font_size", 28)
	cap.add_theme_color_override("font_color", Color.WHITE)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_box.add_child(cap)
	cap_box.visible = false

func _caption(who: String, line: String) -> void:
	var t := line.replace("[i]", "").replace("[/i]", "")
	if who != "narrator":
		var nm: String = Dialogue.CHARS.get(who, {}).get("name", who.capitalize())
		t = "%s: %s" % [nm.to_upper(), t]
	cap.text = t
	var font := cap.get_theme_font("font")
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
	cap.custom_minimum_size = Vector2(minf(w + 4.0, 1040.0), 0)
	cap_box.visible = true

func _flatten(steps: Array, picks: Array, out: Array) -> void:
	for s in steps:
		if s.has("choice"):
			var i: int = picks.pop_front() if not picks.is_empty() else 0
			_flatten(s["choice"][i]["steps"], picks, out)
		else:
			out.append(s)

func _play() -> void:
	var flat := []
	_flatten(show._steps(), (PICKS.get(key, []) as Array).duplicate(), flat)
	var lt: Control = show._lower_third   # the show's title card: up for 4 s, like in the live version
	if is_instance_valid(lt):
		create_tween().tween_interval(4.0)
		get_tree().create_timer(4.0).timeout.connect(func(): if is_instance_valid(lt): create_tween().tween_property(lt, "modulate:a", 0.0, 0.6))
	await get_tree().create_timer(0.6).timeout
	for s in flat:
		if s.has("do"):
			await show.do_action(s["do"])
			if String(s["do"]).begins_with("cam_"):
				_push()
		else:
			await _line(s)
	await get_tree().create_timer(0.8).timeout

# Slow push-in on the current shot (a live broadcast camera that breathes instead of sitting dead still)
var _push_tw: Tween
func _push() -> void:
	var cam: Camera3D = show._cam
	if _push_tw and _push_tw.is_running():
		_push_tw.kill()
	var from: Vector3 = cam.position
	var look: Vector3 = show._cam_look
	var to := from.lerp(look, 0.10)
	_push_tw = create_tween()
	_push_tw.tween_method(func(t: float):
		if is_instance_valid(cam):
			cam.position = from.lerp(to, t)
			cam.look_at(look, Vector3.UP)
	, 0.0, 1.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _line(s: Dictionary) -> void:
	var who: String = s.get("who", "narrator")
	var line: String = s.get("line", "")
	_caption(who, line)
	var st: AudioStream = VoiceLines.stream_for(line)
	var dur := clampf(line.length() * 0.06, 1.4, 6.0)
	if st:
		voice.stream = st
		voice.play()
		dur = st.get_length()
		print("LINE ", who, " | ", line.left(50), " | %.1fs" % dur)
	else:
		print("NOVOICE ", who, " | ", line)
	await get_tree().create_timer(dur + 0.35).timeout
	cap_box.visible = false

func _stills() -> void:
	var dir := "/tmp/tv_stills"
	DirAccess.make_dir_recursive_absolute(dir)
	cap_box.visible = false
	for k in show.CAMERA_PRESETS:
		show._apply_cam(k, true)
		for i in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [dir, key, k])
		print("STILL ", k)
