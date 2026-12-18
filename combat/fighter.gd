extends RefCounted

signal vitals_changed

const Resolver = preload("res://data/stat_resolver.gd")
const Config = preload("res://data/balance.gd")
const SHIELD_CAP_MULTIPLIER = Config.SHIELD_CAP_MULTIPLIER
const Owned = preload("res://data/owned.gd")
const KEYS = Config.STATS
const Gear = preload("res://data/equipment.gd")
var gear_traits = []
var gear_slots = []
var conditional = []
var healing_factor = 1.0
var permanent: Dictionary
var breakdown := {}
var hero: Dictionary
var stats: Dictionary
var skills := {}
var side: int
var slot: int
var point: Vector2
var hp: int:
	set(value):
		hp = value
		if gear_traits:
			refresh_conditions()
		vitals_changed.emit()
var totals := {"dealt": 0, "received": 0, "healed": 0, "overheal": 0, "shielded": 0}
var energy := 0
var initiative := 0.0
var effects := []
var ready := {}


func _init(entry, team: int, index: int):
	var owned = Owned.new(entry) if entry is Dictionary else entry
	hero = owned.definition
	side = team
	slot = index
	point = Vector2(team * 10, index)
	for key in ["basic", "catalyst", "passive1", "passive2", "climax"]:
		skills[key] = owned.resolve(key)
	stats = hero.duplicate()
	permanent = Resolver.permanent(hero, owned)
	for slot_id in Gear.SLOTS:
		var id = owned.equipment.get(slot_id, "")
		var item = owned.items.get(id, {})
		if not item.has("gear_version"):
			continue
		var d = Gear.definitions[item.item]
		for t in Gear.Rules.traits(d, item):
			t.source = id
			t.origin = d.name + " · " + t.title
			t.active = false
			gear_traits.append(t)
			if not t.has("event"):
				continue
			var key = "gear/" + id + "/" + t.key
			t.effect.gear_id = id
			t.effect.trait_key = t.key
			t.effect.id = t.title
			skills[key] = {
				"id": key,
				"title": t.origin,
				"cost": 0,
				"cooldown": t.get("cooldown", 0.0),
				"event": t.event,
				"condition": {},
				"target": {"rule": "aggro" if t.get("enemy", false) else "self"},
				"effects": [t.effect]
			}
			gear_slots.append(key)
	recalculate()
	hp = stats.hp
	for mod in owned.modifiers:
		add(mod, mod.source, 0.0)
	hp = int(stats.hp)


# Continuous conditions are projections of vitals, never stored in the profile.
func refresh_conditions():
	conditional.clear()
	healing_factor = 1.0
	for t in gear_traits:
		if t.has("event"):
			continue
		t.active = (
			hp > 0 and (shield() > 0 if t.condition == "shield" else hp_fraction() < t.threshold)
		)
		if t.active:
			conditional.append(t)
			if t.stat == "healing_received":
				healing_factor += t.percent
	stats.merge(Resolver.effective(permanent, effects + conditional, breakdown), true)


func trait_active(t, units) -> bool:
	if not t.has("event"):
		return t.active
	for target in units:
		for e in target.effects:
			if target.hp > 0 and e.get("gear_id") == t.source and e.get("trait_key") == t.key:
				return true
	return false


func recalculate() -> void:
	stats.merge(Resolver.effective(permanent, effects, breakdown), true)
	# Retain the oldest layers first, matching absorption order. A later HP
	# increase must never resurrect discarded shield points.
	var room := shield_cap()
	for layer in effects.duplicate():
		if layer.type == "shield":
			layer.amount = mini(layer.amount, room)
			room -= layer.amount
			if layer.amount <= 0:
				effects.erase(layer)
	# Also notify listeners when only the maximum or shielding changed.
	hp = mini(hp, stats.hp)


func shield_cap() -> int:
	return floori(stats.hp * SHIELD_CAP_MULTIPLIER)


func initiative_fraction() -> float:
	return initiative / Config.INITIATIVE


func hp_fraction() -> float:
	return float(hp) / stats.hp


func add(spec: Dictionary, source: String, now: float) -> bool:
	var e := spec.duplicate(true)
	e.source = source
	e.id = e.get("id", e.get("stat", e.type))
	e.end = now + maxf(Config.MIN_EFFECT_TIME, e.get("duration", INF))
	e.tick = (
		now + maxf(Config.MIN_EFFECT_TIME, e.get("interval", Config.TICK_INTERVAL))
		if e.type in ["hot", "dot"]
		else INF
	)
	var same := effects.filter(func(old): return old.id == e.id and old.source == source)
	if e.has("gear_id"):
		var policy = e.get("stack", "refresh")
		if policy == "unique":
			for old in effects:
				if old.has("gear_id") and old.get("group", old.id) == e.get("group", e.id):
					return false
		if policy == "replace":
			for old in same:
				effects.erase(old)
			same.clear()
		if policy != "stack":
			e.limit = 1
	var refresh := same.size() >= maxi(1, e.get("limit", 1))
	if refresh and e.get("stack", "refresh") == "ignore":
		return false
	if e.type == "shield":
		if hp <= 0 or e.amount <= 0:
			return false
		var room := shield_cap() - shield()
		if refresh and same.front().type == "shield":
			room += same.front().amount
		if room <= 0:
			return false
		e.amount = mini(e.amount, room)
	if refresh:
		effects.erase(same.front())
	effects.append(e)
	recalculate()
	return true


func remove(source: String, id: String = "") -> void:
	for e in effects.duplicate():
		if (source == "" or e.source == source) and (id == "" or e.id == id):
			effects.erase(e)
	recalculate()


func has_status(id: String) -> bool:
	return effects.any(func(e): return e.id == id)


var activations := {}


func shield() -> int:
	var total := 0
	for effect in effects:
		if effect.type == "shield":
			total += effect.amount
	return total if hp > 0 else 0
