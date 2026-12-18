extends SceneTree

const Hub = preload("res://ui/hub.tscn")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var folder := "user://management-" + Schema.uid()
var failures := 0
var checks := 0


func _initialize():
	run.call_deferred()


func check(ok: bool, description: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(description)


func choose(menu: OptionButton, index: int):
	menu.select(index)
	menu.item_selected.emit(index)


func fixture():
	var p = Schema.starter()
	p.display_name = "Collection test"
	var starters = p.heroes.keys()
	for i in 120:
		var hero = p.heroes[starters[i % starters.size()]].duplicate(true)
		hero.level = i + 2
		p.heroes["copy-%03d" % i] = hero
		p.inventory.stacks["stack-%03d" % i] = i + 1
		p.inventory.unique["unit-%03d" % i] = {
			"item": "sample", "level": i + 1, "upgrade": 2, "attributes": {"attack": 4.5}
		}
	p.heroes["copy-000"].unlocked = false
	var first = p.heroes[p.party[0]]
	first.skin = "test-skin"
	first.prestige = 7
	first.equipment = {"test-slot": "unit-000"}
	first.ability_levels = {"catalyst": 2, "passive1": 3, "passive2": 4, "climax": 5}
	p.inventory.unique["unit-000"].merge(
		{"name": "Test record", "category": "Test group", "description": "Sample [text]"}
	)
	var file = FileAccess.open(folder.path_join("profile.json"), FileAccess.WRITE)
	file.store_string(JSON.stringify(p))
	file.close()
	return p


func last_card(view, card):
	await process_frame
	await process_frame
	view.scroll.ensure_control_visible(card)
	await process_frame
	check(view.scroll.scroll_vertical > 0, "Long list scrolls")
	check(
		view.scroll.get_global_rect().grow(1).encloses(card.get_global_rect()),
		"Last card reachable"
	)
	if view.details:
		check(
			view.scroll.get_global_rect().end.x < view.details.global_position.x,
			"Independent details"
		)
	else:
		check(view.column.columns == 6, "Six portraits per row")
	var visited = []
	for child in view.column.get_children():
		if child.visible:
			var rect = child.get_rect()
			check(
				not visited.any(func(other): return rect.intersects(other)), "Cards do not overlap"
			)
			visited.append(rect)
	card.pressed.emit()
	check(card.button_pressed, "Last card selectable")


func run():
	DirAccess.make_dir_absolute(folder)
	var hub = Hub.instantiate()
	hub.profile = Profile.new(folder)
	root.add_child(hub)
	hub.navigation.Inventory.pressed.emit()
	check(hub.destination.empty.visible and hub.destination.matches.is_empty(), "Empty inventory")
	hub.destination.back_button.pressed.emit()
	hub.queue_free()
	await process_frame
	var p = fixture()
	hub = Hub.instantiate()
	hub.profile = Profile.new(folder)
	root.add_child(hub)
	if "--preview" in OS.get_cmdline_user_args():
		auto_accept_quit = false
		await root.close_requested
	else:
		await exercise(hub, p)
	hub.queue_free()
	await process_frame
	for name in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(name))
	DirAccess.remove_absolute(folder)
	print("Management checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))


func exercise(hub, p):
	check(hub.navigation.keys() == ["Heroes", "Party", "Inventory", "Combat Arena"], "Four routes")
	var before = hub.profile.snapshot()
	hub.navigation.Heroes.pressed.emit()
	var h = hub.destination
	check(h.matches.size() == p.heroes.size(), "Every owned instance")
	await last_card(h, h.roster_buttons[h.matches.back()])
	h.page.back()
	for mode in 4:
		choose(h.order, mode)
		var previous
		for id in h.matches:
			var row = p.heroes[id]
			var hero = h.catalog[row.definition]
			var value = [hero.name, -hero.rarity, -row.level, hero.archetype][mode]
			check(previous == null or previous <= value, "Correct sort %d" % mode)
			previous = value
	choose(h.level, 2)
	check(h.matches == ["copy-000"], "Only level two")
	choose(h.rarity, 1)
	check(h.empty.visible and h.matches.is_empty(), "Empty results")
	h.reset_filters()
	choose(h.rarity, 1)
	choose(h.archetype, 1)
	check(not h.matches.is_empty(), "Combined filters")
	for key in h.matches:
		var hero = h.catalog[p.heroes[key].definition]
		check(
			hero.archetype == h.archetype.text and hero.rarity == h.rarity.get_item_metadata(1),
			"Matching cards"
		)
	h.reset_filters()
	var first = p.party[0]
	h.roster_buttons[first].pressed.emit()
	var title = h.page.identity.text
	var body = h.page.report.text
	for tab in ["skins", "equipment", "catalyst"]:
		h.page.select(tab)
		body += "\n" + (h.page.gear_view.info.text if tab == "equipment" else h.page.report.text)
	check("P7" in h.page.rank_label.text, "Legacy Prestige visible")
	check("unit-000" not in body, "Private gear reference")
	for phrase in [
		"P6",
		"test-skin",
		"test-slot",
		"Test record",
		"Lv. 2",
		"Lv. 3",
		"Lv. 4",
		"Lv. 5",
		"Basic",
		"HP",
		"SPD"
	]:
		check(phrase in body, phrase)
	h.page.back()
	h.back_button.pressed.emit()
	hub.navigation.Party.pressed.emit()
	var party = hub.destination
	check(title in party.heading.text and "Prestige 7" in party.details.text, "Same hero")
	for phrase in [
		"Test record",
		"test-slot",
		"test-skin",
		"Lv. 2",
		"Lv. 3",
		"Lv. 4",
		"Lv. 5",
		"Basic",
		"HP",
		"SPD"
	]:
		check(phrase in party.details.text, phrase)
	party.roster_buttons["copy-000"].pressed.emit()
	check(party.slot_buttons[0].disabled, "Locked selection")
	party.assign(0)
	check(party.draft == p.party, "Locked hero rejected")
	await last_card(party, party.column.get_child(-1))
	party.back_button.pressed.emit()
	hub.navigation.Inventory.pressed.emit()
	var inv = hub.destination
	check(inv.matches.size() == 240, "Separate inventory records")
	await last_card(inv, inv.rows[inv.matches.back()])
	choose(inv.category, 1)
	check(inv.matches.size() == 120 and "Quantity    1" in inv.details.text, "Stacks")
	choose(inv.category, 2)
	check(inv.matches.size() == 120 and inv.heading.text == "Test record", "Unique instances")
	for phrase in [
		"Sample [text]", "attack", "4.5", "Upgrade    2", "Unique equipment", "Test group"
	]:
		check(phrase in inv.details.text, phrase)
	inv.rows["unique/unit-001"].pressed.emit()
	check(
		inv.heading.text == "sample" and "Sample [text]" not in inv.details.text,
		"Identifier fallback"
	)
	choose(inv.category, 3)
	check(inv.matches == ["unique/unit-000"], "Custom category")
	inv.back_button.pressed.emit()
	check(hub.home.visible and not hub.destination, "Return to hub")
	var after = hub.profile.snapshot()
	var reopened = Profile.new(folder).snapshot()
	check(after.playtime_ms >= before.playtime_ms, "Session clock advances")
	for snapshot in [before, after, reopened]:
		snapshot.erase("playtime_ms")
	check(after == before and reopened == before, "Read-only browsing")
