extends Node
## Autoload singleton holding the full run state: resources, crew, ship, map.

signal state_changed

const MAX_CREW := 6
const MAX_CREW_HEALTH := 10
const CREW_NAMES := ["Okafor", "Reyes", "Tanaka", "Vasquez", "Bell", "Ivanov", "Osei", "Lindgren", "Moreau", "Adler", "Singh", "Costa"]
const SHIP_ART := [
	"res://assets/ships/main_ship_1.png",
	"res://assets/ships/main_ship_2.png",
	"res://assets/ships/main_ship_3.png",
]
const CREW_ART := [
	"res://assets/people/alien_pirate_female.png",
	"res://assets/people/aquatic_diplomat_female.png",
	"res://assets/people/biomechanical_cyborg.png",
	"res://assets/people/crystalline_alien.png",
	"res://assets/people/human_military_male.png",
	"res://assets/people/humanoid_merchant_female.png",
	"res://assets/people/nomadic_shaman.png",
	"res://assets/people/robot_engineer.png",
	"res://assets/people/rugged_scavenger_male.png",
]

var rng := RandomNumberGenerator.new()

var run_active := false
var day := 0
var fuel := 0
var food := 0
var hull := 0
var max_hull := 30
var scrap := 0
var crew: Array = []
var modules: Dictionary = {}
var map_data: Dictionary = {}
var current_node_id := 0
var recent_encounters: Array = []
var stats: Dictionary = {}
var ship_art := ""
var portrait_pool: Array = []

func new_game() -> void:
	rng.randomize()
	day = 0
	fuel = 16
	food = 20
	scrap = 12
	modules = ModuleCatalog.starting_modules()
	max_hull = 30
	hull = max_hull
	ship_art = SHIP_ART[rng.randi_range(0, SHIP_ART.size() - 1)]
	portrait_pool = CREW_ART.duplicate()
	portrait_pool.shuffle()
	crew.clear()
	var names := CREW_NAMES.duplicate()
	names.shuffle()
	for i in 4:
		crew.append(_make_crew(names[i]))
	map_data = MapGen.generate(rng)
	current_node_id = 0
	recent_encounters.clear()
	stats = {
		"waypoints": 1, "encounters": 0, "incidents": 0,
		"fights_won": 0, "fights_lost": 0,
		"rations_eaten": 0, "fuel_spent": 0, "hull_damage": 0,
		"scrap_earned": 0, "scrap_spent": 0,
	}
	node_by_id(0)["visited"] = true
	run_active = true
	state_changed.emit()

func _make_crew(cname: String) -> Dictionary:
	if portrait_pool.is_empty():
		portrait_pool = CREW_ART.duplicate()
		portrait_pool.shuffle()
	return {"name": cname, "health": MAX_CREW_HEALTH, "sick": false, "dead": false,
		"portrait": portrait_pool.pop_back()}

func node_by_id(id: int) -> Dictionary:
	return map_data["nodes"][id]

func current_node() -> Dictionary:
	return node_by_id(current_node_id)

func depth() -> float:
	var cols: int = map_data["cols"]
	return float(current_node()["col"]) / float(cols - 1)

func module_tier(slot: String) -> int:
	return modules[slot]["tier"]

func jump_cost() -> int:
	return maxi(2, 4 - module_tier("engine"))

## Real travel time: map distance at ~48 units/day. Longer reaches, longer legs.
func travel_days(a: int, b: int) -> int:
	var dist: float = node_by_id(a)["pos"].distance_to(node_by_id(b)["pos"])
	return clampi(int(round(dist / 48.0)), 2, 7)

## True when even converting every scrap into fuel at this dock can't reach
## jump range. The dock always offers settling, so this is a fate, not a fail.
func doomed_at_dock() -> bool:
	var fuel_per_buy: int = 4 if current_node()["type"] == "depot" else 2
	var buys := int(scrap / 2.0)
	return fuel + buys * fuel_per_buy < jump_cost()

## What the nav computer *claims* the trip will take. Each waypoint has a fixed
## over/under bias; better scanners cut through it.
func estimated_days(target_id: int) -> int:
	var actual := travel_days(current_node_id, target_id)
	var bias: int = node_by_id(target_id)["est_bias"]
	var tier := module_tier("scanner")
	if tier >= 2:
		bias = 0
	elif tier == 1:
		bias = int(bias / 2.0)
	return maxi(1, actual + bias)

func encounter_chance() -> float:
	return clampf(0.28 + depth() * 0.5 - 0.08 * module_tier("scanner"), 0.05, 0.9)

func fight_bonus() -> float:
	return 0.2 * module_tier("weapon")

func alive_crew() -> Array:
	return crew.filter(func(c): return not c["dead"])

