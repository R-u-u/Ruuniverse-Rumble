extends RefCounted

signal action_started(at: float, source: Fighter, target: Fighter, slot: String)
signal feedback(entry: Dictionary)
signal blocked(at: float, target: Fighter, amount: int)
signal logged(message: String)
signal struck(at: float, source: Fighter, target: Fighter, amount: int, special: bool)
signal changed(at: float, target: Fighter, amount: int)
signal triggered(event: String, unit: Fighter)

const Fighter = preload("res://combat/fighter.gd")
const Targets = preload("res://combat/targets.gd")
const Config = preload("res://data/balance.gd")
const THRESHOLD = Config.INITIATIVE
const ENERGY_GAIN = Config.ENERGY_GAIN
const ENERGY_CAP = Config.ENERGY_CAP
const EPS = 0.0000001
var units: Array[Fighter] = []
var winner := -1
var elapsed := 0.0
var paused := false
var rate := 1.0
var rng := RandomNumberGenerator.new()
var pending := []
var opening := []
var starting := true
var rules := Config.RULES.duplicate()


func _init(parties: Array, seed_value := 42):
	rng.seed = seed_value
	for side in parties.size():
		for index in parties[side].size():
			units.append(Fighter.new(parties[side][index], side, index))
	for unit in units:
		event("start", unit)
	resolve()
	starting = false


func report(unit, target, skill: String, detail: String, banner: String = "") -> void:
	var entry := {
		"line": "%s · %s → %s  %s" % [unit.hero.title, skill, target.hero.title, detail],
		"index": units.find(target),
		"banner": banner
	}
	if starting:
		opening.append(entry)
	else:
		feedback.emit(entry)


func targets(unit, spec: Dictionary) -> Array:
	return Targets.select(units, unit, spec if not spec.is_empty() else unit.hero.target, rng)


func event(name: String, unit, before := 1.0) -> void:
	pending.append([name, unit, before])


# Breadth-first reactions. A passive can fire once per originating action.
func resolve() -> void:
	var fired := {}
	while not pending.is_empty():
		var item: Array = pending.pop_front()
		var owner: Fighter = item[1]
		triggered.emit(item[0], owner)
		if owner.hp <= 0:
			continue
		for slot in ["passive1", "passive2"] + owner.gear_slots:
			var skill: Dictionary = owner.skills[slot]
			var key = str(owner.get_instance_id()) + slot
			if skill.event != item[0] or fired.has(key) or not eligible(owner, skill):
				continue
			if item[0] == "threshold" and item[2] <= skill.condition.get("below", 1.0):
				continue
			fired[key] = true
			activate(owner, skill, slot)
	for team in 2:
		if not units.any(func(u): return u.side == team and u.hp > 0):
			winner = 1 - team
			logged.emit("Victory" if winner == 0 else "Defeat")
			return


func eligible(unit, skill) -> bool:
	var c: Dictionary = skill.condition
	return (
		unit.hp > 0
		and unit.energy >= skill.cost
		and elapsed + EPS >= unit.ready.get(skill.id, 0)
		and (
			float(unit.hp) / unit.stats.hp <= c.get("below", 1.0)
			and (not c.has("status") or unit.has_status(c.status))
		)
	)


func can_cast(unit, slot := "catalyst") -> bool:
	if paused or winner != -1 or not units.has(unit) or slot not in ["catalyst", "climax"]:
		return false
	var skill: Dictionary = unit.skills[slot]
	if not eligible(unit, skill) or unit.has_status("silence"):
		return false
	var saved := rng.state
	var valid := not targets(unit, skill.target).is_empty()
	rng.state = saved
	return valid


func cast(unit, slot := "catalyst") -> void:
	if can_cast(unit, slot):
		activate(unit, unit.skills[slot], slot)
		resolve()


