class_name ModuleCatalog
## Ship module definitions: four slots, three tiers each.

const CATALOG := {
	"engine": [
		{"name": "Junker Drive", "tier": 0, "desc": "Jumps cost 4 fuel."},
		{"name": "Ion Drive", "tier": 1, "cost": 8, "desc": "Jumps cost 3 fuel."},
		{"name": "Slipstream Core", "tier": 2, "cost": 16, "desc": "Jumps cost 2 fuel."},
	],
	"weapon": [
		{"name": "Mining Laser", "tier": 0, "desc": "Barely a weapon."},
		{"name": "Pulse Cannon", "tier": 1, "cost": 8, "desc": "+20% to win fights."},
		{"name": "Rail Lance", "tier": 2, "cost": 16, "desc": "+40% to win fights."},
	],
	"scanner": [
		{"name": "Basic Array", "tier": 0, "desc": "Sees what's coming. Sometimes."},
		{"name": "Deep Array", "tier": 1, "cost": 7, "desc": "Fewer encounters en route."},
		{"name": "Precog Sensor", "tier": 2, "cost": 14, "desc": "Far fewer encounters en route."},
	],
	"plating": [
		{"name": "Scrap Plating", "tier": 0, "desc": "30 max hull."},
		{"name": "Titanium Plating", "tier": 1, "cost": 9, "desc": "40 max hull; every hit deals 1 less damage."},
		{"name": "Ablative Shell", "tier": 2, "cost": 18, "desc": "50 max hull; every hit deals 2 less damage."},
	],
}

const SLOT_LABELS := {"engine": "Engine", "weapon": "Weapon", "scanner": "Scanner", "plating": "Plating"}

static func starting_modules() -> Dictionary:
	var m := {}
	for slot in CATALOG:
		m[slot] = CATALOG[slot][0].duplicate()
	return m

## Returns the module one tier above `tier` for the slot, or null at max tier.
static func next_tier(slot: String, tier: int):
	if tier + 1 < CATALOG[slot].size():
		return CATALOG[slot][tier + 1].duplicate()
	return null
