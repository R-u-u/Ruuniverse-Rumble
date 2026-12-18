extends RefCounted

const GearRules = preload("res://data/gear_rules.gd")
const Config = preload("res://data/balance.gd")
const LEVEL_COSTS = {
	1: [20, 0.08], 2: [30, 0.09], 3: [45, 0.10], 4: [70, 0.11], 5: [100, 0.12], 6: [150, 0.13]
}
const MAKERS = {25: 5, 50: 10, 75: 15, 100: 20, 112: 25}
const TEST_FUNDS = 10000000000


static func maker(tier: int) -> String:
	return "milestone-maker-%d" % tier


static func materials() -> Dictionary:
	var result = {NECTAR: {"name": "Nectar", "category": "Fusion", "stackable": true}}
	result[GearRules.PART] = {
		"name": "Test gear parts", "category": "Equipment materials", "stackable": true
	}
	result[GearRules.SEAL] = {
		"name": "Test gear seals", "category": "Equipment materials", "stackable": true
	}
	result[ABILITY_ITEM] = {
		"name": "Ability Notes (test)", "category": "Ability materials", "stackable": true
	}
	for hero in preload("res://player/schema.gd").catalog().values():
		result[copy_id(hero.id)] = {
			"name": hero.name + " copies",
			"category": "Fusion",
			"stackable": true,
			"definition": hero.id
		}
	for tier in Config.RARITIES:
		result[maker(tier)] = {
			"name": "Milestone-Maker " + Config.RARITIES[tier][0],
			"rarity": tier,
			"stackable": true,
			"category": "Level materials"
		}
	return result


static func item_name(id: String) -> String:
	return materials().get(id, {}).get("name", id)


static func step(tier: int, level: int) -> int:
	var pair = LEVEL_COSTS[tier]
	return roundi(pair[0] * pow(1.0 + pair[1], level - 1))


const COPIES = {
	1: [4, 8, 12, 16, 20, 24],
	2: [3, 6, 9, 12, 15, 18],
	3: [2, 4, 6, 8, 10, 12],
	4: [2, 3, 4, 5, 6, 7],
	5: [1, 2, 3, 4, 5, 6],
	6: [1, 1, 2, 2, 3, 3]
}
const NECTAR = "fusion-nectar"
# Development quantities indexed by rarity and then target stage minus one.
const NECTAR_COSTS = {
	1: [1, 2, 3, 4, 5, 6],
	2: [2, 4, 6, 8, 10, 12],
	3: [3, 6, 9, 12, 15, 18],
	4: [4, 8, 12, 16, 20, 24],
	5: [5, 10, 15, 20, 25, 30],
	6: [6, 12, 18, 24, 30, 36]
}
const TEST_STACK = 1000


static func copy_id(definition: String) -> String:
	return "hero-copy/" + definition


const ABILITY_ITEM = "dev-ability-notes"
const ABILITY_BASE = 25
const ABILITY_RATE = 0.10
const ABILITY_GATES = {8: 2, 16: 4, 24: 6, 32: 8}
