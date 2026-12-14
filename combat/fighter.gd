extends RefCounted

signal vitals_changed

const SHIELD_CAP_MULTIPLIER = 3.0
const Owned = preload("res://data/owned.gd")
const KEYS = [
	"hp", "attack", "mag", "defense", "res", "speed", "crit", "cdmg", "acc", "eva", "ten", "agr"
]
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
	hp = hero.hp
	for mod in owned.modifiers:
		add(mod, mod.source, 0.0)
	recalculate()
	hp = int(stats.hp)


func recalculate() -> void:
	stats = hero.duplicate()
	for key in KEYS:
		var flat := 0.0
		var percent := 0.0
		for e in effects:
			if e.get("stat") == key:
				flat += e.get("amount", 0)
				percent += e.get("percent", 0)
		stats[key] = (hero[key] + flat) * (1 + percent)
	stats.hp = maxi(1, roundi(stats.hp))
	stats.speed = maxf(0.01, stats.speed)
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


func hp_fraction() -> float:
	return float(hp) / stats.hp


func add(spec: Dictionary, source: String, now: float) -> bool:
	var e := spec.duplicate(true)
	e.source = source
	e.id = e.get("id", e.get("stat", e.type))
	e.end = now + maxf(0.01, e.get("duration", INF))
	e.tick = now + maxf(0.01, e.get("interval", 1.0)) if e.type in ["hot", "dot"] else INF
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
