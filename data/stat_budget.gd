extends RefCounted

const Config = preload("res://data/balance.gd")


# Authoring only. Never called during stat resolution.
static func validate(
	hero: Dictionary,
	weights: Dictionary = Config.WEIGHTS,
	tolerance: float = Config.BUDGET_TOLERANCE
) -> Dictionary:
	var tier = Config.RARITIES.get(hero.get("rarity"))
	if tier == null or not is_finite(tolerance) or tolerance < 0:
		return {"valid": false, "error": "Invalid rarity or tolerance"}
	var base := 0.0
	var growth := 0.0
	for key in Config.STATS:
		var weight = weights.get(key)
		var value = hero.get(key)
		var delta = hero.get("growth", {}).get(key, 0)
		for number in [weight, value, delta]:
			if not (number is int or number is float) or not is_finite(number):
				return {"valid": false, "error": "Missing or invalid value for " + key}
		if weight <= 0:
			return {"valid": false, "error": "Nonpositive weight for " + key}
		base += value * weight
		growth += delta * weight
	var base_gap: float = base - tier[1]
	var growth_gap: float = growth - tier[2]
	return {
		"rarity": tier[0],
		"base": base,
		"growth": growth,
		"target_base": tier[1],
		"target_growth": tier[2],
		"base_gap": base_gap,
		"growth_gap": growth_gap,
		"valid": absf(base_gap) <= tier[1] * tolerance and absf(growth_gap) <= tier[2] * tolerance
	}
