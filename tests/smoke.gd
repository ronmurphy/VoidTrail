extends SceneTree
## Headless smoke test: run with
##   godot --headless --path . -s tests/smoke.gd
## Checks map connectivity, exercises every encounter choice, and
## simulates full runs end to end with random decisions.

var failures := 0

func _initialize() -> void:
	_test_map_connectivity()
	_test_all_encounters()
	_test_salvage()
	_test_full_runs()
	if failures == 0:
		print("SMOKE OK")
	else:
		print("SMOKE FAILED: %d problem(s)" % failures)
	quit(1 if failures > 0 else 0)

func _fail(msg: String) -> void:
	failures += 1
	print("FAIL: " + msg)

func _fresh_state():
	var gs = load("res://scripts/game_state.gd").new()
	gs.new_game()
	return gs

func _test_map_connectivity() -> void:
	for seed_i in 40:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_i
		var m := MapGen.generate(rng)
		var nodes: Array = m["nodes"]
		var last_id: int = nodes.size() - 1
		var seen := {0: true}
		var queue := [0]
		while queue.size() > 0:
			var id: int = queue.pop_front()
			for eid in nodes[id]["edges"]:
				if not seen.has(eid):
					seen[eid] = true
					queue.append(eid)
		if not seen.has(last_id):
			_fail("seed %d: end node unreachable from start" % seed_i)
		for n in nodes:
			if n["id"] != last_id and n["edges"].is_empty():
				_fail("seed %d: node %d has no outgoing edges" % [seed_i, n["id"]])

func _test_all_encounters() -> void:
	var gs = _fresh_state()
	for e in Encounters.pool():
		for required in ["id", "title", "text", "min_depth", "weight", "choices"]:
			if not e.has(required):
				_fail("encounter missing key '%s'" % required)
		for c in e["choices"]:
			if c.get("success_chance", 1.0) < 1.0 and not c.has("failure"):
				_fail("%s / '%s': chancy choice with no failure branch" % [e["id"], c["label"]])
			for trial in 10:
				var r := Encounters.resolve_choice(c, gs)
				if not r.has("text") or not r.has("fx"):
					_fail("%s / '%s': bad resolve result" % [e["id"], c["label"]])
				gs.apply_effects(r["fx"])
				# Reset so one encounter's damage can't mask another's bug.
				gs.fuel = 20
				gs.food = 20
				gs.hull = 20
				gs.scrap = 20
				for crew in gs.crew:
					crew["health"] = 10
					crew["dead"] = false
					crew["sick"] = false
	gs.free()

func _test_salvage() -> void:
	var gs = _fresh_state()
	gs.install_module("plating", ModuleCatalog.CATALOG["plating"][2].duplicate())
	if gs.max_hull != 50:
		_fail("tier-2 plating should give 50 max hull, got %d" % gs.max_hull)
	var scrap_before: int = gs.scrap
	gs.sell_module_tier("plating")
	if gs.module_tier("plating") != 1:
		_fail("selling tier-2 plating should leave tier 1")
	if gs.scrap != scrap_before + gs.SALVAGE_VALUE:
		_fail("salvage should pay %d scrap" % gs.SALVAGE_VALUE)
	if gs.max_hull != 40 or gs.hull > gs.max_hull:
		_fail("selling plating should shrink and clamp hull (max %d, hull %d)" % [gs.max_hull, gs.hull])
	gs.sell_module_tier("plating")
	gs.sell_module_tier("plating")
	if gs.module_tier("plating") != 0:
		_fail("selling below tier 0 should be a no-op at 0")
	gs.free()

func _test_full_runs() -> void:
	var wins := 0
	var losses := 0
	for run_i in 60:
		var gs = _fresh_state()
		var outcome := _play_run(gs)
		if outcome == "win":
			wins += 1
		elif outcome == "loss":
			losses += 1
		else:
			_fail("run %d ended in a bad state: %s" % [run_i, outcome])
		gs.free()
	print("simulated runs: %d wins / %d losses" % [wins, losses])
	if wins == 0:
		_fail("no simulated run ever won — balance is likely broken")
	if losses == 0:
		print("note: no losses in simulation (random play wins every time — too easy?)")

## Plays one run with random-but-legal decisions, mirroring the game loop.
func _play_run(gs) -> String:
	for step in 60:
		var cur: Dictionary = gs.current_node()
		if cur["type"] == "end":
			return "win"
		# Dock: greedy top-ups, mirroring station prices.
		while gs.scrap >= 2 and gs.fuel < 10:
			gs.scrap -= 2
			gs.fuel += 2
		while gs.scrap >= 2 and gs.food < 10:
			gs.scrap -= 2
			gs.food += 4
		while gs.scrap >= 3 and gs.hull < gs.max_hull - 6:
			gs.scrap -= 3
			gs.hull = clampi(gs.hull + 6, 0, gs.max_hull)
		if gs.fuel < gs.jump_cost():
			return "loss"
		var edges: Array = cur["edges"]
		var target: int = edges[gs.rng.randi_range(0, edges.size() - 1)]
		gs.fuel = maxi(0, gs.fuel - gs.jump_cost())
		var days: int = gs.travel_days(cur["id"], target)
		for d in days:
			gs.pass_day()
			if gs.check_defeat() != "":
				return "loss"
			if d < days - 1 and gs.rng.randf() < gs.encounter_chance():
				var enc := Encounters.pick(gs)
				var penalty := 0.0
				if enc.has("ambush") and gs.rng.randf() < enc["ambush"]["chance"]:
					penalty = enc["ambush"]["fight_penalty"]
					gs.apply_effects({"hull": -gs.rng.randi_range(enc["ambush"]["hull_min"], enc["ambush"]["hull_max"])})
					if gs.check_defeat() != "":
						return "loss"
				var affordable: Array = enc["choices"].filter(func(c):
					var cost: Dictionary = c.get("cost", {})
					for k in cost:
						if gs.get(k) < cost[k]:
							return false
					return true)
				if affordable.is_empty():
					affordable = [enc["choices"][0]]
				var choice: Dictionary = affordable[gs.rng.randi_range(0, affordable.size() - 1)]
				var cost: Dictionary = choice.get("cost", {})
				for k in cost:
					gs.set(k, maxi(0, gs.get(k) - cost[k]))
				var r := Encounters.resolve_choice(choice, gs, penalty)
				gs.apply_effects(r["fx"])
				if gs.check_defeat() != "":
					return "loss"
			else:
				Encounters.roll_incident(gs, false)
				if gs.check_defeat() != "":
					return "loss"
		gs.current_node_id = target
		gs.node_by_id(target)["visited"] = true
		gs.scrap += 2 + int(gs.depth() * 4.0)
	return "stuck"
