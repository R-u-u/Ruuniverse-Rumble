extends RefCounted
const Gear = preload("res://data/equipment.gd")
const Rules = Gear.Rules
const Schema = preload("res://player/schema.gd")
const Upgrades = preload("res://player/upgrades.gd")
const Resolver = preload("res://data/stat_resolver.gd")


static func owner(p, id) -> String:
	for hero in p.heroes:
		if id in p.heroes[hero].equipment.values():
			return hero
	return ""


static func assignment(p, hero_id: String, slot: String, id: String) -> Dictionary:
	var record = p.heroes.get(hero_id)
	if not record or not record.unlocked or not Gear.SLOTS.has(slot):
		return {"error": "Invalid hero or slot."}
	var hero = Schema.catalog()[record.definition]
	var current = record.equipment.get(slot, "")
	if id == current:
		return {"error": "Already selected."}
	var projected = record.duplicate(true)
	var previous = ""
	if id == "":
		projected.equipment.erase(slot)
	else:
		var item = p.inventory.unique.get(id, {})
		if not item.has("gear_version"):
			return {"error": "Equipment unavailable."}
		var d = Gear.definitions[item.item]
		if d.slot != slot or not Gear.compatible(d, hero):
			return {"error": "Incompatible equipment."}
		previous = owner(p, id)
		projected.equipment[slot] = id
	return {
		"error": "",
		"owner": previous,
		"current": current,
		"projected": projected,
		"before": Resolver.permanent(hero, record, p.inventory.unique),
		"after": Resolver.permanent(hero, projected, p.inventory.unique)
	}


static func set_level(item, level: int):
	item.level = level
	item.upgrade = level - Gear.START_LEVEL


static func quote(p, id: String, target) -> Dictionary:
	var item = p.inventory.unique.get(id, {})
	if not item.has("gear_version") or not Gear.valid_instance(id, item):
		return {"error": "Invalid item."}
	var d = Gear.definitions[item.item]
	if not target is int or target <= item.level or target > d.levels.maximum:
		return {"error": "Invalid target level."}
	var price = Rules.PRICES[d.rarity]
	var q = {"cost": 0, "items": {Rules.PART: 0}, "projected": item.duplicate(true)}
	for n in range(item.level + 1, target + 1):
		q.cost += roundi(price[0] * pow(1.0 + price[1], n - 2))
		q.items[Rules.PART] += ceili(float(n) / Rules.PART_INTERVAL)
		if n in d.levels.milestones:
			q.items[Rules.SEAL] = q.items.get(Rules.SEAL, 0) + Rules.GATES[n]
	set_level(q.projected, target)
	q.error = Upgrades.shortage(p, q)
	return q


static func affordable(p, id):
	var item = p.inventory.unique[id]
	for n in range(item.level + 1, Gear.definitions[item.item].levels.maximum + 1):
		if quote(p, id, n).error:
			return n - 1
	return item.level
