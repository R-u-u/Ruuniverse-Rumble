extends RefCounted

# Provisional test tuning. All growth starts from the saved acquisition roll.
const PART = "test-gear-part"
const SEAL = "test-gear-seal"
const PRICES = {
	1: [10, 0.05], 2: [15, 0.06], 3: [20, 0.07], 4: [30, 0.08], 5: [45, 0.09], 6: [60, 0.10]
}
const PART_INTERVAL = 6
const GATES = {6: 1, 12: 2, 18: 3, 24: 4}
const GROWTH = {
	"primary": {"flat": 0.05, "relative": 0.03, "points": 0.025},
	"secondary": {"flat": 0.025, "relative": 0.02, "points": 0.015},
	"milestones": {6: {"bonus": 0.1}, 12: {"rate": 0.01}, 18: {"bonus": 0.15}, 24: {"bonus": 0.25}}
}
const TRAITS = {
	"test-shielded-res":
	{
		"title": "Ward",
		"condition": "shield",
		"stat": "res",
		"amount": 4.0,
		"per_level": {"amount": 0.1},
		"gates": {12: {"amount": 7.0}}
	},
	"guard":
	{
		"title": "Draw fire",
		"condition": "low",
		"threshold": 0.5,
		"stat": "agr",
		"amount": 15,
		"gates": {18: {"threshold": 0.6}}
	},
	"mend":
	{
		"title": "Recovery",
		"condition": "low",
		"threshold": 0.5,
		"stat": "healing_received",
		"percent": 0.25
	},
	"opening":
	{
		"title": "First light",
		"event": "start",
		"effect": {"type": "shield", "amount": 20, "duration": 8.0}
	},
	"haste":
	{
		"title": "Quickstep",
		"event": "critical",
		"cooldown": 4.0,
		"effect": {"type": "stat", "stat": "speed", "percent": 0.15, "duration": 3.0},
		"gates": {6: {"duration": 4.0}, 24: {"cooldown": 3.0}}
	},
	"strike":
	{
		"title": "Momentum",
		"event": "dealt",
		"cooldown": 3.0,
		"effect":
		{
			"type": "stat",
			"stat": "attack",
			"amount": 1,
			"duration": 4.0,
			"stack": "stack",
			"limit": 2
		}
	},
	"brace":
	{
		"title": "Steady",
		"event": "received",
		"cooldown": 4.0,
		"effect":
		{"type": "stat", "stat": "defense", "amount": 1, "duration": 2.0, "stack": "ignore"}
	},
	"relief":
	{
		"title": "Relief",
		"event": "healed",
		"cooldown": 4.0,
		"effect": {"type": "stat", "stat": "res", "percent": 0.1, "duration": 3.0}
	},
	"chill":
	{
		"title": "Chill",
		"event": "applied",
		"enemy": true,
		"cooldown": 5.0,
		"effect":
		{
			"type": "stat",
			"stat": "speed",
			"percent": -0.05,
			"duration": 2.0,
			"harmful": true,
			"stack": "unique",
			"group": "chill"
		}
	},
	"resolve":
	{
		"title": "Resolve",
		"event": "enemy_defeat",
		"effect": {"type": "stat", "stat": "mag", "amount": 2, "duration": 5.0, "stack": "replace"}
	}
}
const LOADOUT = {
	"test-edge": ["strike"],
	"test-hood": ["mend", "relief"],
	"test-coat": ["guard", "brace"],
	"test-grips": ["haste"],
	"test-stride": ["opening"],
	"test-beacon": ["test-shielded-res"],
	"test-focus": ["chill", "resolve"]
}


static func traits(d, item) -> Array:
	var result = []
	for key in d.effects:
		var t = TRAITS[key].duplicate(true)
		t.key = key
		for prop in t.get("per_level", {}):
			var dest = t.effect if t.has("effect") and t.effect.has(prop) else t
			dest[prop] += t.per_level[prop] * (item.level - 1)
		for stage in t.get("gates", {}):
			if item.level >= stage:
				for prop in t.gates[stage]:
					var dest = t.effect if t.has("effect") and t.effect.has(prop) else t
					dest[prop] = t.gates[stage][prop]
		result.append(t)
	return result


static func attributes(d, item) -> Array:
	var result = []
	for group in ["primary", "secondary"]:
		for roll in item.gear_rolls[group]:
			var line = roll.duplicate()
			var rules = d.growth
			var rate = rules[group].get(roll.stat, rules[group][roll.mode])
			var factor = 1.0 + rate * (item.level - 1)
			for gate in rules.milestones:
				if gate <= item.level:
					var change = rules.milestones[gate]
					if (
						change.get("group", group) == group
						and change.get("stat", line.stat) == line.stat
					):
						factor += (
							change.get("bonus", 0.0) + change.get("rate", 0.0) * (item.level - gate)
						)
			line.value *= factor
			line.group = group
			line.stacking = d.get("stacking", {}).get(line.stat, "add")
			result.append(line)
	for gate in d.growth.milestones:
		var extra = d.growth.milestones[gate].get("extra")
		if item.level >= gate and extra:
			var line = extra.duplicate()
			line.group = "milestone"
			result.append(line)
	return result
