extends RefCounted

const Gear = preload("res://data/equipment.gd")
const Schema = preload("res://player/schema.gd")
var rng := RandomNumberGenerator.new()


func _init(roll_seed = null):
	if roll_seed == null:
		rng.randomize()
	else:
		rng.seed = roll_seed


func _roll(rule: Dictionary) -> Dictionary:
	var ticks = rng.randi_range(rule.min, rule.max)
	return {"stat": rule.stat, "mode": rule.mode, "value": float(ticks) / Gear.PRECISION}


func _pick(pool: Array) -> int:
	var total = 0
	for rule in pool:
		total += rule.weight
	var draw = rng.randi_range(1, total)
	for i in pool.size():
		draw -= pool[i].weight
		if draw <= 0:
			return i
	return -1


func from_pool(eligible_ids: Array, source := "development") -> Dictionary:
	if eligible_ids.is_empty():
		return {}
	for id in eligible_ids:
		if not Gear.definitions.has(id):
			return {}
	return generate(eligible_ids[rng.randi_range(0, eligible_ids.size() - 1)], source)


# The seed only controls content. An inventory key must be fresh even for identical rolls.
func generate(definition_id: String, source := "development") -> Dictionary:
	var d = Gear.definitions.get(definition_id)
	if not d or not Gear.valid_definition(d) or not Schema.named(source):
		return {}
	var primary = []
	var secondary = []
	for rule in d.primary:
		primary.append(_roll(rule))
	var pool = d.pool.duplicate()
	for i in rng.randi_range(d.count[0], d.count[1]):
		var index = _pick(pool)
		secondary.append(_roll(pool[index]))
		if not d.duplicates:
			pool.remove_at(index)
	var item = {
		"gear_version": Gear.VERSION,
		"item": d.id,
		"level": Gear.START_LEVEL,
		"upgrade": Gear.START_UPGRADE,
		# Older schema 2 readers require a numeric-only attributes dictionary.
		"attributes": {},
		"gear_rolls": {"primary": primary, "secondary": secondary},
		"source": source,
		"acquired_at": Time.get_datetime_string_from_system(true) + "Z",
		"effects": {},
		"metadata": {}
	}
	return {"id": Schema.uid(), "record": item}
