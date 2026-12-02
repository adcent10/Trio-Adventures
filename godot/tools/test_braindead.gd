# Braindead difficulty (Ebain 12/02): a kid who only ever presses ATTACK (and HEAL when someone's low) never loses,
# even against the bosses, and fights don't drag on.
# godot --headless --path godot --audio-driver Dummy --script res://tools/test_braindead.gd → "BRAINDEAD TEST: ALL OK"
extends SceneTree

const BattleT = preload("res://scripts/combat/battle.gd")
const D = preload("res://scripts/combat/combat_data.gd")

func _init() -> void:
	var ok := true
	var bd := -1
	for i in D.DIFFICULTY.size():
		if D.DIFFICULTY[i].get("braindead", false):
			bd = i
	print("BRAINDEAD TEST: difficulty index ", bd)
	ok = ok and bd == 3
	var fights := [["goblins", 1], ["dulbers", 2], ["giant", 3], ["rat_colony", 2], ["dulbers_ambush", 3], ["mattias", 3]]
	for f in fights:
		var wins := 0
		var lost := 0
		var turns := 0
		for k in 20:
			var b = BattleT.new(f[0], { "party": ["skorn", "lykor", "xylo"], "level": f[1], "inv": {}, "difficulty": bd, "seed": 100 + k })
			var guard := 0
			while b.result() == "" and guard < 600:
				guard += 1
				var r: Dictionary = b.next_actor()
				if b.result() != "" or r["skip"]:
					continue
				var u: Dictionary = r["u"]
				if u["side"] == "party":
					turns += 1
					var low := b.alive(b.party).any(func(p): return p["hp"] < p["max_hp"] * 0.25)
					var a := { "type": "bd_heal" } if low else { "type": "move", "slot": "main", "target": b.alive(b.enemies)[0] }
					b.party_act(u, a, { "timing": "perfect", "roll": 4, "rolls": [3, 4] })
				else:
					var acts: int = b.enemy_actions(u)
					var done := 0
					var g2 := 0
					while done < acts and b.result() == "" and u["hp"] > 0 and g2 < 6:
						g2 += 1
						b.begin_action(u, done)
						var it: Dictionary = b.enemy_plan(u)
						b.enemy_resolve(u, it, "perfect" if it["kind"] == "hit" else "")
						if not it.get("free", false):
							done += 1
				for p in b.party:   # nobody ever drops
					if p["hp"] <= 0:
						lost += 1
			if b.result() == "win":
				wins += 1
		print("  %-16s wins %d/20  party turns/fight %.1f  times someone hit 0 HP: %d" % [f[0], wins, turns / 20.0, lost])
		ok = ok and wins == 20 and lost == 0
	print("BRAINDEAD TEST: ", "ALL OK" if ok else "FAILED")
	quit()
