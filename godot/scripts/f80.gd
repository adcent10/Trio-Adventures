# Charis's F80 questline "Stage 0: Shiny Lawn Ornament" (Ebain 11/28). Plan + script: CHARIS_QUEST_PLAN.md,
# lines: f80_script.gd. Lives at the Metocy Mart (mart.gd calls interactables() / action() / process()).
#
# Flow (flags): walk up → Lykor's bubble once per run (Ebain 11/29, was every time) · E on the car → Charis barges out (f80Met) → hub →
# "What's wrong with it?" → "We got you." (f80Started, quest + tracker, house unlocked) · parts: product at Haggle's
# (f80Product, 30 gold), crank locking tool in the troll's chest (f80Tool), crank hub on the table in his house
# (f80Hub, only once you have the other two) · give it all to Charis → black screen + tool sounds + narrator
# (f80Fixed) → "Y'all had said Rat Hawk?" → Morgana runs off with the keys (keys hunt) → keys (f80Keys): Dulbers dead =
# they're next to Morgana; Dulbers alive = Morgana drops them at his feet and he pulls you into the Mart first →
# back to Charis → he drives the trio to the Old Ruins (f80Done): the car is yours (car_drive.gd), Pull Up in fights,
# Charis waits at the Rat Hawk slots (cave.gd).
class_name F80
extends RefCounted

const FS = preload("res://scripts/f80_script.gd")
const MS = preload("res://scripts/mart_script.gd")
const QUEST := "charis_f80"
const TITLE := "Stage 0: Shiny Lawn Ornament"   # Ebain
const CAR_POS := Vector3(11.8, 0, -10.6)          # CharisProps.CAR_POS (the driveway)
const CAR_TALK := Vector3(8.9, 0, -10.6)
const FINISH_POS := Vector3(6.0, 0, -9.0)          # (12/02) where the trio are in the car after the fix video (on the street)
const FIX_VIDEO := "res://assets/video/f80_fix.ogv"   # Ebain's fix cutscene (12/02, 51 s)          # where you press E on it: the car sits past the street's east wall (x 9.5), so the spot is on your side of it
const CHARIS_SPOT := Vector3(8.2, 0, -9.2)         # where Charis stands by his car while it's broken (street side of the east wall, x < 9.5)
const TABLE := Vector3(338.0, 0, 0.4)              # the round table in his house (mart.gd HOUSE + (-2, 0, 0.4))
const SHELF := Vector3(335.8, 0, -3.3)             # the collector shelf (HOUSE + (-4.2, 0, -4.1)), a step in front of it
# Morgana's run (Ebain 11/28): hood → the trash by the crates → the lantern post → the keys
const CAT_PATH := [Vector3(10.4, 0, -8.6), Vector3(6.2, 0, -7.6), Vector3(1.9, 0, -7.4), Vector3(-6.0, 0, -7.6)]
const CAT_STOPS := { 1: "dumpster", 2: "lamp" }    # path index → bubble
const DULBERS_SPOT := Vector3(-2.9, 0, -9.6)       # Mart door (mart.gd DOOR_OUT + a step out)
const KEYS_DOOR_SPOT := Vector3(-1.9, 0, -8.9)     # where the keys lie after the Mart scene (Ebain 12/02)

# Key items (Tab → bag) while the quest is on
const ITEMS := {
	"f80_product": ["Product That Actually Works", "Haggle swears it gets watermarks off anything. Even a $50K hood.", "f80Product"],
	"f80_tool": ["Crank Locking Tool", "Found in the troll's chest. Holds a crank still. The troll used it as a back scratcher.", "f80Tool"],
	"f80_hub": ["Crank Hub", "Charis's new crank hub. Do not drop it. DO NOT drop it.", "f80Hub"],
	"f80_keys": ["Charis's Keys", "Slightly chewed. Smells like cat.", "f80Keys"],
}

static func active() -> bool:
	return Game.flag("f80Started") and not Game.flag("f80Done")

static func car_unlocked() -> bool:
	return Game.flag("f80Done")

# ---------------------------------------------------------------- the tracker (Tab → Quests, and the toasts)
static func tracker() -> String:
	if Game.flag("f80Fixed"):   # (old saves: fixed before the keys)
		if Game.flag("f80Keys"):
			return "Bring Charis his keys."
		return "Follow Morgana (Bahgoots). He has Charis's keys."
	var rows := [
		["Product that actually works", Game.flag("f80Product"), "Haggle's Stall"],
		["Crank locking tool", Game.flag("f80Tool"), "a big ugly guy's chest"],
		["Crank hub", Game.flag("f80Hub"), "on Charis's table"],
		["Charis's keys", Game.flag("f80Keys"), "Morgana has them"],   # (Ebain 12/02) keys before the fix
	]
	var out := []
	for r in rows:
		out.append(("✓ " if r[1] else "✗ ") + r[0] + ("" if r[1] else "  (%s)" % r[2]))
	return "\n     ".join(out)

