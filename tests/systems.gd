extends SceneTree

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
const Owned = preload("res://data/owned.gd")
var checks := 0
var failures := 0


func check(value: bool, label: String) -> void:
	checks += 1
	if not value:
		push_error(label)
		failures += 1


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var ids := {}
	for team in Roster.PARTIES:
		for hero in team:
			check(
				hero.is_read_only() and not ids.has(hero.id) and hero.rarity in range(1, 7),
				"Definition"
			)
			ids[hero.id] = true
			for slot in ["basic", "catalyst", "passive1", "passive2", "climax"]:
				check(
					not ids.has(hero[slot].id) and not hero[slot].effects.is_empty(), "Ability ID"
				)
				ids[hero[slot].id] = true
	var owned := Owned.new(Roster.PARTIES[0][0])
	owned.patches.catalyst = {"cost": 7}
	owned.ability_levels.catalyst = 3
	owned.modifiers.append({"type": "stat", "source": "test", "stat": "attack", "amount": 3})
	var battle := Battle.new([[owned], Roster.PARTIES[1]])
	var a = battle.units[0]
	check(
		a.skills.catalyst.cost == 7 and a.skills.catalyst.level == 3 and a.hero.catalyst.cost == 60,
		"Owned isolation"
	)
	var buff := {"type": "stat", "stat": "attack", "percent": 0.25, "limit": 2, "duration": 1}
	for i in 3:
		a.add(buff, "aura", 0)
	check(a.stats.attack == 30 and a.effects.size() == 3, "Stack cap and flat before percentage")
	a.remove("test")
	check(a.stats.attack == 25.5, "Source removal")
	battle.advance(1)
	check(a.stats.attack == 17, "Timed expiration")
	damage_checks()
	target_checks()
	trigger_checks()
	roster_checks()
	clock_checks()
	var ui = preload("res://ui/main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	await process_frame
	ui._process(11)
	check(not ui.cards[1].climax.disabled, "Climax ready")
	ui.cards[1].climax.pressed.emit()
	check(ui.battle.units[1].energy == 0 and ui.cards[1].action.disabled, "Shared energy")
	ui._process(1)
	ui.restart()
	check(ui.battle.units[1].energy == 0 and ui.field.effects.is_empty(), "Clean restart")
	print("System checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))


func damage_checks() -> void:
	var b := Battle.new(Roster.PARTIES)
	var a = b.units[0]
	var t = b.units[3]
	t.add({"type": "stat", "stat": "res", "amount": 3}, "resist", 0)
	b.apply(a, t, Roster.BASIC, "p")
	check(t.hp == 281, "Physical defense")
	b.apply(a, t, {"type": "magical", "scale": 1}, "m")
	check(t.hp == 275, "Magic resistance")
	a.add({"type": "stat", "stat": "crit", "amount": 1}, "crit", 0)
	b.apply(a, t, Roster.BASIC, "p")
	check(t.hp == 257, "Critical damage")
	t.add({"type": "stat", "stat": "eva", "amount": 1}, "dodge", 0)
	b.apply(a, t, Roster.BASIC, "p")
	check(t.hp == 257, "Evasion")
	t.remove("dodge")
	a.add({"type": "stat", "stat": "acc", "amount": -1}, "blind", 0)
	b.apply(a, t, Roster.BASIC, "p")
	check(t.hp == 257, "Accuracy")
	b.apply(a, t, Roster.WARD, "ward")
	b.hurt(a, t, 10, "")
	check(t.hp == 255, "Shield absorption")
	b.apply(a, t, Roster.HOT, "regen")
	b.apply(a, t, Roster.BURN, "burn")
	b.advance(1)
	check(t.hp == 257, "Periodic treatment and damage")
	b.apply(a, t, {"type": "status", "id": "silence", "duration": 1}, "test")
	t.energy = 100
	check(not b.can_cast(t), "Silence")
	b.apply(a, t, {"type": "remove", "id": "silence"}, "cleanse")
	check(b.can_cast(t), "Cleanse")
	t.add({"type": "stat", "stat": "ten", "amount": 1}, "resist", 1)
	b.apply(a, t, Roster.SLOW, "slow")
	check(t.stats.speed == 34, "Tenacity")
	b.apply(
		a,
		t,
		{
			"type": "status",
			"id": "test",
			"duration": 0.5,
			"on_expire": {"type": "energy", "amount": -5}
		},
		"timer"
	)
	b.advance(0.5)
	check(not t.has_status("test") and t.energy == 95, "Expiration hook")


func target_checks() -> void:
	var b := Battle.new(Roster.PARTIES)
	var a = b.units[0]
	var t = b.units[5]
	b.apply(a, t, {"type": "aggro", "amount": 10, "duration": 1}, "taunt")
	check(b.targets(a, {}) == [t], "Aggro")
	check(b.targets(a, {"rule": "nearest"}) == [b.units[3]], "Nearest")
	check(b.targets(a, {"rule": "highest", "stat": "attack"}) == [t], "Highest")
	check(b.targets(a, {"rule": "lowest", "stat": "defense"}) == [b.units[4]], "Lowest")
	t.hp = 230
	check(
		b.targets(a, {"rule": "ratio"}) == [t] and b.targets(a, {"rule": "hp"}) == [b.units[4]],
		"Relative vs absolute HP"
	)
	check(b.targets(a, {"rule": "random", "count": 2}).size() == 2, "Random multi")
	check(
		b.targets(a, Roster.TEAM).size() == 3 and b.targets(a, Roster.SELF) == [a], "Team and self"
	)
	b.hurt(a, t, 300, "")
	b.resolve()
	check(b.targets(a, {"slot": 2}).is_empty() and b.targets(a, {}) != [t], "Defeated exclusion")
	b.heal(t, 10)
	check(t.hp == 0 and not b.can_cast(t), "No resurrection")


func trigger_checks() -> void:
	var b := Battle.new(Roster.PARTIES)
	var a = b.units[1]
	check(b.units[3].energy == 10, "Battle start")
	a.energy = 100
	b.cast(a)
	check(a.energy == 60 and a.initiative == 5, "Catalyst passive")
	a.energy = 100
	b.cast(a, "climax")
	a.energy = 100
	check(not b.can_cast(a, "climax"), "Climax cooldown")
	var tank = b.units[0]
	b.hurt(b.units[3], tank, 200, "")
	b.resolve()
	check(tank.has_status("shield"), "Threshold")
	a.skills.passive1.event = "applied"
	a.skills.passive1.effects = [{"type": "status", "id": "loop", "limit": 10}]
	b.event("applied", a)
	b.resolve()
	check(a.effects.size() == 1, "Recursive passive guard")


func clock_checks() -> void:
	var teams := Roster.PARTIES.duplicate(true)
	for team in teams:
		for row in team:
			row.speed = 40
			row.crit = 0.25
			row.eva = 0.1
	var reference := []
	for rate in [1.0, 0.5, 2.0, 4.0]:
		var b := Battle.new(teams)
		var trace := []
		var clock := weakref(b) as WeakRef
		b.logged.connect(func(line): trace.append("%.5f " % clock.get_ref().elapsed + line))
		b.rate = rate
		b.paused = true
		b.advance(10)
		check(b.elapsed == 0 and trace.is_empty(), "Pause")
		b.paused = false
		b.advance(2.5 / rate)
		check(trace.size() == 6, "Simultaneous basics")
		var frames := 1 if rate == 1.0 else 1000
		for i in frames:
			b.advance(120.0 / frames / rate)
		if reference.is_empty():
			reference = trace
		check(reference == trace and b.winner != -1, "Frame independent trace")


func roster_checks() -> void:
	for index in 6:
		for slot in ["catalyst", "climax"]:
			var b := Battle.new(Roster.PARTIES)
			var unit = b.units[index]
			unit.energy = 100
			var skill = unit.skills[slot]
			b.cast(unit, slot)
			check(unit.energy == 100 - skill.cost, skill.id)
	var b := Battle.new(Roster.PARTIES)
	var a = b.units[0]
	var t = b.units[3]
	var names := []
	b.triggered.connect(func(name, _u): names.append(name))
	a.add({"type": "stat", "stat": "crit", "amount": 1}, "luck", 0)
	b.apply(a, t, Roster.BASIC, "sample")
	b.heal(t, 2)
	b.apply(a, t, {"type": "status", "id": "mark", "duration": 1}, "tag")
	b.advance(1)
	for name in ["dealt", "critical", "received", "healed", "applied", "removed"]:
		check(names.has(name), name)
	var outcomes := []
	for frames in [1, 400]:
		var sim := Battle.new(Roster.PARTIES)
		sim.units[2].energy = 100
		sim.cast(sim.units[2], "climax")
		for i in frames:
			sim.advance(10.0 / frames)
		var snapshot := []
		for u in sim.units:
			snapshot.append([u.hp, u.energy, roundi(u.initiative * 10000), u.effects.size()])
		outcomes.append(snapshot)
	check(outcomes[0] == outcomes[1], "Speed modifier expiration across frame sizes")
