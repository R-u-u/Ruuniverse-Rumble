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