# (Ebain 12/02) The first time the trio get out of the F80: Charis hops out too, "See you at Rat Hawk folk!",
# and poofs off to the slots (casino_spawn). Works in any drivable area.
static func charis_leaves(lv: Node) -> void:
	if not Game.flag("charisInCar") or not is_instance_valid(lv) or lv.car_drive == null or lv.car_drive.car == null:
		return
	Game.set_flag("charisInCar", false)
	var car: Node3D = lv.car_drive.car
	var at: Vector3 = car.global_position - car.global_transform.basis.x.normalized() * 1.9   # out the passenger side
	var c: Unit = lv.spawn_npc("charis_ride", "Charis", "charis", 1.75, at)
	await lv.wait(0.3)
	await lv.run_dialogue(FS.CHARIS_LEAVES)
	if is_instance_valid(c):
		lv._poof_out(c)

static func got_part_toast(lv: Node) -> void:   # the keys count as a part too (12/02)
	var n := int(Game.flag("f80Product")) + int(Game.flag("f80Tool")) + int(Game.flag("f80Hub")) + int(Game.flag("f80Keys"))
	lv.show_toast("%s: Charis's keys  (%d/4)" % [TITLE, n], 2.4)

static func refresh_note() -> void:
	if Game.quests.has(QUEST):
		Game.quests[QUEST]["note"] = tracker()

# A part landed in your bag: flag + toast that says which quest it's for.
static func got_part(lv: Node, flag: String, name: String) -> void:
	if Game.flag(flag):
		return
	Game.set_flag(flag)
	refresh_note()
	var n := int(Game.flag("f80Product")) + int(Game.flag("f80Tool")) + int(Game.flag("f80Hub")) + int(Game.flag("f80Keys"))
	if lv.has_method("show_toast"):
		lv.show_toast("%s: %s  (%d/4)" % [TITLE, name, n] if Game.flag("f80Started") else "Got: %s" % name, 2.6)
	if lv.has_method("play_sound"):
		lv.play_sound("sting_quest", -6.0)

# Key items shown in the Tab bag (inventory_ui.gd): [{id, name, desc}]
static func bag_items() -> Array:
	var out := []
	for id in ITEMS:
		var I: Array = ITEMS[id]
		if Game.flag(I[2]) and not Game.flag("f80Done") and not (id != "f80_keys" and Game.flag("f80Fixed")):
			out.append({ "id": id, "name": I[0], "desc": I[1] })
	return out

# ---------------------------------------------------------------- the Mart: what you can press E on
static func interactables(lv: Node) -> Array:
	var list: Array = []
	if lv.in_house:
		if active() and not Game.flag("f80Hub") and not Game.flag("f80Fixed"):
			var have := Game.flag("f80Product") and Game.flag("f80Tool")
			list.append({ "id": "f80_hub", "label": "the crank hub", "verb": "Grab" if have else "Look at", "pos": TABLE, "h": 1.3, "r": 1.6,
				"steps": [{ "do": "f80_grab_hub" }] if have else FS.HUB_TOO_EARLY })
		if Game.flag("f80Met") and not Game.flag("f80Done") and not Game.flag("f80ShelfWarned"):
			list.append({ "id": "f80_shelf", "label": "the collector shelf", "verb": "Look at", "pos": SHELF, "h": 1.8, "r": 1.4, "steps": FS.SHELF_TOUCH })
		return list
	if lv.inside or not (lv.stage == "after" or lv.stage == "arrived"):   # before AND after the Mart scene (Ebain 11/29)
		return list
	var hunt: Node = lv.get_meta("f80_hunt") if lv.has_meta("f80_hunt") else null
	if not Game.flag("f80Met"):
		list.append({ "id": "f80_car", "label": "the F80", "verb": "Look at", "pos": CAR_TALK, "h": 1.8, "r": 2.6, "steps": FS.CAR_LOOK })
	elif not Game.flag("f80Done") and lv.charis.visible and lv.charis.global_position.distance_to(CHARIS_SPOT) < 6.0:
		var steps: Array
		if not Game.flag("f80Started"):
			steps = FS.AGAIN_NOT_STARTED
		elif Game.flag("f80Fixed") and Game.flag("f80Keys"):   # old saves (fixed before the keys, pre-12/02): straight into the car
			steps = [{ "do": "f80_finish" }]
		elif Game.flag("f80Fixed"):
			steps = [{ "who": "charis", "line": "Bro. Get my keys back from that cat." }] # DRAFT (old saves only)
		else:
			steps = FS.CHATTER
		list.append({ "id": "f80_charis", "label": "Charis", "verb": "Talk to", "node": lv.charis, "h": 2.1, "r": 2.4, "major": true, "steps": steps })
	if hunt and hunt.get("waiting_keys"):
		if not hunt.get("dulbers_mode"):   # (Dulbers mode starts on its own: F80Hunt._arrive_end)
			list.append({ "id": "f80_keys", "label": "Charis's keys", "verb": "Take", "pos": CAT_PATH[-1] + Vector3(0.5, 0, 0.3), "h": 0.8, "r": 1.8, "major": true, "steps": FS.KEYS_FOUND })
	if keys_by_door():
		list.append({ "id": "f80_keys", "label": "Charis's keys", "verb": "Take", "pos": KEYS_DOOR_SPOT, "h": 0.8, "r": 1.8, "major": true, "steps": FS.KEYS_BY_DOOR })
	return list

