extends RefCounted


static func make(
	id: String, title: String, description: String, effects: Array, options := {}
) -> Dictionary:
	var ability := {
		"id": id,
		"title": title,
		"description": description,
		"effects": effects,
		"cost": 0,
		"cooldown": 0.0,
		"target": {},
		"event": "",
		"condition": {},
		"animation": "",
		"visual": null,
		"growth": {},
		"prestige_modifications": {},
		"milestones": {}
	}
	ability.merge(options, true)
	return ability
