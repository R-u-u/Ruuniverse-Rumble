extends RefCounted

const CONDITIONS = {
	"start": "At battle start",
	"activation": "After using Catalyst or Climax",
	"enemy_defeat": "When an enemy falls",
	"ally_defeat": "When another ally falls",
}
const LABELS = ["HP", "ATK", "MAG", "DEF", "RES", "SPD", "CRIT", "CDMG", "ACC", "EVA", "TEN", "AGR"]


static func rarity(hero: Dictionary) -> String:
	return "%d★" % hero.rarity


static func classification(hero: Dictionary) -> String:
	var sub = hero.get("subtype", "")
	return hero.archetype + (" (" + sub + ")" if sub else "")


static func effect_text(e: Dictionary) -> String:
	var amount = e.get("amount", 0)
	match e.type:
		"shield":
			return "%d shield" % amount
		"stat":
			return (
				"%+.0f%% %s" % [e.get("percent", 0) * 100, e.stat]
				if e.has("percent")
				else "%+.2f %s" % [amount, e.stat]
			)
		"hot", "dot":
			return (
				"%s %d HP every %ss"
				% ["Heal" if e.type == "hot" else "Lose", amount, e.get("interval", 1)]
			)
		"physical", "magical":
			return "%s× %s damage" % [e.get("scale", 1), e.type]
		"energy", "initiative", "aggro":
			return "%+d %s" % [amount, e.type]
	return e.get("id", e.type)


static func describe(skill: Dictionary) -> String:
	var trigger = CONDITIONS.get(skill.event, skill.event)
	if skill.event == "threshold":
		trigger = "When HP falls to %d%% or less" % roundi(skill.condition.below * 100)
	var destination = {"self": "self", "all": "all allies", "ratio": "lowest HP% ally"}.get(
		skill.target.get("rule", ""), "enemy"
	)
	var effects := PackedStringArray()
	for e in skill.effects:
		effects.append(effect_text(e) + (" for %ss" % e.duration if e.has("duration") else ""))
	return "%s  →  %s · %s" % [trigger, ", ".join(effects), destination]


static func body(battle, unit) -> String:
	var lines := PackedStringArray()
	if battle:
		(
			lines
			. append(
				(
					"[color=#77e8ff]HP %d / %d     Shield %d / %d     Energy %d / %d     Initiative %.1f%%[/color]"
					% [
						unit.hp,
						unit.stats.hp,
						unit.shield(),
						unit.shield_cap(),
						unit.energy,
						battle.ENERGY_CAP,
						unit.initiative_fraction() * 100.0
					]
				)
			)
		)
	var values := PackedStringArray()
	for i in unit.KEYS.size():
		values.append("%s  %s" % [LABELS[i], String.num(unit.stats[unit.KEYS[i]], 2)])
		if values.size() == 6:
			lines.append("      ".join(values))
			values.clear()
	lines.append("")
	var labels := ["Basic", "Catalyst", "Passive I", "Passive II", "Climax"]
	var i := 0
	for slot in ["basic", "catalyst", "passive1", "passive2", "climax"]:
		var skill = unit.skills[slot]
		var text = skill.description + "  ·  %d energy" % skill.cost
		if slot == "basic":
			text = effect_text(skill.effects[0]) + " at full initiative"
		elif slot.begins_with("passive"):
			text = describe(skill)
			if battle:
				text += (
					"  [color=#91e8bd]Last %.2fs[/color]" % unit.activations[slot]
					if unit.activations.has(slot)
					else "  ·  Waiting"
				)
		var title = labels[i] + (" · " + skill.title if i else "")
		if not battle and slot != "basic":
			title += "  Lv. %d" % skill.level
		lines.append("[color=#ffd485]%s[/color]    %s" % [title, text])
		i += 1
	if not battle:
		return "\n".join(lines)
	lines.append("\n[color=#77e8ff]ACTIVE EFFECTS[/color]")
	if unit.hp <= 0 or unit.effects.is_empty():
		lines.append("None")
	elif unit.hp > 0:
		for e in unit.effects:
			var origin = (
				battle.units[e.owner].hero.title + " · " + e.origin if e.has("origin") else e.source
			)
			var duration = (
				"Persistent" if is_inf(e.end) else "%.1fs left" % (e.end - battle.elapsed)
			)
			var kind = "Debuff" if e.get("harmful", false) else "Buff"
			lines.append(
				"%s    %s    ·    %s    ·    %s" % [kind, effect_text(e), origin, duration]
			)
	return "\n".join(lines)


static func literal(value) -> String:
	return str(value).replace("[", "[lb]")


static func owned_body(owned, unit) -> String:
	var lines := PackedStringArray()
	lines.append("[color=#77e8ff]Level %d     Prestige %d[/color]" % [owned.level, owned.prestige])
	if owned.level != unit.permanent.level or owned.prestige != unit.permanent.prestige:
		lines.append(
			(
				"Stats use Level %d and Prestige %d. Saved values retained."
				% [unit.permanent.level, unit.permanent.prestige]
			)
		)
	if not unit.hero.get("description", "").is_empty():
		lines.append(literal(unit.hero.description))
	lines.append("\n[color=#77e8ff]EFFECTIVE STATS[/color]")
	lines.append(body(null, unit))
	lines.append("\n[color=#77e8ff]EQUIPPED GEAR[/color]")
	if owned.equipment.is_empty():
		lines.append("No equipped slots recorded")
	for slot in owned.equipment:
		lines.append("%s   ·   %s" % [literal(slot), literal(owned.equipment[slot])])
	lines.append("Skin   ·   " + (literal(owned.skin) if owned.skin else "None selected"))
	lines.append("\n[color=#aec0d8]Owned ID   ·   " + literal(owned.instance_id) + "[/color]")
	return "\n".join(lines)