# The whole pop-out: his intro, his usual Mart-door flavor lines (the Giant line + the forehead/Skorn-god extras),
# "Ayy, these yours?", the choice, the pull-in, then the real Mart scene.
static func dulbers_keys_steps() -> Array:
	var extras: Array = MS.DULBERS_OUT.filter(func(st): return not st.has("do") and str(st.get("line", "")) != "Hey guys, it's your boy Dulbers Frint!")
	var pop: Array = FS.DULBERS_KEYS
	return pop.slice(0, 5) + extras + pop.slice(5) + [{ "do": "go_inside" }, { "do": "enter_shop" }] + MS.SHOP

# (Ebain 12/02) Dulbers pulled you into the Mart over the keys: after the scene (any ending) they're by the door.
static func keys_by_door() -> bool:
	return Game.flag("f80KeysMart") and Game.flag("martDone") and not Game.flag("f80Keys")

# Called by mart.gd _leave(): the Mart scene just ended. Drop the keys by the door, Morgana sits next to them.
static func after_mart(lv: Node) -> void:
	if not keys_by_door():
		return
	_door_keys(lv).visible = true
	var cat := _cat(lv)
	cat.global_position = KEYS_DOOR_SPOT + Vector3(0.7, 0.0, 0.2)
	cat.rotation.y = PI * 0.5
	cat.visible = true
	_ground(lv, cat)
	lv.objective("Grab Charis's keys by the door.", KEYS_DOOR_SPOT)

# the key fob lying by the Mart door (made on first use)
static func _door_keys(lv: Node) -> Sprite3D:
	if lv.has_meta("f80_door_keys") and is_instance_valid(lv.get_meta("f80_door_keys")):
		return lv.get_meta("f80_door_keys")
	var s := Sprite3D.new()
	var kt := "res://assets/items/f80_keys.png"
	if ResourceLoader.exists(kt):
		s.texture = load(kt)
		s.pixel_size = 0.22 / maxf(1.0, float(s.texture.get_height()))
	s.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lv.add_child(s)
	s.global_position = KEYS_DOOR_SPOT + Vector3(0, 0.14, 0)
	s.visible = false
	lv.set_meta("f80_door_keys", s)
	return s

# The house door: locked (Ebain's line) until the quest has started.
static func door_steps() -> Array:
	return [{ "do": "house_in" }] if Game.flag("f80Started") else FS.DOOR_LOCKED

# Where Charis is when the Mart loads: by his car from the moment you meet him until he drives you to the ruins.
static func place_charis(lv: Node) -> void:
	var c: Unit = lv.charis
	if Game.flag("f80Met") and not Game.flag("f80Done"):
		c.global_position = CHARIS_SPOT
		c.visible = true
	else:
		c.visible = false   # (inside the house: you never see him there now, he's outside or at Rat Hawk)
		c.global_position = Vector3(400, -50, 0)
	if keys_by_door():
		after_mart(lv)
	elif Game.flag("f80Started") and not Game.flag("f80Done") and not Game.flag("f80Keys") and not Game.flag("f80KeysMart"):
		_start_hunt(lv, false, false)   # (12/02) Morgana has the keys from the quest start
	refresh_note()