func activate(unit, skill, slot) -> void:
	var selected := targets(unit, skill.target)
	record_choice(unit, skill, skill.target, selected)
	if selected.is_empty():
		return
	if slot in ["basic", "catalyst", "climax"]:
		action_started.emit(elapsed, unit, selected.front(), slot)
	unit.energy -= skill.cost
	unit.ready[skill.id] = elapsed + skill.cooldown
	if slot == "basic":
		unit.energy = mini(ENERGY_CAP, unit.energy + ENERGY_GAIN)
		event("basic", unit)
	elif slot in ["catalyst", "climax"]:
		event("activation", unit)
		logged.emit(unit.hero.title + " · " + skill.title)
	if slot in ["passive1", "passive2"]:
		unit.activations[slot] = elapsed
		report(unit, unit, skill.title, "Passive triggered", "Passive · " + skill.title)
	for effect in skill.effects:
		var group := targets(unit, effect.target) if effect.has("target") else selected
		if effect.has("target"):
			record_choice(unit, skill, effect.target, group)
		for target in group:
			apply(unit, target, effect, skill.id, slot)


func roll(chance: float) -> bool:
	return chance >= 1 or (chance > 0 and rng.randf() < chance)


# Keep any future resistance cooldown and post-resist effects local to combat.
func resisted(target, spec: Dictionary) -> bool:
	return spec.get("harmful", false) and roll(target.stats.ten)


func apply(unit, target, spec: Dictionary, id: String, slot := "") -> void:
	if target.hp <= 0 or resisted(target, spec):
		return
	var e := spec.duplicate(true)
	e.origin = unit.skills[slot].title if unit.skills.has(slot) else id
	var origin: String = e.origin
	var stat = e.get("scaling", "mag" if e.type in ["magical", "heal", "hot"] else "attack")
	var amount := roundi(e.get("amount", 0) + unit.stats[stat] * e.get("scale", 0))
	if e.type != "stat":
		e.amount = amount
	var source := "%d/%d/%s" % [unit.side, unit.slot, id]
	match e.type:
		"physical", "magical":
			if not roll(unit.stats.acc - target.stats.eva + rules.accuracy_bonus):
				logged.emit("%s · %s → %s missed" % [unit.hero.title, origin, target.hero.title])
				return
			var critical := roll(unit.stats.crit)
			if critical:
				event("critical", unit)
			var mitigation = target.stats.defense if e.type == "physical" else target.stats.res
			var damage := maxi(
				rules.minimum,
				roundi(
					amount * (unit.stats.cdmg if critical else 1.0) - mitigation * rules.mitigation
				)
			)
			hurt(unit, target, damage, slot, origin)
		"heal":
			heal(target, amount, unit, origin)
		"energy":
			var previous = target.energy
			target.energy = clampi(target.energy + amount, 0, ENERGY_CAP)
			report(unit, target, origin, "%+d energy" % (target.energy - previous))
		"initiative":
			var previous = target.initiative
			target.initiative = clampf(
				target.initiative + amount, 0, THRESHOLD - Config.INITIATIVE_MARGIN
			)
			report(unit, target, origin, "%+.1f initiative" % (target.initiative - previous))
		"remove":
			for old in target.effects.duplicate():
				if old.id == e.id and old.source == e.get("source", old.source):
					report(unit, target, origin, "Removed " + old.id)
					expire(target, old)
		_:
			if e.type == "aggro":
				e.stat = "agr"
			e.owner = units.find(unit)
			if target.add(e, source, elapsed):
				var tag = str(e.get("stat", e.type))
				var shield = e.type == "shield"
				if shield:
					amount = target.effects.back().amount
					unit.totals.shielded += amount
				report(
					unit,
					target,
					origin,
					("Shield +%d" % amount) if shield else "Applied " + tag,
					("Shield +%d" % amount) if shield else ""
				)
				event("applied", target)


func expire(target, e) -> void:
	if e.has("owner") and not (e.type == "shield" and e.amount <= 0):
		report(units[e.owner], target, e.get("origin", e.id), str(e.id) + " ended")
	target.effects.erase(e)
	target.recalculate()
	event("removed", target)
	if e.has("on_expire") and e.has("owner"):
		apply(units[e.owner], target, e.on_expire, e.id)


func heal(target, amount: int, source = null, origin := "Heal") -> void:
	if target.hp <= 0:
		return
	amount = roundi(amount * target.healing_factor)
	var gain := clampi(amount, 0, target.stats.hp - target.hp)
	var provider = source if source else target
	provider.totals.healed += gain
	provider.totals.overheal += maxi(0, amount - gain)
	if gain > 0:
		target.hp += gain
		changed.emit(elapsed, target, gain)
		report(source if source else target, target, origin, "+%d HP" % gain, "Heal +%d" % gain)
		event("healed", target)


