class_name Encounters
## Random encounter data and resolution. Encounters fire mid-travel;
## negative outcomes scale with map depth so the Trail gets meaner as you go.

static func pool() -> Array:
	return [
		{
			"id": "pirate_skiff", "title": "Pirate Skiff", "min_depth": 0.0, "weight": 10,
			"text": "A patched-together skiff burns hard on an intercept course. Its comm blares: \"Cut engines and prepare to be boarded.\"",
			"art": "res://assets/ships/pirate_skiff.png",
			"ambush": {"chance": 0.35, "hull_min": 1, "hull_max": 3, "fight_penalty": 0.15,
				"text": "A shot cracks across your bow before they even hail you — this crew has upgraded guns and wants to use them."},
			"choices": [
				{"label": "Fight them off", "success_chance": 0.55, "fight": true,
					"success": {"text": "Your shots crack their cockpit glass and they veer away. You pick salvage from what they jettisoned.", "fx": {"scrap": 6}},
					"failure": {"text": "They rake your hull twice before breaking off.", "fx": {"hull": -5, "crew_hurt": 2}}},
				{"label": "Pay their toll", "cost": {"scrap": 5},
					"success": {"text": "They take the scrap and peel away without a word.", "fx": {}}},
				{"label": "Burn hard and run", "cost": {"fuel": 3}, "success_chance": 0.7, "engine_bonus": true,
					"success": {"text": "You redline the drive and lose them in a debris field.", "fx": {}},
					"failure": {"text": "They land two shots before you finally slip away.", "fx": {"hull": -4}}},
			],
		},
		{
			"id": "asteroid_reach", "title": "Asteroid Reach", "min_depth": 0.0, "weight": 10,
			"text": "The lane ahead is thick with tumbling rock — a reach of shattered moon that never settled.",
			"choices": [
				{"label": "Thread the field", "success_chance": 0.6, "scanner_bonus": true,
					"success": {"text": "You find a clean line through and coast out the far side untouched.", "fx": {}},
					"failure": {"text": "A slow tumbler clips you where the scanner said nothing was.", "fx": {"hull": -6}}},
				{"label": "Go the long way around", "cost": {"fuel": 2, "food": 2},
					"success": {"text": "Two extra days of quiet, empty black. Boring is beautiful.", "fx": {}}},
			],
		},
		{
			"id": "derelict_freighter", "title": "Derelict Freighter", "min_depth": 0.0, "weight": 8,
			"text": "A freighter hangs dead in the black, running lights long cold. Her cargo doors are still sealed.",
			"choices": [
				{"label": "Send a boarding party", "success_chance": 0.65,
					"success": {"text": "The hold is half-looted, but half is plenty.", "fx": {"scrap": 5, "food": 4}},
					"failure": {"text": "Something is still alive in there. The party comes back running — not all of it well.", "fx": {"crew_hurt": 3, "crew_sick": 1}}},
				{"label": "Strip her plating from outside",
					"success": {"text": "Careful work with cutters. Not glamorous, but it pays.", "fx": {"scrap": 2}}},
				{"label": "Leave the dead alone",
					"success": {"text": "You give her a wide berth. Some doors are sealed for a reason.", "fx": {}}},
			],
		},
		{
			"id": "solar_flare", "title": "Solar Flare", "min_depth": 0.15, "weight": 8,
			"text": "The local star coughs. A wall of radiation is minutes out and your ship is the tallest thing in the sky.",
			"choices": [
				{"label": "Shelter behind a moon", "cost": {"fuel": 2},
					"success": {"text": "You tuck into the shadow and watch the storm scour past.", "fx": {}}},
				{"label": "Ride it out", "success_chance": 0.5, "plating_bonus": true,
					"success": {"text": "The hull crackles and the lights flicker, but she holds.", "fx": {}},
					"failure": {"text": "The storm cooks sensors and crew alike.", "fx": {"hull": -4, "crew_sick": 2}}},
			],
		},
		{
			"id": "escape_pod", "title": "Escape Pod", "min_depth": 0.0, "weight": 6,
			"text": "A pod tumbles across your bow, beacon stuttering. Someone is alive in there. Barely.",
			"choices": [
				{"label": "Take them aboard", "success_chance": 0.75,
					"success": {"text": "A grateful spacer, half-frozen but whole. They know their way around a ship.", "fx": {"crew_join": 1}},
					"failure": {"text": "They wake up feverish — and coughing. Now half the deck is coughing.", "fx": {"crew_join": 1, "crew_sick": 1}}},
				{"label": "Salvage the pod, leave the rest",
					"success": {"text": "The pod's alloy is worth something. You try not to think about the beacon.", "fx": {"scrap": 3}}},
			],
		},
		{
			"id": "fuel_leak", "title": "Fuel Leak", "min_depth": 0.1, "weight": 7,
			"text": "A gauge drops, then keeps dropping. Somewhere aft, your fuel is bleeding into the void.",
			"choices": [
				{"label": "Patch it under thrust", "success_chance": 0.6,
					"success": {"text": "Ugly weld, good seal. The gauge steadies.", "fx": {}},
					"failure": {"text": "The patch blows back. The engineer catches the worst of it.", "fx": {"crew_hurt": 3, "fuel": -2}}},
				{"label": "Let it bleed until dock",
					"success": {"text": "You watch the needle fall and do the math you don't like.", "fx": {"fuel": -4}}},
			],
		},
		{
			"id": "wandering_trader", "title": "Wandering Trader", "min_depth": 0.0, "weight": 7,
			"text": "A fat little trade barge flags you down, holds glowing with wares. \"Long haul, friend? Long hauls need supplies.\"",
			"choices": [
				{"label": "Buy fuel", "cost": {"scrap": 2},
					"success": {"text": "Good clean burn, decent price.", "fx": {"fuel": 4}}},
				{"label": "Buy rations", "cost": {"scrap": 2},
					"success": {"text": "Crates of vacuum-packed something. The crew doesn't ask.", "fx": {"food": 6}}},
				{"label": "Just trade news",
					"success": {"text": "You swap rumors of the road ahead and part ways friendly.", "fx": {}}},
			],
		},
		{
			"id": "meteor_swarm", "title": "Meteor Swarm", "min_depth": 0.35, "weight": 8,
			"text": "The proximity alarm screams. A swarm of fast rock is crossing your lane — too wide to miss entirely.",
			"choices": [
				{"label": "Evasive burn", "success_chance": 0.55, "engine_bonus": true,
					"success": {"text": "You dance the ship through the swarm like she's half her size.", "fx": {}},
					"failure": {"text": "Almost. The last stone rings the hull like a bell.", "fx": {"hull": -5}}},
				{"label": "Brace and take it",
					"success": {"text": "You put the cargo pods between you and the worst of it.", "fx": {"hull": -3}}},
			],
		},
		{
			"id": "spore_cloud", "title": "Spore Cloud", "min_depth": 0.3, "weight": 7,
			"text": "The forward filters clog with something organic — a drifting cloud of spores, glittering and wrong.",
			"choices": [
				{"label": "Vent the decks and scrub", "cost": {"food": 3},
					"success": {"text": "You burn three days of rations sterilizing everything. Worth it.", "fx": {}}},
				{"label": "Seal up and push through", "success_chance": 0.5,
					"success": {"text": "The seals hold. The ship smells like rain for a week.", "fx": {}},
					"failure": {"text": "The spores find a way in. They always find a way in.", "fx": {"crew_sick": 2}}},
			],
		},
		{
			"id": "plague_barge", "title": "Plague Barge", "min_depth": 0.4, "weight": 6,
			"text": "A colony barge limps past, hull painted with quarantine sigils. They're begging for medical help on all channels.",
			"choices": [
				{"label": "Render aid", "success_chance": 0.6,
					"success": {"text": "Your crew does what it can. The survivors press salvage into your hands.", "fx": {"scrap": 8}},
					"failure": {"text": "You help them. Their sickness helps itself to your crew.", "fx": {"crew_sick": 2}}},
				{"label": "Pass by, comms dark",
					"success": {"text": "You run silent and don't look back. Nobody talks at dinner.", "fx": {}}},
			],
		},
		{
			"id": "pirate_cruiser", "title": "Pirate Cruiser", "min_depth": 0.55, "weight": 9,
			"text": "This one isn't a skiff. A gun-heavy cruiser slides out of a dust bank, weapons already hot. Out here, nobody would ever know.",
			"art": "res://assets/ships/pirate_cruiser.png",
			"ambush": {"chance": 0.4, "hull_min": 2, "hull_max": 4, "fight_penalty": 0.15,
				"text": "Their opening salvo rakes your hull mid-hail. No demands yet — they're enjoying this."},
			"choices": [
				{"label": "Stand and fight", "success_chance": 0.4, "fight": true,
					"success": {"text": "A lucky shot finds their magazine. The salvage field is very generous.", "fx": {"scrap": 12}},
					"failure": {"text": "They carve you up for sport before a patrol ping scares them off.", "fx": {"hull": -8, "crew_hurt": 4}}},
				{"label": "Pay tribute", "cost": {"scrap": 10},
					"success": {"text": "They strip your hold of the good stuff and let you limp on.", "fx": {}}},
				{"label": "Full burn for the deep black", "cost": {"fuel": 4}, "success_chance": 0.55, "engine_bonus": true,
					"success": {"text": "You dive into a radiation shoal they won't follow through.", "fx": {}},
					"failure": {"text": "Their guns reach further than your courage.", "fx": {"hull": -6}}},
			],
		},
		{
			"id": "void_signal", "title": "The Signal", "min_depth": 0.6, "weight": 6,
			"text": "Every screen fills with the same slow pulse. It isn't on any registry. It sounds — and this is the wrong word, everyone agrees it's the wrong word — like singing.",
			"choices": [
				{"label": "Follow it", "success_chance": 0.5,
					"success": {"text": "The song leads to a cache from some vanished expedition, still sealed, still full.", "fx": {"scrap": 14}},
					"failure": {"text": "You find nothing. On the third watch, one of your crew walks out the airlock, smiling.", "fx": {"crew_lost": 1}}},
				{"label": "Jam it and burn past",
					"success": {"text": "The song fades behind you. Nobody sleeps well anyway.", "fx": {}}},
			],
		},
	]