# ---------------------------------------------------------------- per frame (Lykor's bubble)
static func process(lv: Node) -> void:
	if lv.busy or lv.inside or lv.in_house or Game.flag("f80Done") or Game.flag("f80BubblePlayed") or lv.leader == null:
		return
	var car: Node = lv.get_meta("car_drive") if lv.has_meta("car_drive") else null
	if car and car.get("driving"):
		return
	var d: float = lv.leader.global_position.distance_to(CAR_POS)
	if d < 5.5:
		Game.set_flag("f80BubblePlayed")
		bubble(lv, FS.LYKOR_APPROACH["who"], FS.LYKOR_APPROACH["line"])

# A line over someone's head that doesn't stop the game (with their voice). Like deloye_library.gd _bubble().
static func bubble(lv: Node, who: String, line: String) -> void:
	var u: Unit = null
	for p in lv.party:
		if p.id == who:
			u = p
	if u == null:
		return
	var secs := clampf(line.length() * 0.06, 2.4, 8.0)
	var col: Color = Dialogue.CHARS.get(who, {}).get("color", Color("#f3e3b0"))
	var l: Label3D = lv.char_label(u, line, secs, u.height_m + 0.5, col.lightened(0.25))
	l.width = 520
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.font_size = 34
	lv.dialogue._speak(who, line, false, true)

# ---------------------------------------------------------------- actions (steps with "do": "f80_…")
static func action(lv: Node, n: String) -> void:
	match n:
		"f80_charis_out":   # he barges out of the house and up to the car
			var c: Unit = lv.charis
			c.global_position = Vector3(9.2, 0, -13.2)
			c.visible = true
			lv.play_sound("sfx_door", -4.0)
			lv.focus_override = (CAR_POS + lv.leader.global_position) / 2.0
			await _walk(lv, c, CHARIS_SPOT, 1.6, 4.0)
			lv.focus_override = null
		"f80_met":
			Game.set_flag("f80Met")
			Game.set_flag("charisMet")   # (progress: "Charis" outcome, ProgressData)
		"f80_start":
			Game.set_flag("f80Started")
			if Game.flag("trollChest") and not Game.flag("f80Tool"):   # old saves: the chest was opened before the tool was in it
				Game.set_flag("f80Tool")
			Game.start_quest(QUEST, TITLE, tracker())
			lv.play_sound("sting_quest", -4.0)
			lv.show_toast("New quest: " + TITLE, 2.6)
			refresh_note()
			_start_hunt(lv, false, false)   # (Ebain 12/02) Morgana has the keys from the start: follow him any time
		"f80_parts_check":
			var steps: Array
			if Game.flag("f80Fixed"):
				steps = [{ "who": "charis", "line": "Bro. Get my keys back from that cat." }] # DRAFT
			elif Game.flag("f80Hub") and not Game.flag("f80Keys"):   # (Ebain 12/02) no dialogue: just the prompt
				lv.show_toast(FS.KEYS_FIRST["line"], 2.6)
				VoiceLines.read_aloud(lv, FS.KEYS_FIRST["line"])   # Charis says it (no dialogue box)
				lv.objective("Get Charis's keys from Morgana.", _cat(lv).global_position if _cat(lv).visible else CAT_PATH[0])
				steps = []
			elif Game.flag("f80Hub"):
				steps = FS.HUB_IN_HAND
			elif Game.flag("f80Product") and Game.flag("f80Tool"):
				steps = FS.ALL_PARTS
			elif Game.flag("f80Product") and not Game.flag("f80Tool") and not lv.has_meta("f80_lawn_said"):
				lv.set_meta("f80_lawn_said", true)
				steps = FS.ONLY_PRODUCT + FS.CHATTER_HUB
			elif Game.flag("f80Product") or Game.flag("f80Tool"):
				steps = FS.MISSING + FS.CHATTER_HUB
			else:
				steps = FS.CHATTER_HUB
			await lv.run_nested(steps)
		"f80_house_open":
			lv.objective("Grab the crank hub from Charis's table.", Vector3(9.2, 0, -14.0))
		"f80_grab_hub":
			got_part(lv, "f80Hub", "Crank hub")
			lv.objective("Bring the crank hub to Charis.", CHARIS_SPOT)
		"f80_storm_in":
			var c: Unit = lv.charis
			lv.set_meta("f80_charis_back", c.global_position)
			lv.play_sound("sfx_door", -2.0)
			c.global_position = Vector3(340, 0, 3.4)
			c.visible = true
			lv.shake = 0.25
			await _walk(lv, c, Vector3(340.4, 0, -0.8), 2.4, 1.2)
			await _walk(lv, c, Vector3(336.9, 0, -2.5), 2.4, 1.2)
		"f80_storm_out":
			var c: Unit = lv.charis
			Game.set_flag("f80ShelfWarned")
			await _walk(lv, c, Vector3(340.4, 0, -0.8), 2.2, 1.2)
			await _walk(lv, c, Vector3(340, 0, 3.6), 2.2, 1.2)
			c.global_position = lv.get_meta("f80_charis_back", CHARIS_SPOT)
			c.visible = Game.flag("f80Met") and not Game.flag("f80Done")
		"f80_fix":
			await _fix(lv)
		"f80_cat_jingle":
			var cat := _cat(lv)
			cat.global_position = CAR_POS + Vector3(0, 0.75, 0.6)   # up on the hood
			cat.visible = true
			lv.play_sound("f80_keys", -2.0)
			lv.play_sound("f80_meow", -4.0)
			lv.hop(cat, 0.3)
			await lv.wait(0.5)
		"f80_keys_start":
			_start_hunt(lv, true)
		"f80_take_keys":
			Game.set_flag("f80Keys")
			var fob := _cat_keys(lv)
			if fob:
				fob.visible = false
			if lv.has_meta("f80_door_keys") and is_instance_valid(lv.get_meta("f80_door_keys")):
				lv.get_meta("f80_door_keys").visible = false
			lv.play_sound("f80_keys", -2.0)
			var hunt: Node = lv.get_meta("f80_hunt") if lv.has_meta("f80_hunt") else null
			if hunt:   # the hunt's over (Morgana stays sitting there)
				hunt.queue_free()
				lv.remove_meta("f80_hunt")
			refresh_note()
			lv.objective("Bring Charis everything." if Game.flag("f80Hub") else "", CHARIS_SPOT)
			got_part_toast(lv)
		"f80_cam_door":   # (Ebain 12/02) cut to the Mart door for Dulbers' pop-out
			lv.focus_override = DULBERS_SPOT + Vector3(1.2, 0, 1.6)
			lv.cam_target = lv.focus_override
		"f80_keys_to_mart":   # he pulls you in: the hunt is over, the real Mart scene runs next (f80.gd hunt)
			Game.set_flag("f80KeysMart")
			var hunt: Node = lv.get_meta("f80_hunt") if lv.has_meta("f80_hunt") else null
			if hunt:
				hunt.queue_free()
				lv.remove_meta("f80_hunt")
			lv.focus_override = null
			refresh_note()
		"f80_ride":
			await _ride(lv)
		"f80_finish":
			await _finish(lv)

