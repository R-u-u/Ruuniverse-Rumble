extends RefCounted

const Config = preload("res://data/balance.gd")
const LEVEL_COSTS = {
	1: [20, 0.08], 2: [30, 0.09], 3: [45, 0.10], 4: [70, 0.11], 5: [100, 0.12], 6: [150, 0.13]
}
const MAKERS = {25: 5, 50: 10, 75: 15, 100: 20, 112: 25}
const TEST_FUNDS = 10000000000


static func maker(tier: int) -> String:
	return "milestone-maker-%d" % tier


static func materials() -> Dictionary:
	var result = {}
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
