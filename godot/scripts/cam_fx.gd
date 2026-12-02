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
	return n.global_position + Vector3(0, _height(n) * 0.85, 0)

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
	if not enabled(lv) or lv.get("focus_override") != null or lv.get("in_fight_cam") == true:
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