# Walk an NPC during a conversation (run_dialogue freezes everyone, so unfreeze him for the walk), and if a wall or
# the timeout stops him, just put him there.
static func _walk(lv: Node, u: Unit, target: Vector3, speed: float, timeout: float) -> void:
	var was := u.frozen
	u.frozen = false
	await lv.walk_to(u, target, speed, timeout)
	u.frozen = was
	if Vector2(u.global_position.x - target.x, u.global_position.z - target.z).length() > 0.6:
		u.global_position = Vector3(target.x, u.global_position.y, target.z)

# ---- the fix: black screen, tool sounds, Charis yelling, the narrator, engine starts
static func _fix(lv: Node) -> void:
	if Game.flag("f80Fixed"):
		return
	# (Ebain 12/02) his narrator line, then his video (the fix, "Y'all had said Rat Hawk?", everyone piling in),
	# then the trio are in the car at the Mart. The video's own sound plays as is.
	await lv.run_nested(FS.FIX_NARRATOR)
	await lv.fade_out(0.6)
	lv.dialogue.hide_box()
	Game.set_flag("f80Fixed")
	var cover: ColorRect = await VideoCutscene.play(lv.hud, FIX_VIDEO, Color.BLACK, 60.0)
	if cover:
		cover.queue_free()
	Boolage.mark_seen(FIX_VIDEO)
	await _finish(lv, false)

# The car is the party's: Charis heads to Rat Hawk (he's at the slots there), the trio are in the F80 at the Mart.
static func _finish(lv: Node, fade := true) -> void:
	if fade:
		await lv.fade_out(0.6)
	Game.set_flag("f80Fixed")
	Game.set_flag("f80Keys")
	Game.set_flag("f80Done")
	Game.finish_quest(QUEST)
	place_charis(lv)
	if lv.has_meta("f80_prop_car"):   # the parked prop car goes; the drivable one takes over
		for k in ["f80_prop_car", "f80_prop_body"]:
			var n = lv.get_meta(k)
			if is_instance_valid(n):
				n.queue_free()
	var at := FINISH_POS
	lv.leader.global_position = at
	Game.flags["car_area"] = "mart"
	Game.flags["car_pos"] = Vector3.INF
	Game.flags["car_yaw"] = PI
	Game.set_flag("inCar")
	Game.set_flag("charisInCar")   # (Ebain 12/02) he rides with them until they first get out
	if lv.get("car_drive") == null:
		lv.car_drive = CarDrive.attach(lv)
	lv.objective("")
	lv.fade_in(0.8)
	await lv.wait(0.8)
	lv.show_toast("The F80 is yours to drive. [E] to get out, [R] for the stereo.", 4.0) # DRAFT