static func pick(gs) -> Dictionary:
	var depth: float = gs.depth()
	var candidates := pool().filter(func(e): return e["min_depth"] <= depth)
	# Skip anything seen recently, as long as that leaves a real choice.
	var fresh := candidates.filter(func(e): return not e["id"] in gs.recent_encounters)
	if fresh.size() >= 2:
		candidates = fresh
	var total := 0
	for e in candidates:
		total += e["weight"]
	var roll: int = gs.rng.randi_range(1, total)
	var chosen: Dictionary = candidates[0]
	for e in candidates:
		roll -= e["weight"]
		if roll <= 0:
			chosen = e
			break
	gs.recent_encounters.append(chosen["id"])
	while gs.recent_encounters.size() > 4:
		gs.recent_encounters.pop_front()
	return chosen

## Small mid-travel crew incidents: no choice card, just consequences in the log.
## Stress fights are likelier right after a pirate encounter.
static func roll_incident(gs, after_pirate: bool) -> Array:
	var chance := 0.12
	if after_pirate:
		chance += 0.15
	if gs.rng.randf() >= chance:
		return []
	var lines := []
	var stress: bool = gs.rng.randf() < (0.65 if after_pirate else 0.4)
	if stress and gs.alive_crew().size() >= 2:
		if after_pirate:
			lines.append("Nerves are still raw from the pirates. A fight breaks out belowdecks.")
		else:
			lines.append("Tempers snap belowdecks — a fight breaks out over nothing.")
		lines += gs.apply_effects({"crew_hurt": gs.rng.randi_range(1, 2)})
		if gs.rng.randf() < 0.5:
			lines += gs.apply_effects({"crew_hurt": 1})
	elif gs.food > 0:
		lines.append("A ration crate turns out green inside. Someone already ate from it.")
		lines += gs.apply_effects({"crew_hurt": 1, "food": -1})
	return lines

