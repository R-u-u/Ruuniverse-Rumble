extends RefCounted

const Gear = preload("res://data/equipment.gd")
const Config = preload("res://data/balance.gd")


# Validate authored policies before any arithmetic.
static func valid_cap(policy: Dictionary) -> bool:
	var mode = policy.get("policy")
	if mode == "none":
		return true
	for field in ["threshold", "ceiling"] if mode == "soft" else ["ceiling"]:
		var v = policy.get(field)
		if not (v is int or v is float) or not is_finite(v):
			return false
	return mode == "hard" or (mode == "soft" and policy.ceiling > policy.threshold)


static func soft_cap(x: float, threshold: float, ceiling: float) -> float:
	if not is_finite(threshold) or not is_finite(ceiling) or ceiling <= threshold:
		push_error("Soft cap requires finite ceiling > threshold")
		return x
	if x <= threshold:
		return x
	var span := ceiling - threshold
	var excess := x - threshold
	# Equivalent rational form avoids multiplying two potentially large values.
	return minf(ceiling, threshold + span / (1.0 + span / excess))


static func policy_for(
	key: String, options: Dictionary, level: int, prestige: int, normalized_hp: float
) -> Dictionary:
	var custom = options.get("caps", {}).get(key)
	if custom != null:
		if custom is Dictionary and valid_cap(custom):
			return custom.duplicate()
		push_error("Invalid cap override for " + key)
	var curve: Dictionary
	var factor: float
	if key in ["defense", "res"]:
		curve = Config.DEFENSE_CURVE
		factor = (
			(1.0 + curve.per_level * (level - Config.LEVEL_MIN))
			* pow(1.0 + curve.per_prestige, prestige)
		)
	elif key == "speed":
		curve = Config.SPEED_CURVE.duplicate()
		curve.merge(options.get("speed_curve", {}), true)
		if (
			curve.reference_hp <= 0
			or curve.sensitivity < 0
			or curve.threshold <= 0
			or curve.ceiling <= curve.threshold
		):
			push_error("Invalid speed curve")
			curve = Config.SPEED_CURVE
		factor = (
			(1.0 + curve.sensitivity)
			/ (1.0 + curve.sensitivity * normalized_hp / curve.reference_hp)
		)
	else:
		return Config.DEFAULT_CAPS.get(key, Config.NO_CAP).duplicate()
	return {
		"policy": "soft", "threshold": curve.threshold * factor, "ceiling": curve.ceiling * factor
	}


static func constrain(key: String, x: float, policy: Dictionary):
	match policy.policy:
		"soft":
			x = soft_cap(x, policy.threshold, policy.ceiling)
		"hard":
			x = minf(x, policy.ceiling)
	match key:
		"hp":
			return maxi(Config.MIN_HP, roundi(x))
		"speed":
			return maxf(Config.MIN_SPEED, x)
		"crit":
			return clampf(x, 0.0, 1.0)
	return x


# Preview and combat both start from an immutable definition and detached ownership.
static func permanent(hero: Dictionary, record, items: Dictionary = {}) -> Dictionary:
	var level := clampi(record.level, Config.LEVEL_MIN, Config.LEVEL_MAX)
	var prestige := clampi(record.prestige, Config.PRESTIGE_MIN, Config.PRESTIGE_MAX)
	var options: Dictionary = hero.get("progression", {})
	var milestones: Dictionary = options.get("milestones", Config.MILESTONES)
	var bonus := 0.0
	for stage in milestones:
		if level >= stage:
			bonus += milestones[stage]
	var rows := {}
	for key in Config.STATS:
		var base: float = hero[key]
		var growth: float = hero.get("growth", {}).get(key, 0.0) * (level - Config.LEVEL_MIN)
		var eligible: bool = key in Config.ELIGIBLE
		var use_bonus: bool = options.get("milestone_eligible", {}).get(key, eligible)
		var use_prestige: bool = options.get("prestige_eligible", {}).get(key, eligible)
		var rate: float = options.get("prestige_rates", {}).get(key, Config.PRESTIGE_RATE)
		var milestone_factor := 1.0 + bonus if use_bonus else 1.0
		var prestige_factor := pow(1.0 + rate, prestige) if use_prestige else 1.0
		var raw := base + growth
		var after_milestones := raw * milestone_factor
		var permanent_value := after_milestones * prestige_factor
		rows[key] = {
			"base": base,
			"growth": growth,
			"raw": raw,
			"milestone": after_milestones - raw,
			"prestige": permanent_value - after_milestones,
			"multiplier": milestone_factor * prestige_factor,
			"equipment": 0.0,
			"intrinsic": permanent_value,
			"sources": [],
			"gear_flat": 0.0,
			"gear_percent": 0.0,
			"gear_factor": 1.0,
			"skin": 0.0,
			"uncapped_permanent": permanent_value
		}
	if not record is Dictionary:
		items = record.items
	var slots = record.get("equipment", {}) if record is Dictionary else record.equipment
	for slot in Gear.SLOTS:
		var id = slots.get(slot, "")
		var item = items.get(id, {})
		if not item.has("gear_version"):
			continue
		var d = Gear.definitions[item.item]
		for line in Gear.Rules.attributes(d, item):
			var row = rows[line.stat]
			line.source = id
			row.sources.append(line)
			if line.mode != "relative":
				row.gear_flat += line.value
			elif line.get("stacking") == "multiply":
				row.gear_factor *= 1.0 + line.value
			else:
				row.gear_percent += line.value
	for row in rows.values():
		row.uncapped_permanent = (
			(row.intrinsic + row.gear_flat) * (1.0 + row.gear_percent) * row.gear_factor
		)
		row.equipment = row.uncapped_permanent - row.intrinsic
	# Strip only ordinary progression before deriving speed. No temporary inputs.
	var hp: Dictionary = rows.hp
	var normalized_hp: float = (
		hp.uncapped_permanent / hp.multiplier - hp.growth if hp.multiplier > 0 else hp.base
	)
	normalized_hp = maxf(Config.MIN_HP, normalized_hp)
	for key in rows:
		var row: Dictionary = rows[key]
		row.cap = policy_for(key, options, level, prestige, normalized_hp)
		row.permanent = constrain(key, row.uncapped_permanent, row.cap)
	return {"level": level, "prestige": prestige, "normalized_hp": normalized_hp, "rows": rows}


# Keep transient effects out of the permanent snapshot. Future special stacking
# rules can be selected here without changing progression or the battle clock.
static func effective(
	snapshot: Dictionary, effects: Array = [], breakdown: Dictionary = {}
) -> Dictionary:
	var values := {}
	for key in Config.STATS:
		var row: Dictionary = snapshot.rows[key]
		var flat := 0.0
		var percent := 0.0
		for e in effects:
			if e.get("stat") == key:
				flat += e.get("amount", 0)
				percent += e.get("percent", 0)
		var raw: float = (row.uncapped_permanent + flat) * (1.0 + percent)
		values[key] = constrain(key, raw, row.cap)
		var detail := row.duplicate(true)
		detail.temporary_flat = flat
		detail.temporary_percent = percent
		detail.uncapped_effective = raw
		detail.final = values[key]
		breakdown[key] = detail
	return values
