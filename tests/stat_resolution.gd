extends SceneTree

const Config = preload("res://data/balance.gd")
const R = preload("res://data/stat_resolver.gd")
const Budget = preload("res://data/stat_budget.gd")
const Roster = preload("res://data/roster.gd")
const Owned = preload("res://data/owned.gd")
const Fighter = preload("res://combat/fighter.gd")
const Battle = preload("res://combat/battle.gd")
const Hub = preload("res://ui/hub.tscn")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var checks := 0
var failures := 0


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func near(actual: float, expected: float, label: String):
	check(absf(actual - expected) < 0.0000001, label + " got " + str(actual))


func _initialize():
	run.call_deferred()


func resolve(hero, level := 1, prestige := 0):
	return R.permanent(hero, {"level": level, "prestige": prestige})


func baseline():
	for team in Roster.PARTIES:
		for hero in team:
			var unit = Fighter.new(hero, 0, 0)
			for key in Config.STATS:
				near(unit.stats[key], hero[key], hero.name + " baseline " + key)
			var report = Budget.validate(hero)
			check(report.target_base == Config.RARITIES[hero.rarity][1], "Budget tier")
			near(report.growth, 1.5, "Weighted growth")
			print(
				hero.name,
				" base budget ",
				report.base,
				" / ",
				report.target_base,
				", growth ",
				report.growth,
				" / ",
				report.target_growth
			)
			check(hero.is_read_only() and hero.growth.is_read_only(), "Immutable data")
	var weights = Config.WEIGHTS.duplicate()
	weights.hp += 1
	var tank = Roster.PARTIES[0][0]
	near(Budget.validate(tank, weights).base - Budget.validate(tank).base, 280, "Author weights")
	check(not Budget.validate(tank, {}).valid, "Invalid weights")
	check(Budget.validate(tank, Config.WEIGHTS, 1.0).valid, "Tolerance")
	near(tank.hp, 280, "Budget does not rebalance")
	var blank = tank.duplicate(true)
	blank.erase("growth")
	near(resolve(blank, 24).rows.hp.raw, 280, "Missing growth")
	blank.growth = {"hp": 0.5, "attack": 0.125}
	var rows = resolve(blank, 2).rows
	near(rows.hp.uncapped_permanent, 280.5, "Fractional health")
	near(rows.hp.permanent, 281, "Combat rounding")
	near(rows.attack.permanent, 17.125, "Fractional attack")
	near(rows.mag.permanent, 17, "MAG independent")


func progression():
	var hero = Roster.PARTIES[0][0]
	for level in [1, 24, 25, 49, 50, 74, 75, 99, 100, 111, 112]:
		var bonus := 0.30 if level == 112 else 0.05 * floori(level / 25.0)
		for p in 7:
			var snap = resolve(hero, level, p)
			var row = snap.rows.attack
			var raw = 17 + (level - 1)
			near(row.growth, level - 1, "Fixed growth")
			near(row.milestone, raw * bonus, "Milestone")
			near(row.prestige, raw * (1 + bonus) * (pow(1.12, p) - 1), "Compound")
			near(row.permanent, raw * (1 + bonus) * pow(1.12, p), "Full formula")
			near(snap.normalized_hp, 280, "Normalized HP")
			for key in ["agr", "acc", "eva", "cdmg", "crit", "ten"]:
				near(snap.rows[key].permanent, hero[key], "Excluded " + key)
	near(resolve(hero, 112, 6).rows.hp.multiplier, 1.30 * 1.973822685184, "P6 and L112")
	check(resolve(hero, 121, 7) == resolve(hero, 112, 6), "Legacy record bounded")
	var custom = hero.duplicate(true)
	custom.progression = {
		"milestones": {25: 0.25},
		"milestone_eligible": {"attack": false},
		"prestige_eligible": {"mag": false, "agr": true},
		"prestige_rates": {"agr": 0.05}
	}
	var rows = resolve(custom, 25, 2).rows
	near(rows.attack.permanent, 41 * 1.12 * 1.12, "Opt out of milestones")
	near(rows.mag.permanent, 17 * 1.25, "Custom milestone only")
	near(rows.agr.permanent, custom.agr * 1.05 * 1.05, "Opt in with custom rate")


