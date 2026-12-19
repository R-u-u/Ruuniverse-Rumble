extends RefCounted
const B = preload("res://ui/boreal.gd")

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
		"heal":
			return "%.3f× MAG healing" % e.scale if e.has("scale") else "%d healing" % amount
		"shield":
			return "%d shield" % amount
		"stat":
			return (
				"%+.1f%% %s" % [e.get("percent", 0) * 100, e.stat]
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
		lines.append(
			(
				B.BLUE_TAG
				+ (
					"HP %d / %d     Shield %d / %d     Energy %d / %d     Initiative %.1f%%[/color]"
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
		if values.size() == 4:
			lines.append("      ".join(values))
			values.clear()
	lines.append("")
	var labels := ["Basic", "Catalyst", "Passive I", "Passive II", "Climax"]
	var i := 0
	for slot in ["basic", "catalyst", "passive1", "passive2", "climax"]:
		var skill = unit.skills[slot]
		var text = resolved_text(skill) + "  ·  %d energy" % skill.cost
		if slot == "basic":
			text = effect_text(skill.effects[0]) + " at full initiative"
		elif slot.begins_with("passive"):
			text = describe(skill)
			if battle:
				text += (
					"  " + B.GREEN_TAG + "Last %.2fs[/color]" % unit.activations[slot]
					if unit.activations.has(slot)
					else "  ·  Waiting"
				)
		var title = labels[i] + (" · " + skill.title if i else "")
		if not battle and slot != "basic":
			title += "  Lv. %d" % skill.level
		lines.append(B.GOLD_TAG + "%s[/color]    %s" % [title, text])
		i += 1
	if not battle:
		return "\n".join(lines)
	for t in unit.gear_traits:
		lines.append(
			(
				t.origin
				+ "  ·  "
				+ ("Active" if unit.trait_active(t, battle.units) else "Inactive")
				+ "  ·  "
				+ trait_text(t)
			)
		)
	lines.append("\n" + B.BLUE_TAG + "ACTIVE EFFECTS[/color]")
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


static func owned_body(owned, unit, profile) -> String:
	var lines := PackedStringArray()
	lines.append(B.BLUE_TAG + "Level %d     Prestige %d[/color]" % [owned.level, owned.prestige])
	if owned.level != unit.permanent.level or owned.prestige != unit.permanent.prestige:
		lines.append(
			(
				"Stats use Level %d and Prestige %d. Saved values retained."
				% [unit.permanent.level, unit.permanent.prestige]
			)
		)
	lines.append("\n" + B.BLUE_TAG + "EFFECTIVE STATS[/color]")
	lines.append(body(null, unit))
	lines.append("\n" + B.BLUE_TAG + "EQUIPPED GEAR[/color]")
	if owned.equipment.is_empty():
		lines.append("No equipped slots recorded")
	for slot in owned.equipment:
		lines.append(
			(
				"%s   ·   %s"
				% [literal(slot), literal(gear_name(profile.unique_item(owned.equipment[slot])))]
			)
		)
	lines.append("Skin   ·   " + (literal(owned.skin) if owned.skin else "None selected"))
	return "\n".join(lines)


static func resolved_text(skill: Dictionary) -> String:
	if skill.event != "":
		return describe(skill)
	var parts = PackedStringArray()
	for effect in skill.effects:
		var text = effect_text(effect)
		if effect.has("duration"):
			text += " for %.2fs" % effect.duration
		var spec = effect.get("target", skill.target)
		var rule = spec.get("rule", "aggro")
		var side = spec.get("side", "enemy")
		var destination = (
			{
				"self": "self",
				"ratio": "lowest HP% " + side,
				"hp": "lowest HP " + side,
				"all": "all " + side,
				"aggro": "highest AGR " + side
			}
			. get(rule, rule)
		)
		parts.append(text + " → " + destination)
	return ", ".join(parts)


static func skill_summary(skill: Dictionary) -> String:
	var text = resolved_text(skill)
	if skill.cost or skill.cooldown:
		text += "   ·   %d energy   ·   %.1fs cooldown" % [skill.cost, skill.cooldown]
	if not skill.sources.is_empty():
		text += "\n" + "  /  ".join(skill.sources)
	return text


const Gear = preload("res://data/equipment.gd")


static func gear_name(item):
	if not item.has("gear_version"):
		return item.get("name", "Equipped")
	return Gear.definitions[item.item].name + "  Lv. %d" % item.level


static func trait_text(t):
	if t.has("event"):
		var e = t.effect
		var triggers = {
			"critical": "On critical hit",
			"received": "After taking damage",
			"dealt": "After dealing damage",
			"start": "Battle start",
			"enemy_defeat": "On enemy defeat",
			"healed": "After receiving healing",
			"applied": "When a status is applied to wearer"
		}
		var text = triggers.get(t.event, t.event.capitalize()) + " → " + effect_text(e)
		if e.has("duration"):
			text += " for %.1fs" % e.duration
		if t.has("cooldown"):
			text += " · %.1fs cooldown" % t.cooldown
		return text + (" on enemy" if t.get("enemy", false) else "")
	var when = (
		"While shielded" if t.condition == "shield" else "Below %.0f%% HP" % (100 * t.threshold)
	)
	var value = "+%.2f" % t.amount if t.has("amount") else "+%.1f%%" % (100 * t.percent)
	return when + " · " + value + " " + t.stat.replace("_", " ").to_upper()


static func gear_line(line):
	var stat = LABELS[Gear.Balance.STATS.find(line.stat)]
	var value = String.num(line.value, 4) + " flat"
	if line.mode == "relative":
		value = String.num(line.value * 100, 3) + "% relative"
	if line.mode == "points":
		value = String.num(line.value * 100, 3) + " percentage points"
	return stat + "   +" + value


static func gear_lines(item):
	var d = Gear.definitions[item.item]
	var lines = PackedStringArray()
	for line in Gear.Rules.attributes(d, item):
		lines.append(line.group.capitalize() + " · " + gear_line(line))
	for t in Gear.Rules.traits(d, item):
		lines.append(t.title + " · " + trait_text(t))
	return lines


const STAT_NAMES = {
	"hp": "Health",
	"attack": "Attack",
	"mag": "Magic",
	"defense": "Defense",
	"res": "Resistance",
	"speed": "Speed",
	"crit": "Critical chance",
	"cdmg": "Critical damage",
	"acc": "Accuracy",
	"eva": "Evasion",
	"ten": "Tenacity",
	"agr": "Aggro"
}


static func number(value: float) -> String:
	var result = String.num(value, 2)
	if result.to_float() == 0 and value != 0:
		return String.num(value, 5)
	return result


static func display_stat(stat: String, value: float) -> String:
	if stat in Gear.CHANCES:
		return number(value * 100) + "%"
	return number(value) + ("×" if stat == "cdmg" else "")


static func bonus(line) -> String:
	var value = number(line.value)
	if line.mode == "relative":
		value = number(line.value * 100) + "%"
	if line.mode == "points":
		value = number(line.value * 100) + " pp"
	return "+" + value + " " + STAT_NAMES[line.stat]


# Distinguish copies by a short ordinal, without exposing storage keys.
static func copy_names(items: Dictionary) -> Dictionary:
	var groups = {}
	var result = {}
	for id in items:
		var item = items[id]
		if not item.has("gear_version"):
			continue
		if not groups.has(item.item):
			groups[item.item] = []
		groups[item.item].append(id)
	for key in groups:
		var ids = groups[key]
		ids.sort()
		for i in ids.size():
			result[ids[i]] = (
				Gear.definitions[key].name + ("  #" + str(i + 1) if ids.size() > 1 else "")
			)
	return result
