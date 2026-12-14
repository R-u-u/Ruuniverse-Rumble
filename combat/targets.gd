extends RefCounted


static func select(units: Array, source, spec: Dictionary, rng: RandomNumberGenerator) -> Array:
	var rule = spec.get("rule", "aggro")
	if rule == "self":
		return [source] if source.hp > 0 else []
	var side = source.side if spec.get("side") == "ally" else 1 - source.side
	var valid := units.filter(
		func(u):
			return (
				u.side == side
				and u.hp > 0
				and not u.has_status("untargetable")
				and u.slot == spec.get("slot", u.slot)
			)
	)
	if rule == "all":
		return valid
	var result := []
	while not valid.is_empty() and result.size() < spec.get("count", 1):
		var best = valid.front()
		if rule == "random":
			best = valid[rng.randi_range(0, valid.size() - 1)]
		else:
			for candidate in valid:
				if score(candidate, source, rule, spec) > score(best, source, rule, spec):
					best = candidate
		result.append(best)
		valid.erase(best)
	return result


static func score(u, source, rule, spec) -> float:
	match rule:
		"nearest":
			return -source.point.distance_squared_to(u.point)
		"hp":
			return -u.hp
		"ratio":
			return -float(u.hp) / u.stats.hp
		"highest":
			return u.stats[spec.stat]
		"lowest":
			return -u.stats[spec.stat]
	return u.stats.agr
