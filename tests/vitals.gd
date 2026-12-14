extends SceneTree

const Arena = preload("res://ui/main.tscn")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var ui
var checks := 0
var failures := 0
var preview := false
var advance_button: Button


# Use the existing Healer in A3 without reading or writing a player's save.
func _initialize():
	run.call_deferred()


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func verify(hp: int, maximum: int, shield: int, label: String):
	var unit = ui.battle.units[0]
	var actor = ui.field.actors[unit]
	var card = ui.cards[0]
	var fraction := float(hp) / maximum
	check(unit.hp == hp and unit.stats.hp == maximum, label + " simulation")
	check(card.hp.text == "%d / %d" % [hp, maximum], label + " HP label")
	check(is_equal_approx(card[0].value, 100 * fraction), label + " HUD bar")
	check(is_equal_approx(actor.hp_width(), actor.BAR_WIDTH * fraction), label + " overhead HP")
	check(unit.shield() == shield and unit.shield_cap() == 3 * maximum, label + " shield")
	check(card.shield.text == "Shield %d" % shield, label + " tracker")
	check(("Shield %d" % shield) in ui.selectors[0].button.text, label + " selector")
	var width = actor.shield_width()
	check(
		width == 0 if shield == 0 else width > 0 and width <= actor.BAR_WIDTH,
		label + " bounded overlay"
	)
	ui.inspect(0)
	check(("Shield %d / %d" % [shield, maximum * 3]) in ui.details.text, label + " inspection")
	ui.close_inspector()


func show_step(text: String):
	if preview:
		advance_button.text = text + "   ·   Next"
		await advance_button.pressed


func run():
	preview = "--preview" in OS.get_cmdline_user_args()
	ui = Arena.instantiate()
	var folder := "user://vitals-test-" + Schema.uid()
	DirAccess.make_dir_absolute(folder)
	ui.profile = Profile.new(folder)
	var ids = ui.profile.snapshot().party
	ids[2] = "starter-demo_b1"
	check(ui.profile.set_party(ids), "Healer in A3")
	ui.profile.reload()
	root.add_child(ui)
	ui.set_process(false)
	if preview:
		var blocker = Control.new()
		root.add_child(blocker)
		blocker.size = Vector2(1120, 760)
		var cover = ColorRect.new()
		root.add_child(cover)
		cover.size = Vector2(1120, 76)
		cover.color = Color("102032")
		advance_button = Button.new()
		root.add_child(advance_button)
		advance_button.position = Vector2(10, 10)
		advance_button.size = Vector2(1100, 56)
	await process_frame
	verify(280, 280, 0, "Start")
	var b = ui.battle
	var a = b.units[0]
	var enemy = b.units[3]
	b.hurt(enemy, a, 35, "basic")
	verify(245, 280, 0, "Direct hit")
	await show_step("A1 took 35 damage. Both HP displays should read 245 of 280")
	b.units[2].energy = 40
	ui.use_skill(2)
	verify(280, 280, 0, "A3 Restore before contact")
	await show_step("A3 used Restore. A1 should be at full HP")
	ui._process(.31)
	verify(280, 280, 0, "After stale contact")
	b.apply(a, a, {"type": "stat", "stat": "hp", "amount": 720}, "large")
	verify(280, 1000, 0, "Max HP increase")
	b.heal(a, 900)
	b.apply(a, a, {"type": "shield", "amount": 1500}, "first")
	verify(1000, 1000, 1500, "Shield over full HP")
	await show_step("Full HP 1000. Shield 1500. Blue strip half full")
	b.apply(a, a, {"type": "shield", "amount": 2000}, "second")
	verify(1000, 1000, 3000, "Partial grant")
	check("second → A1  Shield +1500" in ui.history.get_parsed_text(), "Log accepted amount")
	b.apply(a, a, {"type": "shield", "amount": 50}, "third")
	check(a.effects.size() == 3, "No phantom shield")
	verify(1000, 1000, 3000, "Saturated")
	await show_step("Shield capped at 3000. Both strips full")
	b.hurt(enemy, a, 500, "basic")
	verify(1000, 1000, 2500, "Full absorption")
	check(a.effects[1].amount == 1000 and a.effects[2].amount == 1500, "Oldest layer first")
	check(ui.field.numbers.back().label.text == "Block 500", "Blue absorption feedback")
	b.heal(a, 100)
	verify(1000, 1000, 2500, "No refill")
	await show_step("Block 500. Shield 2500, HP still 1000")
	a.remove("0/0/large")
	verify(280, 280, 840, "Clamp on max decrease")
	check(a.effects.size() == 1 and a.effects[0].origin == "first", "Clamp newest first")
	await show_step("Max HP down to 280. Shield limited to 840")
	b.apply(a, a, {"type": "stat", "stat": "hp", "amount": 720}, "large")
	verify(280, 1000, 840, "Discarded excess stays gone")
	b.apply(a, a, {"type": "remove", "id": "shield"}, "cleanse")
	verify(280, 1000, 0, "Explicit removal")
	await show_step("Shield removed. A1 has 280 of 1000 HP")
	b.apply(a, a, {"type": "shield", "amount": 40, "duration": 0.2}, "timed")
	verify(280, 1000, 40, "Temporary shield")
	await show_step("Temporary shield 40. Advance past its expiration")
	ui._process(0.21)
	verify(280, 1000, 0, "Expired")
	await show_step("Temporary shield expired. Zero shield")
	ui.restart()
	verify(280, 280, 0, "Reset")
	for speed in [0.5, 1.0, 2.0, 4.0]:
		ui.restart()
		ui.set_rate(speed)
		b = ui.battle
		a = b.units[0]
		enemy = b.units[3]
		b.apply(enemy, a, {"type": "dot", "amount": 12, "interval": 0.2, "duration": 0.2}, "dot")
		b.apply(a, a, {"type": "hot", "amount": 12, "interval": 0.4, "duration": 0.4}, "hot")
		ui._process(0.21 / speed)
		verify(268, 280, 0, "DOT")
		ui._process(0.2 / speed)
		verify(280, 280, 0, "HOT")
		ui._process(0.1 / speed)
		verify(280, 280, 0, "Delayed DOT contact cannot undo healing")
		b.hurt(enemy, a, 190, "basic")
		b.resolve()
		verify(90, 280, 8, "Brace passive")
		b.hurt(enemy, a, 12, "basic")
		verify(86, 280, 0, "Overflow damage")
		b.apply(a, a, {"type": "shield", "amount": 800}, "same")
		b.apply(a, a, {"type": "shield", "amount": 900}, "same")
		verify(86, 280, 840, "Same source refresh")
		b.apply(a, a, {"type": "shield", "amount": 10, "stack": "ignore"}, "same")
		verify(86, 280, 840, "Ignore duplicate")
		b.heal(a, 50)
		verify(136, 280, 840, "Independent healing")
		b.apply(a, a, {"type": "stat", "stat": "hp", "amount": -180, "duration": 0.1}, "debuff")
		verify(100, 100, 300, "Clamp while debuffed")
		ui._process(.11 / speed)
		verify(100, 280, 300, "Debuff expiry")
	for filename in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(filename))
	DirAccess.remove_absolute(folder)
	print("Vitals checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
