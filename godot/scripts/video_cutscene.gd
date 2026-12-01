extends Control
class_name VideoCutscene
# A full-screen video cutscene that any area can play (Ebain 11/26, first used for the pipe ride from the village
# outhouse into the Deloye library). Godot only plays Ogg Theora (.ogv), so convert mp4s first:
#   ffmpeg -i in.mp4 -c:v libtheora -q:v 8 -c:a libvorbis -q:a 5 out.ogv
# Usage:  await VideoCutscene.play(hud, "res://assets/video/pipe_ride.ogv", Color.WHITE)
# The screen behind it is covered while it plays; E / Esc / Enter / click skips after half a second. Music ducks out
# and comes back. When it's done the cover becomes `end_color` and is returned, so the caller can fade it or change
# scene behind it (free it yourself; it sits above everything until you do). Returns null (and plays nothing) headless, under NO_CUTSCENE or if the file is missing.

var _vp: VideoStreamPlayer
var _skip := false
var _t0 := 0
var _subs: Array = []
var _sub_lbl: Label
var _sub_i := -1
var _voice: AudioStreamPlayer

# subs (optional): [[from_s, to_s, "line"], ...] shown as subtitles; each line's narrator recording (VoiceLines) plays
# when its subtitle comes up, if it has one (the New Game intro, Ebain 11/30).
static func play(parent: Node, path: String, end_color := Color.BLACK, max_secs := 30.0, subs := []) -> ColorRect:
	if DisplayServer.get_name() == "headless" or OS.get_environment("NO_CUTSCENE") != "" or not ResourceLoader.exists(path):
		return null
	var stream = load(path)
	if stream == null:
		return null
	Boolage.mark_seen(path)   # Boolage Mode's TV shows every cutscene you've seen
	var vc := VideoCutscene.new()
	vc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vc.mouse_filter = Control.MOUSE_FILTER_STOP
	vc.process_mode = Node.PROCESS_MODE_ALWAYS
	var cover := ColorRect.new()
	cover.color = Color.BLACK
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_STOP
	# its own layer above everything, including the level's screen fade (layer 20): a cutscene usually starts right
	# after a fade to black/white, and on the HUD it played hidden behind it (sound, no picture; fixed 11/26)
	var cl := CanvasLayer.new()
	cl.layer = 95
	parent.add_child(cl)
	cl.add_child(cover)
	cover.tree_exited.connect(cl.queue_free)
	cover.add_child(vc)
	vc._subs = subs
	await vc._run(stream, max_secs)
	vc.queue_free()
	cover.color = end_color
	return cover

func _run(stream: VideoStream, max_secs: float) -> void:
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_vp = VideoStreamPlayer.new()
	_vp.stream = stream
	_vp.expand = true
	_vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if AudioServer.get_bus_index("SFX") != -1:
		_vp.bus = &"SFX"
	frame.add_child(_vp)
	var skip_lbl := Label.new()
	skip_lbl.text = "E / Esc: skip"
	skip_lbl.modulate = Color(1, 1, 1, 0.0)
	skip_lbl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_lbl.offset_left = -170; skip_lbl.offset_top = -40; skip_lbl.offset_right = -16; skip_lbl.offset_bottom = -12
	skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(skip_lbl)
	var mus := AudioServer.get_bus_index("Music")
	var mus_db := AudioServer.get_bus_volume_db(mus) if mus != -1 else 0.0
	if mus != -1:
		AudioServer.set_bus_volume_db(mus, -60.0)
	if not _subs.is_empty():
		_sub_lbl = Label.new()
		_sub_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
		_sub_lbl.anchor_left = 0.1; _sub_lbl.anchor_right = 0.9; _sub_lbl.anchor_top = 0.82; _sub_lbl.anchor_bottom = 0.95
		_sub_lbl.offset_left = 0; _sub_lbl.offset_right = 0; _sub_lbl.offset_top = 0; _sub_lbl.offset_bottom = 0
		_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_sub_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_sub_lbl.add_theme_font_size_override("font_size", 30)
		_sub_lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
		_sub_lbl.add_theme_constant_override("outline_size", 8)
		_sub_lbl.modulate.a = 0.0
		add_child(_sub_lbl)
	_vp.play()
	_t0 = Time.get_ticks_msec()
	while _vp.is_playing() and not _skip and Time.get_ticks_msec() - _t0 < int(max_secs * 1000.0):   # watchdog
		if Time.get_ticks_msec() - _t0 > 1200 and skip_lbl.modulate.a == 0.0:
			create_tween().tween_property(skip_lbl, "modulate:a", 0.6, 0.4)
		var wall := (Time.get_ticks_msec() - _t0) / 1000.0
		var vt := _vp.stream_position   # the video's own clock (keeps subtitles in sync if decoding falls behind;
		# its first reading can be junk, and INTRO_SHOTS tests on a slow software decoder use the wall clock)
		_update_subs(vt if vt > 0.0 and wall > 0.4 and OS.get_environment("INTRO_SHOTS") == "" else wall)
		await get_tree().process_frame
	_vp.stop()
	VoiceLines.stop_reading(_voice)
	if mus != -1:
		AudioServer.set_bus_volume_db(mus, mus_db)

func _update_subs(t: float) -> void:
	if _sub_lbl == null:
		return
	var now := -1
	for i in _subs.size():
		if t >= float(_subs[i][0]) and t < float(_subs[i][1]):
			now = i
	if now == _sub_i:
		return
	_sub_i = now
	if now == -1:
		create_tween().tween_property(_sub_lbl, "modulate:a", 0.0, 0.25)
		return
	_sub_lbl.text = String(_subs[now][2])
	_sub_lbl.modulate.a = 1.0
	VoiceLines.stop_reading(_voice)
	_voice = VoiceLines.read_aloud(self, _sub_lbl.text)

func _input(ev: InputEvent) -> void:
	if _vp == null or Time.get_ticks_msec() - _t0 < 500:
		return
	var hit: bool = (ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_E, KEY_ESCAPE, KEY_ENTER, KEY_SPACE]) \
		or (ev is InputEventMouseButton and ev.pressed) \
		or (ev is InputEventJoypadButton and ev.pressed)
	if hit:
		_skip = true
		get_viewport().set_input_as_handled()