## Emergency salvage: strip one tier off a module for flat scrap. Always a net
## loss versus purchase price — desperation has a price.
const SALVAGE_VALUE := 6

func sell_module_tier(slot: String) -> void:
	var tier: int = module_tier(slot)
	if tier <= 0:
		return
	var lower: Dictionary = ModuleCatalog.CATALOG[slot][tier - 1].duplicate()
	modules[slot] = lower
	if slot == "plating":
		max_hull = 30 + 10 * int(lower["tier"])
		hull = mini(hull, max_hull)
	scrap += SALVAGE_VALUE
	stats["scrap_earned"] += SALVAGE_VALUE
	state_changed.emit()

func install_module(slot: String, mod: Dictionary) -> void:
	modules[slot] = mod
	if slot == "plating":
		var new_max: int = 30 + 10 * int(mod["tier"])
		hull += new_max - max_hull
		max_hull = new_max
	state_changed.emit()

## Spend scrap at a dock (tracked for the run report).
func spend(n: int) -> void:
	scrap = maxi(0, scrap - n)
	stats["scrap_spent"] += n
	state_changed.emit()

## Daily rations: crew eat, so every extra hand is another mouth.
func food_upkeep() -> int:
	return int(ceil(alive_crew().size() / 2.0))

## One day of travel: rations tick down, sickness runs its course.
func pass_day() -> Array:
	var lines := []
	day += 1
	if food >= food_upkeep():
		food -= food_upkeep()
		stats["rations_eaten"] += food_upkeep()
	else:
		stats["rations_eaten"] += food
		food = 0
		lines.append("No rations left. The crew starves.")
		for c in alive_crew():
			c["health"] -= 1
	for c in alive_crew():
		if c["sick"]:
			c["health"] -= 1
			if rng.randf() < 0.25:
				c["sick"] = false
				lines.append("%s has recovered from sickness." % c["name"])
	for c in crew:
		if not c["dead"] and c["health"] <= 0:
			c["dead"] = true
			lines.append("%s has died." % c["name"])
	state_changed.emit()
	return lines

## Applies an effect dict from an encounter outcome. Returns readable lines.
func apply_effects(fx: Dictionary) -> Array:
	var lines := []
	for key in fx:
		var v = fx[key]
		match key:
			"fuel":
				fuel = maxi(0, fuel + v)
				if v < 0:
					stats["fuel_spent"] += -v
				lines.append(_delta_line("fuel", v))
			"food":
				food = maxi(0, food + v)
				lines.append(_delta_line("rations", v))
			"scrap":
				scrap = maxi(0, scrap + v)
				if v > 0:
					stats["scrap_earned"] += v
				else:
					stats["scrap_spent"] += -v
				lines.append(_delta_line("scrap", v))
			"hull":
				# Plating soaks part of every hit (always at least 1 gets through).
				if v < 0:
					v = mini(-1, v + module_tier("plating"))
					stats["hull_damage"] += -v
				hull = clampi(hull + v, 0, max_hull)
				lines.append(_delta_line("hull", v))
			"crew_hurt":
				var c = _random_alive()
				if c != null:
					c["health"] = maxi(0, c["health"] - v)
					lines.append("%s is hurt (-%d health)." % [c["name"], v])
					if c["health"] <= 0:
						c["dead"] = true
						lines.append("%s has died." % c["name"])
			"crew_sick":
				for i in v:
					var s = _random_alive_well()
					if s != null:
						s["sick"] = true
						lines.append("%s has fallen sick." % s["name"])
			"crew_join":
				if alive_crew().size() < MAX_CREW:
					var free_names := CREW_NAMES.filter(func(n): return not _has_crew_named(n))
					if free_names.size() > 0:
						var cname: String = free_names[rng.randi_range(0, free_names.size() - 1)]
						crew.append(_make_crew(cname))
						lines.append("%s joins your crew." % cname)
			"crew_lost":
				var victim = _random_alive()
				if victim != null:
					victim["health"] = 0
					victim["dead"] = true
					lines.append("%s is lost to the void." % victim["name"])
	state_changed.emit()
	return lines

func check_defeat() -> String:
	if hull <= 0:
		return "The hull gives way. The ship comes apart in silence."
	if alive_crew().is_empty():
		return "The ship drifts on, crewless, toward nowhere."
	return ""

func _delta_line(what: String, v: int) -> String:
	return "%+d %s" % [v, what]

func _random_alive():
	var pool := alive_crew()
	if pool.is_empty():
		return null
	return pool[rng.randi_range(0, pool.size() - 1)]

func _random_alive_well():
	var pool := alive_crew().filter(func(c): return not c["sick"])
	if pool.is_empty():
		return null
	return pool[rng.randi_range(0, pool.size() - 1)]

func _has_crew_named(n: String) -> bool:
	for c in crew:
		if c["name"] == n:
			return true
	return false
