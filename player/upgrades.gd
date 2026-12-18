extends RefCounted

const Config = preload("res://data/balance.gd")
const Economy = preload("res://data/economy.gd")
const Schema = preload("res://player/schema.gd")
const Resolver = preload("res://data/stat_resolver.gd")


static func bounds(record: Dictionary, track: String) -> Array:
	if track == "prestige":
		return [record.prestige, Config.PRESTIGE_MAX, Config.PRESTIGE_MILESTONES]
	if track in Schema.SLOTS:
		return [record.ability_levels[track], Config.ABILITY_MAX, Config.ABILITY_MILESTONES]
	if track == "level":
		return [record.level, Config.LEVEL_MAX, Config.MILESTONES.keys()]
	return []


static func next_gate(record: Dictionary, track: String) -> int:
	var info = bounds(record, track)
	for gate in info[2]:
		if gate > info[0]:
			return gate
	return info[1]


static func add_step(q: Dictionary, hero: Dictionary, track: String, target: int):
	var tier = hero.rarity
	if track in Schema.SLOTS:
		q.cost += roundi(Economy.ABILITY_BASE * pow(1 + Economy.ABILITY_RATE, target - 2))
		if target in Economy.ABILITY_GATES:
			q.items[Economy.ABILITY_ITEM] = (
				q.items.get(Economy.ABILITY_ITEM, 0) + Economy.ABILITY_GATES[target]
			)
		return
	if track == "prestige":
		q.items[Economy.copy_id(hero.id)] = Economy.COPIES[tier][target - 1]
		q.items[Economy.NECTAR] = Economy.NECTAR_COSTS[tier][target - 1]
		return
	q.cost += Economy.step(tier, target - 1)
	if target in Economy.MAKERS:
		var id = Economy.maker(tier)
		q.items[id] = q.items.get(id, 0) + Economy.MAKERS[target]


static func shortage(p: Dictionary, q: Dictionary) -> String:
	if p.currencies.Drachma < q.cost:
		return "Insufficient Drachma."
	for item in q.items:
		if p.inventory.stacks.get(item, 0) < q.items[item]:
			return "Need more " + Economy.item_name(item) + "."
	return ""


# Recompute against current balances on every purchase. Never trust a UI quote.
static func quote(p: Dictionary, id: String, track: String, target) -> Dictionary:
	var record = p.heroes.get(id)
	if not record or not record.unlocked:
		return {"error": "Hero unavailable."}
	var hero = Schema.catalog().get(record.definition)
	var info = bounds(record, track)
	if not hero or info.is_empty():
		return {"error": "Unknown upgrade."}
	var current = info[0]
	if current >= info[1]:
		return {"error": "Maximum reached."}
	if not target is int or target <= current or target > info[1]:
		return {"error": "Invalid target."}
	if track == "prestige":
		if target != current + 1:
			return {"error": "Fuse one stage at a time."}
		for required in hero.get("progression", {}).get("requires", {}).get(target, {}):
			if record.get(required, 0) < hero.progression.requires[target][required]:
				return {"error": "Prerequisite missing · " + required}
	var q = {"cost": 0, "items": {}, "target": target, "current": current}
	for n in range(current + 1, target + 1):
		add_step(q, hero, track, n)
	var projected = record.duplicate(true)
	if track in Schema.SLOTS:
		projected.ability_levels[track] = target
	else:
		projected[track] = target
	q.projected = projected
	q.before = Resolver.permanent(hero, record, p.inventory.unique)
	q.after = Resolver.permanent(hero, projected, p.inventory.unique)
	q.error = shortage(p, q)
	return q


static func affordable_target(p: Dictionary, id: String, track: String) -> int:
	if not p.heroes.has(id) or not p.heroes[id].unlocked:
		return 0
	var record = p.heroes[id]
	var info = bounds(record, track)
	if info.is_empty():
		return 0
	if track == "prestige":
		return info[0] + 1 if quote(p, id, track, info[0] + 1).error == "" else info[0]
	var hero = Schema.catalog()[record.definition]
	var q = {"cost": 0, "items": {}}
	for n in range(info[0] + 1, info[1] + 1):
		add_step(q, hero, track, n)
		if not shortage(p, q).is_empty():
			return n - 1
	return info[1]
