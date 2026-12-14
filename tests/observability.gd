extends SceneTree

const Roster = preload("res://data/roster.gd")
var checks := 0
var failures := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func run():
	var ui = preload("res://ui/main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	await process_frame
	for index in 6:
		var unit = ui.battle.units[index]
		check(Roster.ARCHETYPES.has(unit.hero.archetype), "Defined archetype")
		ui.selectors[index].button.pressed.emit()
		check(ui.battle.paused and unit.hero.archetype in ui.heading.text, "Inspection")
		for slot in ["catalyst", "climax", "passive1", "passive2"]:
			check(unit.skills[slot].title in ui.details.text, "Inspect " + slot)
	ui.close_inspector()
	check(not ui.battle.paused, "Restore running state")
	for rate in [0.5, 1.0, 2.0, 4.0]:
		ui.restart()
		ui.set_rate(rate)
		var tank = ui.battle.units[0]
		var healer = ui.battle.units[3]
		check(
			healer.energy == 10 and "B2 · Inspire → B1" in ui.history.get_parsed_text(),
			"Opening passives"
		)
		ui._process(9.1 / rate)
		ui.use_skill(0)
		check(
			tank.shield() == 10 and "Shield 10" in ui.selectors[0].button.text, "Shield application"
		)
		var previous = tank.hp
		ui._process(1.8 / rate)
		check(tank.hp == previous - 13 and tank.shield() == 0, "10 absorbed out of 23")
		check("broke" in ui.selectors[0].notice.text, "Break banner")
		ui._process(3.1 / rate)
		check(
			healer.has_status("hot") and "Recovery" in ui.selectors[3].passive.text,
			"Recovery passive"
		)
		ui._process(2.4 / rate)
		check(tank.shield() == 8 and tank.activations.has("passive1"), "Brace shield")
		check("Heal +6" in ui.selectors[3].notice.text, "Healing banner")
		ui.toggle_pause()
		ui.inspect(3)
		ui._process(2)
		check(
			"6 HP every 1s" in ui.details.text and "35%" in ui.details.text,
			"Regen source and condition"
		)
		ui.close_inspector()
		check(ui.battle.paused and is_equal_approx(ui.battle.elapsed, 16.4), "Restore pause")
		ui.toggle_pause()
		ui._process(1.6 / rate)
		var log_text = ui.history.get_parsed_text()
		check(log_text.count("B1 · Recovery → B1  +6 HP") == 4, "Four real healing ticks")
		check(
			"A1 · Guard break → A1  Shield absorbed 10 from B3 · broke" in log_text,
			"Break source and attacker"
		)
		check(not healer.has_status("hot"), "Regen expired")
	ui.restart()
	ui._process(4.2)
	ui.use_skill(1)
	check("Momentum" in ui.selectors[1].passive.text, "Conditional activation")
	ui.restart()
	ui._process(100)
	check(
		is_equal_approx(ui.battle.elapsed, 62.1621621621622) and ui.battle.winner == 1,
		"Same Build 3 outcome"
	)
	print("Observability checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