# ---- Morgana runs off with the keys
static func _start_hunt(lv: Node, fresh: bool, objective := true) -> void:
	if lv.has_meta("f80_hunt") or Game.flag("f80Keys") or Game.flag("f80KeysMart"):
		return
	var h := F80Hunt.new()
	h.lv = lv
	h.cat = _cat(lv)
	h.dulbers_mode = not Game.flag("martDone") and not Game.flag("dulbersDead")   # (Ebain 12/02) only BEFORE the Mart scene: Dulbers pops out and pulls you in. After it (fought / ran off) Morgana keeps the keys
	lv.add_child(h)
	lv.set_meta("f80_hunt", h)
	if not fresh:
		h.cat.global_position = CAT_PATH[0]
		_ground(lv, h.cat)
		h.cat.visible = true
	if objective:
		lv.objective("Follow Morgana (Bahgoots).", CAT_PATH[0])

static func _cat(lv: Node) -> Node3D:
	if lv.has_meta("f80_cat") and is_instance_valid(lv.get_meta("f80_cat")):
		return lv.get_meta("f80_cat")
	# (12/02) a holder at his feet + the model inside it as "Body". Before, the model's own feet-on-floor lift was
	# thrown away every frame (position.y = 0.02), so he walked half under the street. The hunt animates "Body".
	var cat := Node3D.new()
	cat.name = "Morgana"
	lv.add_child(cat)
	cat.global_position = Vector3(400, -50, 0)
	var body: Node3D = CharisProps._model(cat, CharisProps.CAT, 0.42, Vector3.ZERO, 0.0, true, true)
	if body == null:   # no cat model: a little box so the hunt still works
		body = Node3D.new()
		cat.add_child(body)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.25, 0.3, 0.5)
		mi.mesh = bm
		mi.position.y = 0.15
		body.add_child(mi)
	body.name = "Body"
	body.set_meta("rest_pos", body.position)
	body.set_meta("rest_scale", body.scale)
	var tag := Label3D.new()
	tag.text = "Morgana (Bahgoots)"
	tag.font_size = 26
	tag.pixel_size = 0.0055
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#ffcf9a")
	tag.no_depth_test = true
	tag.position = Vector3(0, 0.75, 0)
	cat.add_child(tag)
	# (Asar 12/02) Charis's real M3 key fob (the item picture) in Morgana's mouth while he runs
	var keys := Sprite3D.new()
	keys.name = "Keys"
	var kt := "res://assets/items/f80_keys.png"
	if ResourceLoader.exists(kt):
		keys.texture = load(kt)
		keys.pixel_size = 0.16 / maxf(1.0, float(keys.texture.get_height()))
	keys.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	keys.position = Vector3(0, 0.28, 0.22)
	keys.visible = not Game.flag("f80Keys")
	cat.add_child(keys)
	cat.visible = false
	lv.set_meta("f80_cat", cat)
	return cat

# Height of the walkable ground under p (world collision, layer 1), or p.y if nothing's there.
static func ground_y(lv: Node, p: Vector3) -> float:
	var space: PhysicsDirectSpaceState3D = lv.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 2.5, p.z), Vector3(p.x, p.y - 4.0, p.z), 1)
	var hit := space.intersect_ray(q)
	return float(hit["position"].y) if not hit.is_empty() else p.y

# Put a node's feet on the ground where it stands.
static func _ground(lv: Node, n: Node3D) -> void:
	n.global_position.y = ground_y(lv, Vector3(n.global_position.x, 0.0, n.global_position.z))

# the key fob Morgana carries (null if he has none)
static func _cat_keys(lv: Node) -> Sprite3D:
	if not lv.has_meta("f80_cat") or not is_instance_valid(lv.get_meta("f80_cat")):
		return null
	return (lv.get_meta("f80_cat") as Node3D).get_node_or_null("Keys") as Sprite3D

