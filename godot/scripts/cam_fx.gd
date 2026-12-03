extends RefCounted
class_name CamFX
# Camera cuts (Ebain 12/02): over-the-shoulder talks, the awkward zoom, cutaway gags, area arrival sweeps.
# They all work through level.gd `cam_shot` ({ "pos", "look", "snap" }): while it's set, the camera goes there instead
# of following the party; clearing it puts the normal camera straight back (a cut).
#
# In a dialogue:
#   { "do": "cam_zoom:lykor" }   slow push-in on someone's face after a dumb line (The Office), then back
#   { "do": "cam_cut:morgana" }  quick cut to someone reacting off to the side, then back
# Over-the-shoulder is automatic (Level.on_line → CamFX.line) for NPC ↔ party talks when the area isn't
# already framing the scene itself (focus_override set) and the two are close.

const OTS_BACK := 1.7      # metres behind the listener
const OTS_SIDE := 0.75     # over the right shoulder
const OTS_MAX := 7.0       # further apart than this: no over-the-shoulder
const NO_ARRIVAL := ["main", "title", "boolage"]   # the camp opens on its own narrator intro

static func enabled(lv: Node) -> bool:
	return lv != null and "cam_shot" in lv and not Game.title_mode

# ---- units
static func unit(lv: Node, id: String) -> Node3D:
	if id == "":
		return null
	var prop = lv.get(id)   # an area's own node (mart.gd "pill", deloye_library.gd "deloye")
	if prop is Node3D and not (prop is Unit) and is_instance_valid(prop) and prop.visible:
		return prop
	for u in lv.party + lv.npcs:
		if is_instance_valid(u) and u.id == id and u.visible:
			return u
	if id == "morgana" and lv.has_meta("f80_cat") and is_instance_valid(lv.get_meta("f80_cat")):
		var cat: Node3D = lv.get_meta("f80_cat")
		return cat if cat.visible else null
	for n in lv.find_children("*", "Unit", true, false):
		if n.get("id") == id and n.visible:
			return n
	return null

static func _height(n: Node3D) -> float:
	var h = n.get("height_m")
	return float(h) if h != null else 0.5

static func head(n: Node3D) -> Vector3:
	if n is Unit:
		return n.global_position + Vector3(0, _height(n) * 0.85, 0)
	if n.has_meta("face_h"):
		return n.global_position + Vector3(0, float(n.get_meta("face_h")), 0)
	return n.global_position

