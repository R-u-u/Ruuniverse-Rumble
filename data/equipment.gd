extends RefCounted

const Rules = preload("res://data/gear_rules.gd")
const Balance = preload("res://data/balance.gd")
const Roster = preload("res://data/roster.gd")
const SLOTS = {
	"weapon": "Weapon",
	"head": "Head",
	"body": "Body",
	"hands": "Hands",
	"footwear": "Footwear",
	"accessory": "Accessory"
}
const CHANCES = ["crit", "acc", "eva", "ten"]
const MODES = ["flat", "relative", "points"]
const VERSION = 1
const START_LEVEL = 1
const START_UPGRADE = 0
const LEVELS = {"maximum": 24, "milestones": [6, 12, 18, 24]}
const PRECISION = 10000
# Provisional per-line budgets. Relative rolls have their own fractional range.
const TIERS = {
	1: {"count": [0, 1], "budget": [0.25, 0.5], "relative": [0.005, 0.01]},
	2: {"count": [1, 1], "budget": [0.4, 0.7], "relative": [0.008, 0.014]},
	3: {"count": [1, 2], "budget": [0.6, 1.0], "relative": [0.012, 0.02]},
	4: {"count": [2, 3], "budget": [0.8, 1.3], "relative": [0.016, 0.026]},
	5: {"count": [3, 4], "budget": [1.0, 1.6], "relative": [0.02, 0.032]},
	6: {"count": [4, 5], "budget": [1.2, 2.0], "relative": [0.024, 0.04]}
}
const POOL = {
	"hp": ["flat", 4],
	"attack": ["relative", 3],
	"mag": ["flat", 3],
	"defense": ["flat", 2],
	"res": ["flat", 2],
	"speed": ["flat", 2],
	"crit": ["points", 1],
	"cdmg": ["flat", 1],
	"acc": ["points", 1],
	"eva": ["points", 1],
	"ten": ["points", 1],
	"agr": ["flat", 2]
}
# ID maps to title, slot, rarity, primary stat, mode and inclusive endpoints.
const FIXTURES = {
	"test-edge": ["Edge", "weapon", 1, "attack", "flat", 2, 2],
	"test-hood": ["Hood", "head", 2, "res", "flat", 1, 3],
	"test-coat": ["Coat", "body", 3, "hp", "relative", 0.03, 0.06],
	"test-grips": ["Grips", "hands", 4, "crit", "points", 0.01, 0.025],
	"test-stride": ["Stride", "footwear", 5, "speed", "flat", 2, 5],
	"test-beacon": ["Beacon", "accessory", 6, "agr", "flat", 12, 25],
	"test-focus": ["Focus", "weapon", 4, "mag", "flat", 4, 8]
}
# Only authored overrides depart from the common pool and tier defaults.
const OVERRIDES = {
	"test-edge": {"eligible": ["attack", "speed", "crit", "cdmg", "agr"]},
	"test-hood": {"eligible": ["hp", "defense", "res", "ten", "eva"]},
	"test-focus": {"growth": {"primary": {"mag": 0.065}}}
}
const SAMPLE_REPEAT = "test-focus"
const SAMPLE_SEED = 700
static var definitions := _catalog()


static func attribute(
	stat: String, mode: String, low: float, high: float, weight := 1
) -> Dictionary:
	return {
		"stat": stat,
		"mode": mode,
		"min": roundi(low * PRECISION),
		"max": roundi(high * PRECISION),
		"weight": weight
	}


