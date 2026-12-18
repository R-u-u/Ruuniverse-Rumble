extends RefCounted
const Config = preload("res://data/balance.gd")


# Nested fields merge. Arrays replace explicitly, indexed edits retain siblings.
static func merge_fields(into: Dictionary, patch: Dictionary):
	for field in patch:
		if patch[field] is Dictionary and into.get(field) is Dictionary:
			merge_fields(into[field], patch[field])
		else:
			into[field] = patch[field]


static func apply_patch(skill: Dictionary, patch: Dictionary) -> Dictionary:
	var edit = patch.duplicate(true)
	if edit.has("replace"):
		skill = edit.replace
	increment(skill, edit.get("add", {}), 1)
	merge_fields(skill, edit.get("set", {}))
	for i in edit.get("effects", {}):
		merge_fields(skill.effects[i], edit.effects[i])
	skill.effects.append_array(edit.get("append", []))
	return skill


static func resolve(owned, slot: String) -> Dictionary:
	var base = owned.definition[slot]
	var skill = base.duplicate(true)
	var sources = PackedStringArray()
	var level = owned.ability_levels.get(slot, 1)
	if slot != "basic":
		var applied = clampi(level, Config.ABILITY_MIN, Config.ABILITY_MAX)
		if applied > 1 and not base.get("growth", {}).is_empty():
			increment(skill, base.growth, applied - 1)
			sources.append("Ability Lv. %d" % applied)
		for milestone in Config.ABILITY_MILESTONES:
			if applied >= milestone and milestone in base.get("milestones", {}):
				var patch = base.milestones[milestone]
				skill = apply_patch(skill, patch)
				sources.append("Lv. %d · %s" % [milestone, patch.get("label", "Milestone")])
	for stage in Config.PRESTIGE_MILESTONES:
		if owned.prestige >= stage and base.get("prestige_modifications", {}).has(stage):
			var change = base.prestige_modifications[stage]
			skill = apply_patch(skill, change)
			sources.append("P%d · %s" % [stage, change.get("label", "Authored change")])
	if owned.replacements.has(slot):
		skill = owned.replacements[slot].duplicate(true)
		sources.append("Explicit replacement")
	skill.level = level
	merge_fields(skill, owned.patches.get(slot, {}).duplicate(true))
	if owned.patches.has(slot):
		sources.append("Runtime patch")
	skill.sources = sources
	return skill


# Numeric deltas can target any nested field or an indexed effect.
static func increment(destination, changes: Dictionary, steps: int):
	for key in changes:
		if changes[key] is Dictionary:
			increment(destination[key], changes[key], steps)
		else:
			destination[key] += steps * changes[key]
