# Chaos Events (handoff 12/02): each D.CHAOS_FIGHT event forced through the real rules (no Game, no view).
# godot --headless --path godot --audio-driver Dummy --script res://tools/test_chaos.gd → "CHAOS TEST: ALL OK"
extends SceneTree

const BattleT = preload("res://scripts/combat/battle.gd")
const D = preload("res://scripts/combat/combat_data.gd")

func _init() -> void:
	var ok := true
	var total := 0.0
	for c in D.CHAOS_FIGHT:
		total += c["chance"]
	print("CHAOS TEST: %d once-per-fight events, about %.1f%% of fights get one" % [D.CHAOS_FIGHT.size(), total * 100.0])
	for c in D.CHAOS_FIGHT:
		var b = BattleT.new("goblin_patrol", { "party": ["skorn", "lykor", "xylo"], "level": 2, "inv": { "beer": 1 }, "chaos": c["id"], "seed": 7 })
		ok = ok and b.chaos_pending == c["id"]
		for p in b.party:   # hurt everyone a bit so heals show
			p["hp"] = p["max_hp"] - 30
		var first: Array = b.roll_chaos()
		var ev: Array = b.roll_chaos()   # fires on the 2nd enemy turn
		var head: Dictionary = ev[0] if not ev.is_empty() else {}
		var good: bool = first.is_empty() and head.get("t", "") == "chaos" and head.get("id", "") == c["id"] and head.get("name", "") == c["name"] and is_equal_approx(float(head.get("chance", 0.0)), c["chance"])
		var note := ""
		match c["id"]:
			"metocy_rain":
				good = good and b.party.all(func(p): return p["st"].has("tripping")) and b.alive(b.enemies).all(func(e): return e["st"].has("tripping"))
			"haggle_sale":
				var n := 0
				for id in b.bags:
					for k in b.bags[id]:
						n += int(b.bags[id][k])
				note = "bag items %d" % n
				good = good and n == 2
			"chief_keg":
				good = good and b.party.all(func(p): return p["hp"] == p["max_hp"] - 5 and p["st"].has("buzzed"))
			"goblin_pickpocket":
				good = good and b.total_items("beer") == 0
			"deloye_float":
				good = good and b.party.all(func(p): return b.faded_ids.has(p["id"]))
			"johns_orb":
				good = good and b.member("xylo")["meter"] == 100 and b.alive(b.enemies).all(func(e): return e["st"].get("lore", 0) == 3)
		var again: Array = b.roll_chaos() + b.roll_chaos() + b.roll_chaos()
		good = good and not again.any(func(e): return e.get("t", "") == "chaos")   # max one per fight
		print("  %-18s %s %s" % [c["id"], "ok" if good else "FAIL", note])
		ok = ok and good
	# the pickpocket with no Beezy: Down Bad
	var b2 = BattleT.new("goblin_patrol", { "party": ["skorn"], "level": 2, "inv": {}, "chaos": "goblin_pickpocket", "seed": 3 })
	b2.roll_chaos()
	b2.roll_chaos()
	var db: bool = b2.party[0]["st"].has("downbad")
	print("  pickpocket, no Beezy → Down Bad: ", db)
	ok = ok and db
	print("CHAOS TEST: ", "ALL OK" if ok else "FAILED")
	quit()
