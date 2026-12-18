extends RefCounted
# Temporary, explicitly authored growth per definition and slot. Each tuple
# selects an effect index, numeric field, per-level delta and milestone delta.
const TRACKS = {
	"demo_a1": [[1, "amount", 1, 3], [0, "amount", 1, 2], [0, "amount", 1, 1], [0, "amount", 2, 6]],
	"demo_a2":
	[
		[0, "scale", 0.03, 0.1],
		[0, "amount", 1, 2],
		[0, "duration", 0.1, 0.5],
		[0, "scale", 0.04, 0.2]
	],
	"demo_a3":
	[
		[0, "scale", 0.04, 0.15],
		[0, "amount", 1, 2],
		[0, "duration", 0.05, 0.25],
		[0, "scale", 0.05, 0.15]
	],
	"demo_b1":
	[[0, "scale", 0.05, 0.25], [0, "amount", 1, 2], [0, "amount", 1, 1], [1, "amount", 1, 3]],
	"demo_b2":
	[[0, "percent", 0.002, 0.01], [0, "amount", 1, 1], [0, "amount", 1, 3], [0, "amount", 1, 4]],
	"demo_b3":
	[
		[0, "scale", 0.05, 0.15],
		[0, "amount", 1, 2],
		[0, "duration", 0.1, 0.5],
		[0, "scale", 0.06, 0.25]
	]
}


static func author(hero: Dictionary):
	if not TRACKS.has(hero.id):
		return
	var index = 0
	for slot in ["catalyst", "passive1", "passive2", "climax"]:
		var spec = TRACKS[hero.id][index]
		var delta = {spec[1]: spec[2]}
		var bonus = {spec[1]: spec[3]}
		hero[slot].growth = {"effects": {spec[0]: delta}}
		var effect = hero[slot].effects[spec[0]]
		var label = "+%s %s" % [spec[3], effect.type]
		match spec[1]:
			"duration":
				label = "+%s seconds" % spec[3]
			"percent":
				label = "+%.1f percentage points of %s" % [100 * spec[3], effect.stat]
			"scale":
				label = "+%s× %s coefficient" % [spec[3], effect.type]
			"amount":
				if effect.type == "hot":
					label = "+%s HP per tick" % spec[3]
		for stage in preload("res://data/balance.gd").ABILITY_MILESTONES:
			hero[slot].milestones[stage] = {"add": {"effects": {spec[0]: bonus}}, "label": label}
		index += 1
