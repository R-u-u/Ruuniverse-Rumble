extends RefCounted

const Config = preload("res://data/balance.gd")
const Skills = preload("res://data/abilities.gd")
const Looks = preload("res://data/looks.gd")
const ARCHETYPES = {
	"Tank": "Absorbs, mitigates or redirects incoming damage.",
	"Assault": "Deals direct damage.",
	"Support": "Heals, enhances or sustains allies.",
	"Utility": "Manipulates resources or controls the battlefield.",
	"Wildcard": "Combines roles or adapts to unconventional situations."
}
const SELF = {"rule": "self"}
const WEAK = {"side": "ally", "rule": "ratio"}
const TEAM = {"side": "ally", "rule": "all"}
const BASIC = {"type": "physical", "scale": 1.0}
const WARD = {"type": "shield", "amount": 8, "duration": 5}
const MEND = {"type": "heal", "amount": 9}
const FOCUS = {"type": "energy", "amount": 5}
const BURN = {"type": "dot", "amount": 4, "duration": 3, "interval": 1, "harmful": true}
const HASTE = {"type": "stat", "stat": "speed", "percent": 0.15, "duration": 4}
const SLOW = {"type": "stat", "stat": "speed", "percent": -0.12, "duration": 3, "harmful": true}
const MAGIC = {"type": "magical", "scale": 2.5}
const BURST = {"type": "physical", "scale": 2.5}
const FINISH = {"type": "physical", "scale": 4.0}
const HOT = {"type": "hot", "amount": 6, "duration": 4, "interval": 1}

static var PARTIES := [
	[
		hero(
			"A1",
			30,
			"Tank",
			"Tank",
			"Shield",
			3,
			280,
			17,
			8,
			33,
			{},
			BASIC,
			[
				"Guard break",
				"Strike and shield self.",
				60,
				[BURST, {"type": "shield", "amount": 10, "duration": 4, "target": SELF}]
			],
			["Brace", "threshold", WARD, SELF],
			["Resolve", "ally_defeat", FOCUS, SELF],
			[
				"Bulwark",
				"Shield the party and raise own aggro.",
				[
					{"type": "shield", "duration": 8, "amount": 44},
					{"type": "aggro", "amount": 20, "duration": 8, "target": SELF}
				],
				TEAM
			],
			Config.DEMO_GROWTH,
			{
				"prestige_skills":
				{
					"catalyst":
					{
						3: {"label": "Guard break costs 50 energy", "set": {"cost": 50}},
						6:
						{
							"label": "Guard break adds 5 energy",
							"append": [FOCUS.merged({"target": SELF})]
						}
					}
				}
			}
		),
		hero(
			"A2",
			15,
			"Striker",
			"Assault",
			"Physical",
			2,
			215,
			16,
			5,
			48,
			Looks.RANGED,
			BASIC,
			["Pulse", "Deal 1.8× physical damage.", 40, [{"type": "physical", "scale": 1.8}]],
			["Momentum", "activation", {"type": "initiative", "amount": 5}, SELF],
			["Rush", "enemy_defeat", HASTE, SELF],
			["Volley", "Hit every enemy.", [BURST], {"rule": "all"}],
			Config.DEMO_GROWTH
		),
		hero(
			"A3",
			10,
			"Mage",
			"Utility",
			"Affliction",
			4,
			235,
			22,
			6,
			36,
			Looks.RANGED,
			{"type": "magical", "scale": 1.0},
			["Flare", "Deal magic damage and burn.", 60, [MAGIC, BURN]],
			["Charge", "ally_defeat", FOCUS, SELF],
			["Chill", "activation", SLOW, {}],
			["Storm", "Damage and slow every enemy.", [MAGIC, SLOW], {"rule": "all"}],
			Config.DEMO_GROWTH
		)
	],
	[
		hero(
			"B1",
			10,
			"Healer",
			"Support",
			"Healing",
			3,
			290,
			18,
			8,
			34,
			{},
			BASIC,
			["Restore", "Heal the weakest ally.", 40, [{"type": "heal", "scale": 2.0}], WEAK],
			["Recovery", "threshold", HOT, SELF],
			["Gift", "start", FOCUS, SELF],
			["Renew", "Heal all allies over time.", [MEND, HOT], TEAM],
			Config.DEMO_GROWTH
		),
		hero(
			"B2",
			10,
			"Support",
			"Support",
			"Enhancement",
			2,
			220,
			17,
			5,
			46,
			Looks.RANGED,
			BASIC,
			["Tempo", "Hasten allies.", 40, [HASTE], TEAM],
			["Inspire", "start", FOCUS, TEAM],
			["Cover", "ally_defeat", WARD, WEAK],
			["Rally", "Shield and hasten allies.", [WARD, HASTE], TEAM],
			Config.DEMO_GROWTH
		),
		hero(
			"B3",
			5,
			"Assassin",
			"Assault",
			"Burst",
			4,
			240,
			22,
			6,
			37,
			Looks.LIGHT,
			BASIC,
			["Ambush", "Strike the weakest enemy.", 60, [BURST], {"rule": "ratio"}],
			["Hunt", "enemy_defeat", FOCUS, SELF],
			["Escape", "threshold", HASTE, SELF],
			["Execute", "Hit the lowest HP enemy.", [FINISH], {"rule": "hp"}],
			Config.DEMO_GROWTH
		)
	]
]


