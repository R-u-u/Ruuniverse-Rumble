extends SceneTree

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	if not ok:
		push_error(message)
		failures += 1

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var ui = preload("res://ui/main.tscn").instantiate()
	root.add_child(ui)
	ui.set_process(false)
	await process_frame
	for speed in [0.5,1.0,2.0,4.0]:
		ui.restart()
		ui.set_rate(speed)
		ui._process(2.15/speed)
		var field = ui.field
		var event = field.effects[0]
		check(is_equal_approx(event.at,100.0/48),"Event time")
		check(event.mode=="projectile" and event.actor.position==event.actor.home,"Ranged")
		check(not event.landed and is_equal_approx(event.victim.hp_width(), event.victim.BAR_WIDTH*282/290),"HP precedes contact")
		var point: Vector2 = event.fx.position
		ui.toggle_pause()
		ui._process(2)
		check(point == event.fx.position and field.clock==2.15,"Pause")
		ui.toggle_pause()
		ui._process(0.25/speed)
		check(event.landed and event.victim.unit.hp==282 and event.victim.state=="hit","Contact")
		ui._process(2.1/speed)
		ui.use_skill(1)
		check(field.effects.back().mode=="spell" and field.effects.back().actor.state=="cast","Cast")
		ui._process(1.0/speed)
		ui._process(120.0/speed)
		ui._process(1.3/speed)
		check(ui.battle.winner!=-1 and field.effects.is_empty(),"Drain effects")
		check(field.actors[ui.battle.units[(1-ui.battle.winner)*3]].state=="defeat","Defeat")
	var teams := Roster.PARTIES.duplicate(true)
	for side in teams:
		side.append(side[0].duplicate())
		side.append(side[1].duplicate())
		for stats in side:
			stats.speed = 40
	var sim := Battle.new(teams)
	var field = preload("res://arena/field.tscn").instantiate()
	root.add_child(field)
	field.bind(sim)
	for i in 5:
		var left = field.actors[sim.units[i]]
		var right = field.actors[sim.units[i+5]]
		check(left.home==field.slots[i] and left.home.x+right.home.x==1120,"Mirrored slots")
	sim.advance(2.6)
	field.render_at(sim.elapsed)
	var runner = field.actors[sim.units[0]]
	check(field.effects.size()==10 and runner.state=="advance","Concurrent attacks")
	field.render_at(2.76)
	check(runner.state=="basic" and runner.position!=runner.home,"Attack")
	field.render_at(2.95)
	check(runner.state=="return" and is_equal_approx(runner.hp_width(), runner.BAR_WIDTH*sim.units[0].hp_fraction()),"Concurrent damage")
	field.render_at(3.4)
	check(runner.state=="idle" and runner.position==runner.home,"Return")
	var heal = field.number(12,Vector2.ZERO)
	check(heal.text=="+12","Healing display")
	field.render_at(3.6)
	check(heal.position.y < 0,"Healing floats")
	print("Presentation failures: ",failures)
	quit(int(failures>0))
