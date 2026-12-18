extends RefCounted

signal vitals_changed

const Resolver = preload("res://data/stat_resolver.gd")
const Config = preload("res://data/balance.gd")
const SHIELD_CAP_MULTIPLIER = Config.SHIELD_CAP_MULTIPLIER
const Owned = preload("res://data/owned.gd")
const KEYS = Config.STATS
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
	recalculate()
	hp = stats.hp
	for mod in owned.modifiers:
		add(mod, mod.source, 0.0)
	hp = int(stats.hp)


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