static func hero(
	code,
	agr,
	role,
	archetype,
	subtype,
	rarity,
	hp,
	atk,
	defense,
	speed,
	visual,
	basic,
	catalyst,
	first,
	second,
	climax,
	growth := {},
	progression := {}
) -> Dictionary:
	var id := "demo_" + str(code).to_lower()
	var row := {
		"id": id,
		"title": code,
		"name": role,
		"description": "Temporary %s demonstration." % role,
		"role": role,
		"archetype": archetype,
		"subtype": subtype,
		"rarity": rarity,
		"tags": [],
		"growth": growth.duplicate(true),
		"progression": progression.duplicate(true),
		"hp": hp,
		"attack": atk,
		"mag": atk,
		"defense": defense,
		"res": defense,
		"speed": speed,
		"crit": 0.0,
		"cdmg": 1.5,
		"acc": 1.0,
		"eva": 0.0,
		"ten": 0.0,
		"agr": agr,
		"visual": visual,
		"target": {"rule": "aggro"}
	}
	row.basic = Skills.make(id + "_basic", "Basic", basic.type, [basic])
	row.catalyst = Skills.make(
		id + "_cat",
		catalyst[0],
		catalyst[1],
		catalyst[3],
		{"cost": catalyst[2], "target": catalyst[4] if catalyst.size() > 4 else {}}
	)
	row.climax = Skills.make(
		id + "_ult",
		climax[0],
		climax[1],
		climax[2],
		{
			"cost": Config.DEMO_CLIMAX_COST,
			"cooldown": Config.DEMO_CLIMAX_COOLDOWN,
			"target": climax[3]
		}
	)
	for slot in ["passive1", "passive2"]:
		var p: Array = first if slot == "passive1" else second
		row[slot] = Skills.make(
			id + "_" + slot,
			p[0],
			p[1] + " → " + p[2].type,
			[p[2]],
			{
				"event": p[1],
				"target": p[3],
				"condition": {"below": Config.DEMO_THRESHOLD} if p[1] == "threshold" else {}
			}
		)
	for slot in progression.get("prestige_skills", {}):
		row[slot].prestige_modifications = progression.prestige_skills[slot].duplicate(true)
	preload("res://data/demo_tracks.gd").author(row)
	freeze(row)
	return row


static func freeze(value) -> void:
	if value is Dictionary or value is Array:
		if value.is_read_only():
			return
		for item in value:
			freeze(value[item] if value is Dictionary else item)
		value.make_read_only()
