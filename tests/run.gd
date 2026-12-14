extends SceneTree

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
var failures := 0

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error(description)

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var sim := Battle.new(Roster.PARTIES)
	var fast := sim.units[1]
	sim.cast(fast)
	sim.advance(2)
	check(fast.initiative == 96 and sim.units[3].hp == 290, "No early hits")
	sim.advance(0.1)
	check(sim.units[3].hp == 282 and fast.energy == 20, "First hit and defense")
	sim.advance(100)
	var small := Battle.new(Roster.PARTIES)
	for i in 2000:
		small.advance(0.05)
	check(is_equal_approx(small.elapsed,sim.elapsed), "Frame independence")
	for i in sim.units.size():
		check(sim.units[i].hp == small.units[i].hp, "Matching final HP")
	check(sim.winner == 1 and not sim.can_cast(fast), "Automatic defeat")
	print("Automatic winner ",sim.winner," at ",sim.elapsed)
	var ui = preload("res://ui/main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	await process_frame
	check(ui.cards.size() == 6 and ui.cards[1].action.disabled, "Initial UI")
	ui.rates[3].pressed.emit()
	ui._process(1.1)
	check(is_equal_approx(ui.battle.elapsed,4.4), "4x speed")
	ui.pause_button.pressed.emit()
	ui._process(5)
	check(is_equal_approx(ui.battle.elapsed,4.4) and ui.cards[1].action.disabled, "Pause")
	ui.pause_button.pressed.emit()
	check(not ui.cards[1].action.disabled, "Ready")
	var hp: int = ui.battle.units[3].hp
	ui.cards[1].action.pressed.emit()
	check(ui.battle.units[3].hp == hp-21 and ui.battle.units[1].energy == 0, "Pulse")
	for i in 500:
		ui._process(0.05)
		for card in ui.cards:
			if card.action and not card.action.disabled:
				card.action.pressed.emit()
	check(ui.battle.winner == 0 and "Victory" in ui.history.get_parsed_text(), "Manual victory")
	ui.restart()
	check(ui.battle.elapsed == 0 and ui.battle.rate == 1 and ui.battle.units[3].hp == 290, "Restart")
	print("Failures: ",failures)
	quit(int(failures > 0))
