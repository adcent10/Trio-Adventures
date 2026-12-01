extends Node

var ok := true

func _ready() -> void:
	_run.call_deferred()

func check(cond: bool, what: String) -> void:
	print("  ", "ok  " if cond else "FAIL", "  ", what)
	if not cond:
		ok = false

func lv() -> Node:
	return get_tree().current_scene

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func wait_scene(name: String) -> void:
	for i in 200:
		await wait(0.25)
		var sc := lv()
		if sc and sc.scene_file_path.ends_with(name) and sc.get("leader") != null and not Game.changing:
			await wait(1.0)
			return

func free_up() -> void:   # click through any dialogue
	for i in 200:
		var sc := lv()
		if sc and sc.get("dialogue") and sc.dialogue.active:
			if not sc.dialogue._choices.is_empty():
				sc.dialogue._picked.emit(0)
			else:
				sc.dialogue._next.emit()
		elif sc and not sc.busy:
			return
		await wait(0.25)

func _run() -> void:
	Game.title_mode = false
	Game.dev_autowin = false
	for f in ["martDone", "trailDone", "ruinsStarted", "f80Met", "f80Started", "f80Fixed", "f80Keys", "f80Done", "f80RideArrive"]:
		Game.set_flag(f)
	Game.flags["ratsDone"] = "business"
	Game.flags["car_area"] = "ruins"
	Game.flags["car_pos"] = Vector3.INF
	print("F80 TEST: the ride arrives at the ruins")
	Game.travel("res://ruins.tscn", "mart", "xylo")
	await wait_scene("ruins.tscn")
	await wait(1.5)
	await free_up()
	await wait(1.0)
	var cd = lv().car_drive
	check(cd != null and cd.car != null, "the car is parked at the ruins")
	check(not Game.flag("f80RideArrive"), "Charis's arrival lines played")
	# drive it back to the Mart (car comes along)
	cd.enter()
	check(cd.driving and Game.flag("inCar"), "in the car")
	Game.travel("res://mart.tscn", "ruins", lv().leader.id)
	await wait_scene("mart.tscn")
	await wait(1.5)
	cd = lv().car_drive
	check(cd != null and cd.driving, "drove into the Mart: still driving")
	check(lv().charis.visible == false, "Charis isn't at the Mart any more")
	# switch characters while driving (Ebain 11/30: you phased through the map)
	check(cd.engine == null and cd.idle == null, "no engine loops in the car, just the cold start (Ebain 11/30)")
	var was = lv().leader
	var nxt = lv().party.filter(func(u): return u != was)[0]
	lv().set_leader(nxt)
	await wait(1.5)
	var L = lv().leader
	check(L == nxt and L.collision_mask != 0 and L.global_position.y > -0.5, "switched driver keeps collision, stays on the ground (y %.2f)" % L.global_position.y)
	check(was.collision_mask == 0 and L.walk_speed == cd.DRIVE_SPEED and was.walk_speed < cd.DRIVE_SPEED, "old driver rides along, new one has the car speed")
	check(cd.driving and cd.car.global_position.distance_to(Vector3(L.global_position.x, 0, L.global_position.z)) < 0.5, "the car follows the new driver")
	# a fight: everyone steps out
	var res: String = ""
	Game.dev_autowin = true
	res = await lv().fight("goblin_patrol")
	Game.dev_autowin = false
	check(not cd.driving and lv().party.all(func(u): return u.visible), "fight → stepped out, car idles")
	# walk into the cave without the car: it waits at the Mart
	cd.enter()
	Game.travel("res://cave.tscn", "mart", lv().leader.id)
	await wait_scene("cave.tscn")
	await wait(1.0)
	check(not Game.flag("inCar") and str(Game.flags.get("car_area")) == "mart", "the cave: the car waits at the Mart")
	var c = lv().charis_slot
	check(c != null, "Charis is at the slots")
	if c:
		Game.set_flag("charisSlotSeen")
		lv().place_party(Vector3(0, 0, 30), Vector3(0, 0, 1))   # walk far away: he's off screen
		await wait(1.5)
		check(Game.flag("charisSwapped"), "off screen → switched to the new picture")
		check(c.sprite.texture.resource_path.ends_with("charis_casino.png"), "the new picture is on him")
	# Pull Up in battle.gd
	var B = load("res://scripts/combat/battle.gd")
	var b = B.new("goblin_patrol", { "party": ["skorn", "lykor", "xylo"] })
	check(b.can_pullup(), "Pull Up is offered")
	var before := 0
	for e in b.alive(b.enemies):
		before += e["hp"]
	var evs: Array = b.party_act(b.party[0], { "type": "pullup" }, { "timing": "perfect" })
	var after := 0
	for e in b.enemies:
		after += e["hp"]
	check(after < before and not b.can_pullup(), "Pull Up hits every enemy, once per fight (%d → %d HP)" % [before, after])
	check(evs.any(func(e): return e.get("t", "") == "pullup"), "Pull Up event for the view")
	print("F80 TEST: ", "ALL OK" if ok else "FAILED")
	get_tree().quit()
