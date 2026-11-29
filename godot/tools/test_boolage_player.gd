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

func _run() -> void:
	# a finished-F80 run, remembered the way Game.save_game does it
	Game.reset()
	for f in ["campLit", "campDone", "trailDone", "villageOpen", "martDone", "ruinsStarted", "f80Met", "f80Started", "f80Fixed", "f80Keys", "f80Done", "tvWatched"]:
		Game.set_flag(f)
	Game.flags["ratsDone"] = "business"
	Boolage.remember(Game.state_dict())
	check(Boolage.unlocked(), "unlocked after a run with f80Done")
	var before := Game.read_save("1")
	Game.title_mode = true
	Boolage.enter_mode()
	await wait_scene("boolage.tscn")
	check(Game.boolage and not Game.title_mode, "in Boolage Mode")
	var cd = lv().car_drive
	check(cd != null and cd.car != null, "the F80 is parked at the spot")
	check(Boolage.seen_videos().size() >= 2, "TV has the seen videos (%d)" % Boolage.seen_videos().size())
	# get in, turn the stereo on, drive to the village with the sign
	cd.enter()
	cd._radio_play("prophecy_of_metocy")
	await wait(0.5)
	Game.travel("res://village.tscn", "trail", lv().leader.id)
	await wait_scene("village.tscn")
	await wait(1.0)
	cd = lv().car_drive
	check(cd != null and cd.driving, "drove into the village: still in the car")
	check(cd != null and cd.is_radio_on() and cd.radio_song == "prophecy_of_metocy", "the stereo kept playing")
	check(lv().roamers.all(func(g): return g["done"]), "no patrols in the village")
	var res: String = await lv().fight("goblin_patrol")
	check(res == "fled", "fights don't happen (%s)" % res)
	check(not Game.save_game("1", lv()), "no saving")
	# a place the run hasn't opened → back to the spot
	Game.goto("res://summit.tscn")
	await wait_scene("boolage.tscn")
	check(lv().scene_file_path.ends_with("boolage.tscn"), "closed area sends you back to the spot")
	var after := Game.read_save("1")
	check(after.get("time", 0) == before.get("time", 0), "save slot 1 untouched")
	Boolage.leave()
	await wait(3.0)
	check(not Game.boolage and Game.title_mode, "left Boolage Mode")
	DirAccess.remove_absolute(Boolage.BASE_PATH)
	print("BOOLAGE TEST: ", "ALL OK" if ok else "FAILED")
	get_tree().quit()