## Rolls a choice's outcome. Module tiers shift the odds; damage scales with depth.
## `fight_penalty` comes from ambush-variant pirates with upgraded ships.
static func resolve_choice(choice: Dictionary, gs, fight_penalty := 0.0) -> Dictionary:
	var chance: float = choice.get("success_chance", 1.0)
	if choice.get("fight", false):
		chance += gs.fight_bonus() - fight_penalty
	if choice.get("engine_bonus", false):
		chance += 0.1 * gs.module_tier("engine")
	if choice.get("scanner_bonus", false):
		chance += 0.12 * gs.module_tier("scanner")
	if choice.get("plating_bonus", false):
		chance += 0.12 * gs.module_tier("plating")
	chance = clampf(chance, 0.05, 0.98)
	var ok: bool = gs.rng.randf() < chance
	var branch: Dictionary
	if ok or not choice.has("failure"):
		branch = choice["success"]
	else:
		branch = choice["failure"]
	var fx := {}
	var dscale: float = 1.0 + gs.depth() * 1.5
	for k in branch.get("fx", {}):
		var v = branch["fx"][k]
		if (k == "hull" or k == "fuel" or k == "food" or k == "scrap") and v < 0:
			v = int(round(v * dscale))
		elif k == "crew_hurt":
			v = maxi(1, int(round(v * (0.7 + gs.depth()))))
		fx[k] = v
	return {"ok": ok, "text": branch["text"], "fx": fx}