func constraints():
	check(
		not R.valid_cap({"policy": "soft", "threshold": 10, "ceiling": 10}), "Reject equal bounds"
	)
	check(
		not R.valid_cap({"policy": "soft", "threshold": 10, "ceiling": 5}), "Reject reversed bounds"
	)
	check(
		not R.valid_cap({"policy": "soft", "threshold": 0, "ceiling": INF}),
		"Reject nonfinite bounds"
	)
	near(R.soft_cap(8, 10, 30), 8, "Below cap")
	near(R.soft_cap(10, 10, 30), 10, "Continuous threshold")
	near(R.soft_cap(10.00000001, 10, 30), 10, "Right limit")
	near(R.soft_cap(30, 10, 30), 20, "Half headroom")
	near(R.soft_cap(1e300, 10, 30), 30, "Stable asymptote")
	var previous := 10.0
	var gain := 1.0
	for i in range(11, 201):
		var x = R.soft_cap(i, 10, 30)
		check(x > previous and x < 30 and x - previous < gain, "Increasing with diminishing gains")
		gain = x - previous
		previous = x
	var hero = Roster.PARTIES[0][0].duplicate(true)
	hero.defense = 100
	hero.res = 100
	hero.speed = 150
	var original = resolve(hero)
	for key in ["defense", "res"]:
		var start = original.rows[key]
		for advanced in [resolve(hero, 25), resolve(hero, 1, 2)]:
			var row = advanced.rows[key]
			check(
				row.cap.threshold > start.cap.threshold and row.cap.ceiling > start.cap.ceiling,
				"Defense growth"
			)
			check(
				row.permanent > start.permanent and row.permanent < row.cap.ceiling,
				"Effective defense"
			)
	hero.hp *= 2
	var heavy = resolve(hero)
	check(
		(
			heavy.rows.speed.cap.threshold < original.rows.speed.cap.threshold
			and heavy.rows.speed.cap.ceiling < original.rows.speed.cap.ceiling
		),
		"Durability trades speed"
	)
	near(
		resolve(hero, 112, 6).rows.speed.cap.threshold,
		heavy.rows.speed.cap.threshold,
		"Growth neutral"
	)
	hero.progression = {"speed_curve": {"sensitivity": 0.0}}
	near(resolve(hero).rows.speed.cap.threshold, 64, "Speed override")
	hero.progression = {
		"caps":
		{
			"acc": {"policy": "hard", "ceiling": 0.8},
			"eva": {"policy": "none"},
			"ten": {"policy": "soft", "threshold": 0.5, "ceiling": 1.0},
			"res": {"policy": "none"}
		}
	}
	hero.eva = 1.5
	hero.ten = 1.0
	hero.crit = 3
	var unit = Fighter.new(hero, 0, 0)
	near(unit.stats.acc, 0.8, "Hard ACC")
	near(unit.stats.eva, 1.5, "Uncapped EVA")
	near(unit.stats.ten, 0.75, "Soft TEN")
	near(unit.stats.crit, 1, "CRIT safe")
	near(unit.stats.res, 100, "Disable defense cap")
	var speed = unit.stats.speed
	unit.add({"type": "stat", "stat": "hp", "amount": 1000}, "health", 0)
	unit.add({"type": "shield", "amount": 99999}, "ward", 0)
	near(unit.stats.speed, speed, "Temporary health and shield excluded")
	near(unit.shield(), 3 * unit.stats.hp, "Shield independent")
	unit.add({"type": "stat", "stat": "defense", "amount": 10, "percent": 0.2}, "armor", 0)
	for i in 5:
		unit.recalculate()
	near(unit.breakdown.defense.uncapped_effective, 132, "Apply once")
	near(unit.breakdown.defense.final, R.soft_cap(132, 12, 24), "One constraint pass")
	unit.remove("armor")
	near(unit.stats.defense, original.rows.defense.permanent, "No cap drift")
	unit.add({"type": "stat", "stat": "speed", "amount": -1000}, "slow", 0)
	unit.add({"type": "stat", "stat": "hp", "amount": -5000}, "curse", 0)
	near(unit.stats.speed, 0.01, "Speed floor")
	near(unit.stats.hp, 1, "HP floor")


func run():
	var preview = "--preview" in OS.get_cmdline_user_args()
	if not preview:
		baseline()
		progression()
		constraints()
	var folder = "user://stats-" + Schema.uid()
	DirAccess.make_dir_absolute(folder)
	var p = Schema.starter()
	p.display_name = "Stat test"
	var key = p.party[0]
	p.heroes[key].level = 25
	p.heroes[key].prestige = 1
	var file = FileAccess.open(folder.path_join("profile.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(p))
	file.close()
	var hub = Hub.instantiate()
	hub.profile = Profile.new(folder)
	root.add_child(hub)
	if preview:
		auto_accept_quit = false
		await root.close_requested
	else:
		var saved = hub.profile.snapshot()
		var expected = resolve(Roster.PARTIES[0][0], 25, 1)
		for route in ["Heroes", "Party"]:
			hub.navigation[route].pressed.emit()
			hub.destination.roster_buttons[key].pressed.emit()
			if route == "Heroes":
				var body = hub.destination.page.report.get_parsed_text()
				check(
					"HP" in body and "470" in body and "ATK" in body and "48.22" in body,
					"Hero table"
				)
				hub.destination.page.back()
			else:
				var body = hub.destination.details.text
				check("HP  470" in body and "ATK  48.22" in body, route + " inspection")
			hub.destination.back()
		hub.open_arena()
		var tank = hub.destination.battle.units[0]
		check(tank.permanent == expected, "Preview and combat match")
		near(tank.stats.attack, 48.216, "Actual combat attack")
		tank.add({"type": "stat", "stat": "attack", "amount": 40}, "buff", 0)
		near(tank.stats.attack, 88.216, "Temporary flat after progression")
		check(tank.permanent == expected, "Permanent data isolated")
		hub.destination.leave_button.pressed.emit()
		check(
			(
				hub.profile.snapshot().heroes == saved.heroes
				and Profile.new(folder).snapshot().heroes == saved.heroes
			),
			"Save isolation"
		)
		hub.open_arena()
		near(hub.destination.battle.units[0].stats.attack, 48.216, "No carryover")
		hub.destination.leave_button.pressed.emit()
	hub.queue_free()
	await process_frame
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	if not preview:
		print("Stat resolution checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