# ---- the ride to Rat Hawk: Charis drives the trio to the Old Ruins and parks there; the car is theirs now
static func _ride(lv: Node) -> void:
	lv.busy = true
	lv.play_sound("f80_engine_start", -2.0)
	await lv.wait(1.0)
	await lv.fade_out(1.0)
	await lv.run_nested(FS.RIDE_NARRATOR)
	Game.set_flag("f80Done")
	Game.finish_quest(QUEST)
	Game.flags["car_area"] = "ruins"
	Game.flags["car_pos"] = Vector3.INF   # = park it where the party arrives
	Game.set_flag("f80RideArrive")        # ruins.gd: Charis's two lines when you get there (car_drive.gd plays them)
	if lv.has_method("_to_ruins"):
		lv.stage = "end"
		await lv._to_ruins()
	else:
		Game.travel("res://ruins.tscn", "mart", lv.leader.id)


# ---------------------------------------------------------------- Rat Hawk: Charis on a slot the whole time (Ebain 11/28)
# (Asar 12/02) He's Asar's full-body photo (charis_casino.png: ticket + shot) from the start, no more off-screen swap.
const CASINO_TEX := "res://assets/characters/charis_casino.png"
static func casino_spawn(lv: Node) -> Unit:
	if not Game.flag("f80Done") or str(Game.flags.get("ratsDone", "")) == "":
		return null
	# (Asar 12/02) out in the slots aisle between the banks, where nothing blocks him (he used to stand behind a stool)
	var at := Vector3(18.6, 0, -15.6)
	var c: Unit = lv.spawn_npc("charis", "Charis", "charis", 1.75, at)
	var tag := Label3D.new()
	tag.text = "Charis (On A Heater)" # DRAFT
	tag.font_size = 30
	tag.pixel_size = 0.0065
	tag.outline_size = 8
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color("#ffcf9a")
	tag.position = Vector3(0, 2.05, 0)
	c.add_child(tag)
	_casino_swap(c)
	return c

static func casino_interactable(c: Unit) -> Dictionary:
	return { "id": "charis_slot", "label": "Charis", "verb": "Talk to", "node": c, "h": 2.1, "r": 2.0,
		"steps": FS.SLOT_TALK }

# (Asar 12/02) "Look at his win": his photo full screen, like an inspect. Any of E / Esc / click closes it.
static func casino_photo(lv: Node) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 60
	lv.add_child(layer)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.86)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	var pic := TextureRect.new()
	pic.texture = load("res://assets/characters/charis_casino.png")
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.set_anchors_preset(Control.PRESET_FULL_RECT)
	pic.offset_top = 40
	pic.offset_bottom = -70
	layer.add_child(pic)
	var cap := UITheme.lbl("Charis, on a heater", 30, Color("#ffcf9a"), UITheme.head_font())   # DRAFT
	cap.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cap.offset_top = -64
	cap.offset_bottom = -30
	layer.add_child(cap)
	var hint := UITheme.lbl("[E] / Esc  back", 15, Color(1, 1, 1, 0.65))
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.offset_top = -28
	hint.offset_bottom = -8
	layer.add_child(hint)
	UITheme.fade_in(dim)
	UITheme.fade_in(pic)
	if lv.ui_sfx: lv.ui_sfx.play()
	var tree := lv.get_tree()
	var t := 0.0
	while is_instance_valid(layer):
		await tree.process_frame
		t += lv.get_process_delta_time()
		if lv.shots_mode and t > 1.0:
			break
		if t > 0.25 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_cancel") \
				or Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			break
	if is_instance_valid(layer):
		layer.queue_free()
	await tree.process_frame

static func casino_process(_lv: Node, _c: Unit) -> void:
	pass   # (Asar 12/02) the off-screen look swap is gone: he's the photo from the start

static func _casino_swap(c: Unit) -> void:
	if ResourceLoader.exists(CASINO_TEX):
		c.base_tex = load(CASINO_TEX)
		c.base_h = 1.8   # full-body photo now (was a waist-up crop at 1.6)
		c.set_pose(c.base_tex, 1.8)

