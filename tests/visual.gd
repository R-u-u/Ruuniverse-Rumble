extends SceneTree

const B = preload("res://ui/boreal.gd")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var checks = 0
var failures = 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func run():
	var folder = "user://visual-" + Schema.uid()
	DirAccess.make_dir_absolute(folder)
	var hub = preload("res://ui/hub.tscn").instantiate()
	hub.profile = Profile.new(folder)
	root.add_child(hub)
	var id = hub.profile.snapshot().party[0]
	check(hub.theme == B.family(true), "World theme")
	check(hub.theme.default_font.get_font_name().contains("Inter"), "UI font")
	check(hub.theme.get_font("font", "Display").get_font_name().contains("Cinzel"), "Display font")
	for kind in ["Primary", "Danger", "Navigation", "Tab", "Card"]:
		for state in ["normal", "hover", "pressed", "focus", "disabled"]:
			check(hub.theme.has_stylebox(state, kind), kind + " " + state)
	hub.open_heroes()
	var heroes = hub.destination
	check(heroes.theme == B.family(false), "Management theme")
	heroes.choose_hero(id)
	var page = heroes.page
	check(page.buy.disabled and page.notice.text != "", "Shortage explained")
	check(page.summary.visible and not page.report.visible, "Summary opens first")
	page.detail_toggle.pressed.emit()
	check(page.report.visible and not page.summary.visible, "Full stat report opens")
	page.select("catalyst")
	for key in Schema.SLOTS:
		page.skill_tabs[key].pressed.emit()
		check(page.track == key and page.summary.visible, "Direct ability tab " + key)
	page.detail_toggle.pressed.emit()
	check(page.report.visible and page.skill_tabs.climax.visible, "Full ability report opens")
	page.back()
	heroes.back()
	hub.profile.grant_test_resources()
	hub.open_heroes()
	heroes = hub.destination
	heroes.order.select(2)
	heroes.filter_rows()
	heroes.choose_hero(id)
	page = heroes.page
	var tier = hub.profile.owned_copy(id).definition.rarity
	page.buy.pressed.emit()
	check(page.level_meter.value == 2, "Immediate saved level")
	for section in ["skins", "equipment", "catalyst", "level", "prestige"]:
		page.select(section)
		check(page.tabs[section].button_pressed, "Selected " + section)
	for i in 6:
		page.buy.pressed.emit()
		check(page.prestige_mark.amount == i + 1, "Prestige update")
	page.back()
	await process_frame
	check(heroes.badges[id].amount == 6 and "P6" in heroes.progress_labels[id].text, "Refreshed P6")
	check(heroes.matches.front() == id and heroes.order.selected == 2, "Preserved sorting")
	check(
		heroes.roster_buttons[id].get_theme_stylebox("normal").border_color == B.RARITY[tier],
		"Original rarity"
	)
	heroes.back()
	hub.open_inventory()
	var inv = hub.destination
	for i in range(1, 7):
		inv.inspect_item("stack/milestone-maker-%d" % i)
		check(inv.preview_icon.ink == B.RARITY[i] and ("%d★" % i) in inv.details.text, "Item tier")
	inv.back()
	hub.open_arena()
	var arena = hub.destination
	arena.set_process(false)
	check(not arena.history.is_visible_in_tree(), "Diagnostics initially hidden")
	for rate in [0.5, 4.0]:
		arena.set_rate(rate)
		arena._process(1.0 / rate)
		arena.refresh()
		for i in 3:
			check(
				is_equal_approx(
					arena.cards[i][2].value,
					100.0 * arena.battle.units[i].energy / arena.battle.ENERGY_CAP
				),
				"Energy binding"
			)
		arena.toggle_log()
		await create_timer(B.TAB + 0.09).timeout
		check(
			arena.history.is_visible_in_tree() and arena.log_panel.modulate.a == 1.0,
			"Log fade at playback speed"
		)
		arena.restart()
		check(not arena.log_panel.visible, "Restart hides diagnostics")
	arena._process(100)
	arena._process(2)
	arena.results.retry_button.pressed.emit()
	check(not arena.log_panel.visible and arena.battle.elapsed == 0, "Retry resets arena")
	hub.queue_free()
	await process_frame
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Visual checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
