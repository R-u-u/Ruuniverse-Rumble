extends SceneTree
const Battle = preload("res://combat/battle.gd")
const Schema = preload("res://player/schema.gd")
const Profile = preload("res://player/profile.gd")
const Roster = preload("res://data/roster.gd")
var checks = 0
var failures = 0


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func _initialize():
	run.call_deferred()


func targeting():
	for index in 3:
		var party = [Roster.PARTIES[1][2], Roster.PARTIES[0][1]]
		party.insert(index, Roster.PARTIES[0][0])
		var b = Battle.new([party, Roster.PARTIES[1]])
		var tank = b.units[index]
		var assassin = b.units[1 if index == 0 else 0]
		var enemy = b.units[4]
		check(tank.stats.agr == 30 and assassin.stats.agr == 5, "Provisional AGR")
		b.advance(2.2)
		check(tank.hp < 280 and assassin.hp == 240, "Actual first hit slot " + str(index))
		check(
			"aggro" in b.target_log[-1] and tank.hero.title in b.target_log[-1], "Recorded decision"
		)
		b.apply(assassin, assassin, {"type": "aggro", "duration": 1, "amount": 25}, "tie")
		check(b.targets(enemy, {})[0] == b.units[0], "Deterministic tie")
		b.apply(assassin, assassin, {"type": "aggro", "duration": 1, "amount": 30}, "pull")
		check(b.targets(enemy, {}) == [assassin], "Temporary priority")
		check(b.targets(enemy, {"rule": "ratio"}) == [tank], "Override")
		b.advance(1.1)
		check(b.targets(enemy, {}) == [tank], "Expired boost")
		b.apply(enemy, tank, {"type": "status", "id": "untargetable"}, "hide")
		check(tank not in b.targets(enemy, {}), "Untargetable")
		tank.remove("", "untargetable")
		b.hurt(enemy, tank, 99999, "basic")
		check(tank not in b.targets(enemy, {}), "Defeated")


func totals():
	var b = Battle.new(Roster.PARTIES)
	var a = b.units[0]
	var ally = b.units[1]
	var enemy = b.units[3]
	b.apply(a, ally, {"type": "shield", "amount": 10}, "guard")
	b.hurt(enemy, ally, 23, "basic")
	check(ally.totals.received == 13 and enemy.totals.dealt == 13, "Net HP only")
	b.heal(ally, 40, a)
	check(a.totals.healed == 13 and a.totals.overheal == 27, "Effective healing")
	b.apply(a, ally, {"type": "shield", "amount": 99999}, "cap")
	check(a.totals.shielded == 10 + ally.shield_cap(), "Accepted capacity only")
	b.apply(a, enemy, Roster.BURN, "dot")
	b.advance(1.1)
	check(a.totals.dealt == 4, "Tick attributed")
	b.hurt(a, enemy, 99999, "basic")
	check(a.totals.dealt == 290, "Overkill excluded")
	check(b.summary().allies[0].healed == 13, "Allied summary")


func run():
	transactions()
	targeting()
	totals()
	var folder = "user://results-" + Schema.uid()
	DirAccess.make_dir_absolute(folder)
	var hub = preload("res://ui/hub.tscn").instantiate()
	hub.profile = Profile.new(folder)
	root.add_child(hub)
	var initial = hub.profile.snapshot()
	hub.open_heroes()
	var collection = hub.destination
	for id in initial.heroes:
		collection.roster_buttons[id].pressed.emit()
		var page = collection.page
		check(
			(
				page.id == id
				and page.identity.text == hub.profile.owned_copy(id).definition.name
				and id not in page.identity.text
			),
			"Identity"
		)
		for section in ["equipment", "skins"]:
			page.select(section)
			if section == "skins":
				check(
					not page.controls.visible and "unavailable" in page.upcoming.text, "Read only"
				)
			else:
				check(
					page.gear_view.visible and page.gear_view.slots.size() == 6,
					"Equipment controls"
				)
		page.back()
		await process_frame
	collection.back()
	hub.open_arena()
	var arena = hub.destination
	arena.set_process(false)
	arena._process(3.0)
	arena.open_dev()
	arena.developer.open_lab()
	check(
		(
			"Live targeting" in arena.developer.lab.output.text
			and "aggro →" in arena.developer.lab.output.text
		),
		"Live AGR"
	)
	arena.developer.close_lab()
	arena.developer.close()
	arena._process(100)
	arena._process(1.5)
	check(arena.results.outcome.text == "Defeat" and arena.cards[0].action.disabled, "Loss")
	var end = arena.battle.elapsed
	arena._process(5)
	check(arena.battle.elapsed == end, "Stopped")
	arena.results.retry_button.pressed.emit()
	check(
		(
			not arena.results
			and arena.battle.elapsed == 0
			and arena.battle.units[0].totals.received == 0
		),
		"Fresh retry"
	)
	for i in 500:
		arena._process(0.2)
		for card in arena.cards:
			if card.action and not card.action.disabled:
				card.action.pressed.emit()
		if arena.battle.winner != -1:
			break
	arena._process(2.0)
	check(arena.results.outcome.text == "Victory", "Win")
	arena.results.hub_button.pressed.emit()
	await process_frame
	check(not hub.destination and hub.home.visible, "Back")
	var final = hub.profile.snapshot()
	for record in [initial, final]:
		record.erase("playtime_ms")
	check(initial == final, "No rewards or temporary changes")
	hub.queue_free()
	await process_frame
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Outcomes checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))


func transactions():
	var path = "user://transactions-" + Schema.uid()
	DirAccess.make_dir_absolute(path)
	var p = Profile.new(path)
	p.grant_test_resources()
	var id = p.snapshot().party[0]
	var writer = Profile.new(path)
	writer.rename_player("External change")
	for track in ["level", "prestige", "catalyst"]:
		var before = p.snapshot()
		check(not p.upgrade(id, track, 1 if track == "prestige" else 8), "Stale write blocked")
		var after = p.snapshot()
		for field in ["heroes", "currencies", "inventory"]:
			check(before[field] == after[field], "No partial deductions " + field)
	check(Profile.new(path).snapshot().display_name == "External change", "Protect disk")
	p.reload()
	for hero in p.snapshot().heroes:
		for slot in Schema.SLOTS:
			check(p.upgrade(hero, slot, 32), "Complete " + slot)
			var skill = p.owned_copy(hero).resolve(slot)
			check(skill.level == 32 and skill.sources.size() == 5, "Four milestones")
		var skillset = p.owned_copy(hero)
		var b = Battle.new([[skillset], Roster.PARTIES[1]])
		for slot in ["catalyst", "climax"]:
			b.units[0].energy = 100
			b.cast(b.units[0], slot)
			check(b.units[0].energy < 100, "Playable " + slot)
	for name in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(name))
	DirAccess.remove_absolute(path)