func hurt(unit, target, damage: int, slot: String, origin := "Damage") -> void:
	var incoming := damage
	for e in target.effects.duplicate():
		if e.type == "shield" and target.effects.has(e):
			var absorbed := mini(damage, e.amount)
			e.amount -= absorbed
			damage -= absorbed
			if absorbed > 0:
				var ending := " · broke" if e.amount <= 0 else ""
				var provider = units[e.owner] if e.has("owner") else target
				report(
					provider,
					target,
					e.get("origin", "Shield"),
					"Shield absorbed %d from %s%s" % [absorbed, unit.hero.title, ending],
					"Blocked %d%s" % [absorbed, ending]
				)
			if e.amount <= 0:
				expire(target, e)
	if incoming > damage:
		blocked.emit(elapsed, target, incoming - damage)
	var before: float = float(target.hp) / target.stats.hp
	damage = mini(target.hp, damage)
	unit.totals.dealt += damage
	target.totals.received += damage
	target.hp -= damage
	if slot in ["basic", "catalyst", "climax"]:
		struck.emit(elapsed, unit, target, damage, slot != "basic")
	else:
		changed.emit(elapsed, target, -damage)
	if damage > 0:
		logged.emit("%s · %s → %s  −%d HP" % [unit.hero.title, origin, target.hero.title, damage])
	else:
		logged.emit("%s · %s → %s  Blocked" % [unit.hero.title, origin, target.hero.title])
	if damage > 0:
		event("dealt", unit)
		event("received", target)
		event("threshold", target, before)
	if target.hp == 0:
		target.initiative = 0
		logged.emit(target.hero.title + " defeated")
		for observer in units:
			if observer != target:
				event("ally_defeat" if observer.side == target.side else "enemy_defeat", observer)


func advance(delta: float) -> void:
	if paused:
		return
	var remaining := delta * rate
	while remaining > 0 and winner == -1:
		var step := remaining
		for unit in units:
			if unit.hp > 0:
				step = minf(step, (THRESHOLD - unit.initiative) / unit.stats.speed)
				for e in unit.effects:
					step = minf(step, maxf(0, minf(e.end, e.tick) - elapsed))
		elapsed += step
		remaining -= step
		for unit in units:
			if unit.hp > 0:
				unit.initiative += step * unit.stats.speed
		for unit in units:
			if unit.hp <= 0:
				continue
			for e in unit.effects.duplicate():
				if not unit.effects.has(e) or unit.hp <= 0:
					continue
				if e.tick <= elapsed + EPS and e.tick <= e.end + EPS:
					e.tick += maxf(Config.MIN_EFFECT_TIME, e.get("interval", Config.TICK_INTERVAL))
					if e.type == "hot":
						heal(unit, e.amount, units[e.owner], e.origin)
					else:
						hurt(units[e.owner], unit, e.amount, "", e.origin)
				if e.end <= elapsed + EPS and unit.effects.has(e):
					expire(unit, e)
			if not pending.is_empty():
				resolve()
				if winner != -1:
					return
		for unit in units:
			if unit.hp > 0 and unit.initiative >= THRESHOLD - EPS:
				unit.initiative = 0
				if eligible(unit, unit.skills.basic):
					activate(unit, unit.skills.basic, "basic")
				resolve()
				if winner != -1:
					return


# Record only executed choices. Availability probes never write diagnostics.
var target_log := PackedStringArray()


func record_choice(source, skill, spec, group):
	var rule = source.hero.target if spec.is_empty() else spec
	var names = PackedStringArray()
	for u in group:
		names.append("%s %s (AGR %.2f)" % [u.hero.title, u.hero.name, u.stats.agr])
	target_log.append(
		(
			"%.2fs  %s %s   %s → %s"
			% [elapsed, source.hero.title, skill.title, rule.get("rule", "aggro"), ", ".join(names)]
		)
	)
	if target_log.size() > 60:
		target_log.remove_at(0)


func summary() -> Dictionary:
	var allies = []
	for unit in units:
		if unit.side == 0:
			var row = unit.totals.duplicate()
			row.name = unit.hero.title + "   " + unit.hero.name
			row.alive = unit.hp > 0
			allies.append(row)
	return {"winner": winner, "elapsed": elapsed, "allies": allies}