static func _catalog() -> Dictionary:
	var result = {}
	for id in FIXTURES:
		var f = FIXTURES[id]
		var tier = TIERS[f[2]]
		var pool = []
		var options = OVERRIDES.get(id, {})
		for stat in options.get("eligible", POOL.keys()):
			var mode = POOL[stat][0]
			var bounds = tier.budget
			var divisor = Balance.WEIGHTS[stat]
			if mode == "relative":
				bounds = tier.relative
				divisor = 1.0
			pool.append(
				attribute(stat, mode, bounds[0] / divisor, bounds[1] / divisor, POOL[stat][1])
			)
		result[id] = {
			"id": id,
			"name": "Test " + f[0],
			"description": "Development sample for " + f[3].to_upper() + ".",
			"slot": f[1],
			"rarity": f[2],
			"art": id,
			"primary": [attribute(f[3], f[4], f[5], f[6])],
			"pool": pool,
			"count": tier.count,
			"duplicates": options.get("duplicates", false),
			"levels": LEVELS,
			"growth": Rules.GROWTH.duplicate(true),
			"effects": Rules.LOADOUT.get(id, []),
			"requirements": {},
			"tags": ["test"],
			"set_id": ""
		}
		for group in options.get("growth", {}):
			result[id].growth[group].merge(options.growth[group], true)
	Roster.freeze(result)
	return result


static func compatible(d, hero) -> bool:
	for key in d.requirements:
		if key not in ["id", "archetype", "rarity"] or hero.get(key) not in d.requirements[key]:
			return false
	return true


static func valid_definition(d: Dictionary) -> bool:
	if not SLOTS.has(d.slot) or not TIERS.has(d.rarity) or d.primary.is_empty():
		return false
	if d.count[0] < 0 or d.count[0] > d.count[1]:
		return false
	var stats = {}
	for rule in d.pool:
		if stats.has(rule.stat) or not rule.weight is int or rule.weight <= 0:
			return false
		stats[rule.stat] = true
	if d.count[1] > 0 and (stats.is_empty() or (not d.duplicates and d.count[1] > stats.size())):
		return false
	for rule in d.primary + d.pool:
		if not rule.stat in Balance.STATS or not rule.mode in MODES or rule.min > rule.max:
			return false
		if rule.mode == "points" and rule.stat not in CHANCES:
			return false
		if rule.mode == "flat" and rule.stat in CHANCES:
			return false
	return true


static func valid_roll(roll, rule: Dictionary) -> bool:
	if not roll is Dictionary or not roll.get("stat") is String or not roll.get("mode") is String:
		return false
	if roll.stat != rule.stat or roll.mode != rule.mode:
		return false
	var value = roll.get("value")
	if not (value is float or value is int) or not is_finite(value):
		return false
	var scaled = float(value) * PRECISION
	return (
		scaled >= rule.min - 1e-7
		and scaled <= rule.max + 1e-7
		and absf(scaled - round(scaled)) < 1e-7
	)


# Schema validates the common envelope first. Never regenerate to verify a saved item.
static func valid_instance(id: String, item: Dictionary) -> bool:
	var d = definitions.get(item.item)
	if (
		d == null
		or not (item.get("gear_version") is int or item.get("gear_version") is float)
		or item.gear_version != VERSION
	):
		return false
	if (
		id.length() != 32
		or not id.is_valid_hex_number()
		or id.begins_with("-")
		or id.begins_with("+")
	):
		return false
	if (
		item.level < START_LEVEL
		or item.level > d.levels.maximum
		or item.upgrade != item.level - START_LEVEL
	):
		return false
	if not item.get("gear_rolls") is Dictionary or not item.attributes.is_empty():
		return false
	item.gear_version = VERSION
	var primary = item.gear_rolls.get("primary")
	var secondary = item.gear_rolls.get("secondary")
	if item.gear_rolls.size() != 2:
		return false
	if not primary is Array or not secondary is Array or primary.size() != d.primary.size():
		return false
	if secondary.size() < d.count[0] or secondary.size() > d.count[1]:
		return false
	for i in primary.size():
		if not valid_roll(primary[i], d.primary[i]):
			return false
	var seen = {}
	for roll in secondary:
		if not roll is Dictionary or not roll.get("stat") is String:
			return false
		if not d.duplicates and seen.has(roll.stat):
			return false
		var found = false
		for rule in d.pool:
			if valid_roll(roll, rule):
				found = true
				break
		if not found:
			return false
		seen[roll.stat] = true
	var effects = item.get("effects")
	if not effects is Dictionary or not item.get("metadata", {}) is Dictionary:
		return false
	for key in effects:
		if key not in d.effects or not effects[key] is Dictionary:
			return false
	return true