# Morgana's run: he trots to the next spot when you're close, waits for you at each stop, and sits at the end.
class F80Hunt extends Node:
	var lv: Node
	var cat: Node3D
	var i := 0                    # next point on CAT_PATH
	var waiting_keys := false     # at the end: keys (or Dulbers) ready
	var dulbers_mode := false
	var _wait_said := false
	var _stop_said := {}

	var _speed := 0.0             # eases in and out instead of snapping to full speed
	var _hold := 0.0              # sitting at a stop (seconds left)
	var _sit := 0.0               # 0 standing … 1 sitting (blended)
	var _phase := 0.0             # trot cycle

	func _process(delta: float) -> void:
		if lv == null or cat == null:
			return
		if lv.busy or waiting_keys:
			_animate(delta, false)
			return
		if i >= F80.CAT_PATH.size():
			_arrive_end()
			return
		var target: Vector3 = F80.CAT_PATH[i]
		if dulbers_mode and i == F80.CAT_PATH.size() - 1:
			target = F80.DULBERS_SPOT + Vector3(0.9, 0, 0.4)
		var lead: Vector3 = lv.leader.global_position
		var close := lead.distance_to(cat.global_position) < 6.5
		if _hold > 0.0:
			_hold -= delta
			_animate(delta, false)
			return
		if not close:
			if not _wait_said and i > 0 and lead.distance_to(cat.global_position) > 10.0:   # (only once he's actually running)
				_wait_said = true
				F80.bubble(lv, "lykor", F80.FS.CAT_WAIT["line"])
				lv.play_sound("f80_meow", -6.0)
			_animate(delta, false)
			return
		_wait_said = false
		var flat := Vector3(cat.global_position.x, 0, cat.global_position.z)
		var to := target - flat
		if to.length() < 0.15:
			cat.global_position = Vector3(target.x, cat.global_position.y, target.z)
			F80._ground(lv, cat)
			if CAT_STOPS_HAS(i) and not _stop_said.has(i):
				_stop_said[i] = true
				var st: Dictionary = F80.FS.STOP_DUMPSTER if F80.CAT_STOPS[i] == "dumpster" else F80.FS.STOP_LAMP
				F80.bubble(lv, st["who"], st["line"])
				lv.play_sound("f80_meow", -5.0)
				_hold = 2.2
				_speed = 0.0
			i += 1
			lv.objective("Follow Morgana (Bahgoots).", F80.CAT_PATH[mini(i, F80.CAT_PATH.size() - 1)])
			return
		# ease in, slow down for the last metre
		var want := 3.2 * clampf(to.length() / 1.0, 0.35, 1.0)
		_speed = move_toward(_speed, want, 6.0 * delta)
		var step: float = minf(to.length(), _speed * delta)
		var np := flat + to.normalized() * step
		cat.global_position = Vector3(np.x, F80.ground_y(lv, Vector3(np.x, cat.global_position.y, np.z)), np.z)
		cat.rotation.y = lerp_angle(cat.rotation.y, atan2(to.x, to.z) - PI / 2.0, minf(1.0, 10.0 * delta))
		_animate(delta, true)

	# Trot (bob, waddle, lean) while he moves; sit down and turn to look back at you while he waits.
	func _animate(delta: float, moving: bool) -> void:
		var body: Node3D = cat.get_node_or_null("Body")
		if body == null:
			return
		var rp: Vector3 = body.get_meta("rest_pos", Vector3.ZERO)
		var rs: Vector3 = body.get_meta("rest_scale", Vector3.ONE)
		_sit = move_toward(_sit, 0.0 if moving else 1.0, (5.0 if moving else 2.5) * delta)
		if moving:
			_phase += delta * (6.0 + _speed * 3.5)
		var amt := clampf(_speed / 3.2, 0.0, 1.0) * (1.0 - _sit)
		body.position = rp + Vector3(0, absf(sin(_phase)) * 0.035 * amt - 0.03 * _sit, 0)
		body.rotation = Vector3(sin(_phase) * 0.07 * amt, 0, -0.06 * amt + 0.12 * _sit)   # waddle + lean in, hips down when sitting
		body.scale = rs * Vector3(1.0 + 0.03 * _sit, 1.0 - 0.1 * _sit, 1.0)
		if not moving and _sit > 0.6 and lv.leader:   # look back at whoever's following
			var d: Vector3 = lv.leader.global_position - cat.global_position
			if Vector2(d.x, d.z).length() > 0.6:
				cat.rotation.y = lerp_angle(cat.rotation.y, atan2(d.x, d.z) - PI / 2.0, minf(1.0, 2.5 * delta))

	func _dulbers_pop() -> void:
		while lv.busy or lv.dialogue.active:
			await get_tree().create_timer(0.2).timeout
		await lv.run_dialogue(F80.dulbers_keys_steps())

	func CAT_STOPS_HAS(k: int) -> bool:
		return F80.CAT_STOPS.has(k)

	func _arrive_end() -> void:
		waiting_keys = true
		lv.play_sound("f80_keys", -3.0)
		if dulbers_mode:   # (Ebain 12/02) Dulbers pops out of the Mart on his own and pulls you into the real Mart scene
			var fob := F80._cat_keys(lv)
			if fob:
				fob.visible = false
			lv.objective("")
			_dulbers_pop()
		else:
			lv.objective("Take Charis's keys.", F80.CAT_PATH[-1])