# Is the straight line from a to b clear of walls (and Terrain3D hills)?
static func clear(lv: Node, a: Vector3, b: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	if not space.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty():
		return false
	if lv.get("terrain3d") != null and lv._terrain_arm(a, b) < 0.99:
		return false
	return true

# ---- over-the-shoulder
static func line(lv: Node, s: Dictionary) -> void:
	if not enabled(lv):
		return
	if lv.cam_shot != null and lv.cam_shot.has("hold"):   # a held shot (cam_vlog etc.) owns its line(s), then lets go
		if int(lv.cam_shot["hold"]) > 0:
			lv.cam_shot["hold"] = int(lv.cam_shot["hold"]) - 1
			return
		lv.cam_shot = null
	if lv.get("focus_override") != null or lv.get("in_fight_cam") == true:
		return
	var who: String = s.get("who", "narrator")
	if who == "narrator":
		return   # narrator keeps whatever shot we're on
	var spk := unit(lv, who)
	if spk == null:
		lv.cam_shot = null
		return
	var party_ids: Array = lv.party.map(func(u): return u.id)
	var listener: Node3D = null
	if party_ids.has(who):
		var npc = lv.get_meta("ots_npc") if lv.has_meta("ots_npc") else null
		if npc != null and is_instance_valid(npc) and npc.visible:
			listener = npc
	else:
		lv.set_meta("ots_npc", spk)
		listener = lv.leader if lv.leader != spk else null
	if listener == null:
		lv.cam_shot = null
		return
	var shot := ots(lv, listener, spk)
	lv.cam_shot = shot if not shot.is_empty() else null

# camera over `listener`'s shoulder, looking at `speaker` ({} if it doesn't fit)
static func ots(lv: Node, listener: Node3D, speaker: Node3D) -> Dictionary:
	var d := speaker.global_position - listener.global_position
	d.y = 0.0
	if d.length() < 0.6 or d.length() > OTS_MAX:
		return {}
	var dir := d.normalized()
	var right := dir.cross(Vector3.UP).normalized()
	var pos := listener.global_position - dir * OTS_BACK + right * OTS_SIDE + Vector3(0, _height(listener) * 0.95 + 0.25, 0)
	var look := head(speaker)
	if not clear(lv, head(listener), pos) or not clear(lv, pos, look):
		return {}
	return { "pos": pos, "look": look, "snap": true }

static func end_dialogue(lv: Node) -> void:
	if not enabled(lv):
		return
	lv.cam_shot = null
	if lv.has_meta("ots_npc"):
		lv.remove_meta("ots_npc")

# ---- held shots (Ebain 12/02): `{ "do": "cam_<kind>:<id>" }` right before a line; the shot stays for `hold` lines
#   vlog  = Dulbers' YouTube selfie-stick angle (close, above, a little tilted)
#   face  = hard cut, straight-on close-up (Skorn's deadpan "That's insane")
#   soap  = slow over-dramatic soap-opera push-in on a face (Scrounge's wife and kidz)
#   dutch = Dutch tilt + slow zoom (the midtocy reveal), holds 2 lines
#   snap  = a quick zoom-in on a face (Deloye's "Bad." stop)
static func shot(lv: Node, kind: String, id: String) -> void:
	shot_node(lv, kind, unit(lv, id))

static func shot_node(lv: Node, kind: String, u: Node3D) -> void:
	if u == null or not enabled(lv) or lv.cam == null:
		return
	var face := head(u)
	var out: Vector3 = lv.cam.global_position - face
	out.y = 0.0
	out = out.normalized() if out.length() > 0.1 else Vector3.BACK
	var side := out.cross(Vector3.UP).normalized()
	match kind:
		"vlog":
			var pos := face + out * 0.95 + Vector3(0, 0.5, 0) + side * 0.18
			if not clear(lv, face, pos):
				pos = face + out * 0.6 + Vector3(0, 0.35, 0)
			lv.cam_shot = { "pos": pos, "look": face, "snap": true, "roll": -0.1, "hold": 1 }
		"face":
			var pos := face + out * 1.05 + Vector3(0, 0.04, 0)
			if not clear(lv, face, pos):
				pos = face + out * 0.7
			lv.cam_shot = { "pos": pos, "look": face, "snap": true, "hold": 1 }
		"soap":
			push(lv, face, 3.2, 0.75, 0.0, 1)
		"dutch":
			push(lv, face, 3.0, 0.9, 0.38, 2)
		"snap":
			push(lv, face, 0.25, 1.3, 0.0, 1)
		"low":   # low-angle, slow, so he's looking down on you (Dulbers' "Good boy.")
			var feet := u.global_position
			var low := feet + out * 1.6 + Vector3(0, 0.22, 0)
			if not clear(lv, face, low):
				low = feet + out * 1.0 + Vector3(0, 0.3, 0)
			push(lv, face, 2.6, 0.0, 0.0, 1, low)

# A push-in from wherever the camera is to `end_d` metres from `face`, tilting to `roll`. Runs on its own (not awaited)
# and lets go as soon as something else takes the camera.
static func push(lv: Node, face: Vector3, dur: float, end_d: float, roll: float, hold: int, end_pos := Vector3.INF) -> void:
	var from: Vector3 = lv.cam.global_position
	var end := face + (from - face).normalized() * end_d
	if end_pos.is_finite():
		end = end_pos
	elif not clear(lv, face, end):
		end = face.lerp(from, 0.5)
	var s := { "pos": from, "look": face, "snap": true, "roll": 0.0, "hold": hold }
	lv.cam_shot = s
	var t := 0.0
	while t < dur and is_same(lv.cam_shot, s):
		var k := smoothstep(0.0, 1.0, t / dur)
		s["pos"] = from.lerp(end, k)
		s["roll"] = roll * k
		await lv.get_tree().process_frame
		t += lv.get_process_delta_time()
	if is_same(lv.cam_shot, s):
		s["pos"] = end
		s["roll"] = roll

# ---- a whip-pan: the camera stays put and snaps its look to `at` (with a little motion tilt). Returns the held shot
# so the caller can keep aiming it (track()).
static func whip(lv: Node, at: Vector3, secs := 0.16, hold := 1) -> Dictionary:
	var look0: Vector3 = lv.cam.global_position + (-lv.cam.global_transform.basis.z) * 6.0
	var s := { "pos": lv.cam.global_position, "look": look0, "snap": true, "roll": 0.0, "hold": hold }
	lv.cam_shot = s
	var t := 0.0
	while t < secs and is_same(lv.cam_shot, s):
		var k := t / secs
		s["look"] = look0.lerp(at, k * k)
		s["roll"] = sin(k * PI) * 0.12
		await lv.get_tree().process_frame
		t += lv.get_process_delta_time()
	s["look"] = at
	s["roll"] = 0.0
	return s

# keep a held shot looking at a node while it moves (stops when something else takes the camera)
static func track(lv: Node, s: Dictionary, n: Node3D) -> void:
	while is_same(lv.cam_shot, s) and is_instance_valid(n):
		s["look"] = (s["look"] as Vector3).lerp(head(n), 0.25)
		await lv.get_tree().process_frame

# ---- a slow pan: the camera stays put and turns from looking at `a` (held `hold_a` s) to `b` over `secs`
static func pan(lv: Node, a: Vector3, b: Vector3, hold_a: float, secs: float, hold := 1) -> void:
	var s := { "pos": lv.cam.global_position, "look": a, "snap": true, "hold": hold }
	lv.cam_shot = s
	await lv.wait(hold_a)
	var t := 0.0
	while t < secs and is_same(lv.cam_shot, s):
		s["look"] = a.lerp(b, smoothstep(0.0, 1.0, t / secs))
		await lv.get_tree().process_frame
		t += lv.get_process_delta_time()
	if is_same(lv.cam_shot, s):
		s["look"] = b

# ---- the awkward zoom: slow push-in on a face, a beat of silence, back
static func zoom(lv: Node, id: String) -> void:
	var u := unit(lv, id)
	if u == null or not enabled(lv) or lv.cam == null:
		return
	var face := head(u)
	var from: Vector3 = lv.cam.global_position
	var toward := from - face
	toward.y = maxf(toward.y, 0.0)
	var end := face + toward.normalized() * 1.25
	if not clear(lv, face, end):
		end = face.lerp(from, 0.5)
	var t := 0.0
	while t < 1.6:
		var k := smoothstep(0.0, 1.0, t / 1.6)
		lv.cam_shot = { "pos": from.lerp(end, k), "look": face, "snap": true }
		await lv.get_tree().process_frame
		t += lv.get_process_delta_time()
	await lv.wait(0.7)
	lv.cam_shot = null

# ---- cutaway gag: hard cut to someone reacting, hold, hard cut back
static func cut(lv: Node, id: String, secs := 1.3) -> void:
	var u := unit(lv, id)
	if u == null or not enabled(lv) or lv.cam == null:
		return
	var prev = lv.cam_shot
	var face := head(u)
	var side: Vector3 = (lv.cam.global_position - face)
	side.y = 0.0
	side = side.normalized() if side.length() > 0.1 else Vector3.BACK
	var pos := face + side * (2.0 + _height(u)) + Vector3(0, 0.25, 0)
	if not clear(lv, face, pos):
		pos = face + side * 1.2 + Vector3(0, 0.2, 0)
	lv.cam_shot = { "pos": pos, "look": face - Vector3(0, _height(u) * 0.2, 0), "snap": true }
	await lv.wait(secs)
	lv.cam_shot = prev

# ---- area arrival: a slow sweep round the party with the area's name, the first time you get there (per save)
static func arrival(lv: Node) -> void:
	if not enabled(lv) or lv.shots_mode or DisplayServer.get_name() == "headless" or Game.boolage or lv.leader == null:
		return
	var base := lv.scene_file_path.get_file().get_basename()
	if base in NO_ARRIVAL:
		return
	var key := "arrived_" + base
	if Game.flag(key):
		return
	Game.set_flag(key)
	var c: Vector3 = lv.leader.global_position
	var look := c + Vector3(0, 1.2, 0)
	var a0: float = lv.yaw + 0.9
	var card := _arrival_card(lv)
	var was_busy: bool = lv.busy
	lv.busy = true
	lv.create_tween().tween_property(lv.fade, "color:a", 0.0, 0.8)
	var t := 0.0
	var dur := 3.6
	while t < dur:
		var k := t / dur
		var a := a0 - 1.2 * smoothstep(0.0, 1.0, k)
		var r := lerpf(15.0, 10.0, k)
		var pos := look + Vector3(sin(a) * r, lerpf(7.0, 3.2, k), cos(a) * r)
		if lv.get("terrain3d") != null:
			pos = look + (pos - look) * lv._terrain_arm(look, pos)
		lv.cam_shot = { "pos": pos, "look": look, "snap": true }
		await lv.get_tree().process_frame
		t += lv.get_process_delta_time()
	var tw: Tween = lv.create_tween()
	tw.tween_property(lv.fade, "color:a", 1.0, 0.45)
	if card:
		lv.create_tween().tween_property(card, "modulate:a", 0.0, 0.4)
	await tw.finished
	if card:
		card.queue_free()
	lv.cam_shot = null
	lv.busy = was_busy

static func _arrival_card(lv: Node) -> Control:
	var name: String = str(lv.get("subtitle"))
	if name == "" or lv.hud == null:
		return null
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_bottom = -120
	box.alignment = BoxContainer.ALIGNMENT_END
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var scene_no := ""
	if " — " in name:   # "Scene 3 — Metocy Mart" → METOCY MART / Scene 3
		scene_no = name.get_slice(" — ", 0)
		name = name.get_slice(" — ", 1)
	var title: Label = lv._label(name.to_upper(), Vector2.ZERO, 46, Color("#ffe7b0"), 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub: Label = lv._label(scene_no, Vector2.ZERO, 20, Color(1, 1, 1, 0.75), 6)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.modulate.a = 0.0
	lv.hud.add_child(box)
	lv.create_tween().tween_property(box, "modulate:a", 1.0, 0.8).set_delay(0.4)
	return box
