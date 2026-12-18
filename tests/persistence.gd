extends SceneTree

const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
var checks := 0
var failures := 0
var directory := "user://test-" + Schema.uid()


func check(ok: bool, label: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(label)


func write(path: String, text: String):
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _initialize():
	run.call_deferred()


func run():
	DirAccess.make_dir_absolute(directory)
	var p = Profile.new(directory)
	var file = p.files.path
	var start = p.snapshot()
	check(
		FileAccess.file_exists(file) and start.schema == 2 and start.heroes.size() == 6,
		"First launch"
	)
	check(p.rename_player("Test 4") and not p.rename_player(" "), "Name")
	OS.delay_msec(12)
	check(p.save(), "Manual save")
	p = Profile.new(directory)
	var loaded = p.snapshot()
	check(
		(
			loaded.profile_id == start.profile_id
			and loaded.created_at == start.created_at
			and loaded.display_name == "Test 4"
			and loaded.playtime_ms >= 10
		),
		"Restart"
	)
	check(loaded.heroes == start.heroes, "Owned records")
	loaded.currencies.Drachma = 700
	check(p.balance("Drachma") == 0, "Independent snapshot")
	var ids = start.party
	check(
		(
			not p.set_party([])
			and not p.set_party([ids[0], ids[0], ids[1]])
			and not p.set_party(["missing", ids[1], ids[2]])
		),
		"Invalid formation"
	)
	var team = ["starter-demo_b1", ids[0], ids[1]]
	check(p.set_party(team), "Party")
	team.reverse()
	p = Profile.new(directory)
	check(
		(
			p.combat_party()[0].definition.name == "Healer"
			and p.combat_party()[1].instance_id == ids[0]
		),
		"Saved order"
	)
	for currency in Schema.MONEY:
		check(
			p.credit(currency, 30) and p.affordable(currency, 30) and p.debit(currency, 10),
			"Ledger"
		)
		for bad in [-1, 0, 1.5, "4", true, Schema.LIMIT]:
			check(not p.credit(currency, bad) and not p.debit(currency, bad), "Invalid amount")
		check(
			not p.debit(currency, 21) and Profile.new(directory).balance(currency) == 20,
			"Balance survived"
		)
	check(not p.credit("unknown", 1), "Unknown currency")
	check(
		(
			p.add_stack("sample", 4)
			and p.remove_stack("sample", 2)
			and not p.remove_stack("sample", 3)
		),
		"Stack"
	)
	var first = p.add_unique("test-item", 3, 2, {"atk": 1.25})
	var second = p.add_unique("test-item")
	p = Profile.new(directory)
	check(
		first != second and p.unique_ids().size() == 2 and p.count_stack("sample") == 2,
		"Separate copies"
	)
	var record = p.unique_item(first)
	check(
		record.level == 3 and record.upgrade == 2 and record.attributes.atk == 1.25,
		"Unique metadata"
	)
	record.attributes.clear()
	check(
		(
			p.unique_item(first).attributes.has("atk")
			and p.remove_unique(second)
			and not p.remove_unique(second)
		),
		"Unique removal"
	)
	check(Profile.new(directory).unique_ids() == [first], "Unique removal survives")
	var baseline = p.snapshot()
	var battle = Battle.new([p.combat_party(), Roster.PARTIES[1]])
	battle.advance(9.2)
	battle.cast(battle.units[1])
	check(
		battle.units[1].shield() == 10 and battle.units[0].hp == 290 and battle.units[1].hp < 280,
		"Temporary state"
	)
	battle.advance(20)
	check(
		p.save() and Profile.new(directory).snapshot().heroes == baseline.heroes, "Combat isolation"
	)
	await panel_test(p)
	recovery()
	migration()
	print("Persistence checks: ", checks, " failures: ", failures)
	for filename in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(filename))
	DirAccess.remove_absolute(directory)
	quit(int(failures > 0))


func panel_test(p):
	var ui = preload("res://ui/main.tscn").instantiate()
	ui.profile = p
	root.add_child(ui)
	ui.set_process(false)
	await process_frame
	check(ui.battle.units[0].hero.name == "Healer", "Saved party reached scene")
	ui.open_dev()
	var panel = ui.developer
	for node in panel.get_children():
		if node is Button and node.text in ["Add unique", "+ 1", "+ 10"]:
			node.pressed.emit()
	check(
		p.count_stack("sample") == 3 and p.unique_ids().size() == 2 and p.balance("Drachma") == 30,
		"Developer buttons"
	)
	check(panel.visible and ui.battle.paused, "Development pause")
	panel.slots[0].select(panel.keys.find("starter-demo_a3"))
	panel.save_party()
	panel.close()
	check(
		ui.battle.units[0].hero.name == "Mage" and ui.cards[0].nameplate.text.contains("Mage"),
		"Party HUD"
	)
	ui.open_dev()
	panel.ask_reset()
	panel.confirm.hide()
	check(p.balance("Drachma") == 30, "No reset without confirmation")
	panel.reset()
	check(p.balance("Drachma") == 0 and p.unique_ids().is_empty(), "Confirmed reset")
	ui.queue_free()
	await process_frame


func recovery():
	var p = Profile.new(directory)
	var path = p.files.path
	var backup = p.files.backup
	p.credit("Drachma", 20)
	p.credit("Drachma", 10)
	check(
		Schema.decode(FileAccess.get_file_as_string(backup)).data.currencies.Drachma == 20,
		"Previous valid backup"
	)
	write(path, "damaged")
	p = Profile.new(directory)
	check(p.balance("Drachma") == 20 and p.message.contains("Restored"), "Corrupt primary")
	var archived = false
	for file in DirAccess.get_files_at(directory):
		if (
			".preserved-" in file
			and FileAccess.get_file_as_string(directory.path_join(file)) == "damaged"
		):
			archived = true
	check(archived, "Exact original archived")
	DirAccess.remove_absolute(path)
	p = Profile.new(directory)
	check(p.balance("Drachma") == 20 and FileAccess.file_exists(path), "Missing primary")
	var future = '{"schema": 999}'
	write(path, future)
	check(not p.credit("Drachma", 1) and p.balance("Drachma") == 20, "Concurrent edit guard")
	p = Profile.new(directory)
	check(
		p.files.locked and not p.save() and FileAccess.get_file_as_string(path) == future,
		"Future version protected"
	)
	write(path, "broken")
	write(backup, "broken too")
	p = Profile.new(directory)
	check(
		p.files.locked and not p.save() and FileAccess.get_file_as_string(backup) == "broken too",
		"Both corrupt"
	)
	check(p.reset_confirmed(), "Explicit recovery reset")
	var old = FileAccess.get_file_as_string(path)
	DirAccess.make_dir_absolute(path + ".tmp")
	check(
		(
			not p.credit("Drachma", 7)
			and p.balance("Drachma") == 0
			and FileAccess.get_file_as_string(path) == old
		),
		"Staging failure rollback"
	)
	DirAccess.remove_absolute(path + ".tmp")
	for malformed in ["{}", '{"schema":null}', "[]", '{"schema":2,"profile_id":42}', "false"]:
		check(Schema.decode(malformed).has("error"), "Malformed")
	var raw = Schema.starter()
	raw.heroes[raw.party[0]].unlocked = false
	check(not Schema.validate(raw), "Locked hero")
	raw = Schema.starter()
	raw.currencies.Drachma = -1
	check(not Schema.validate(raw), "Negative ledger")


func migration():
	var legacy = Schema.starter()
	legacy.schema = 1
	legacy.erase("playtime_ms")
	legacy.playtime_seconds = 17
	var id = legacy.party[0]
	legacy.heroes[id].level = 8
	legacy.heroes[id].prestige = 3
	legacy.heroes[id].skin = "placeholder"
	legacy.heroes[id].ability_levels.climax = 2
	legacy.heroes["duplicate"] = legacy.heroes[id].duplicate(true)
	legacy.inventory.unique["gear"] = {"item": "test", "level": 1, "upgrade": 0, "attributes": {}}
	legacy.heroes[id].equipment["slot"] = "gear"
	var path = directory.path_join("profile.json")
	var text = JSON.stringify(legacy)
	write(path, text)
	var p = Profile.new(directory)
	check(
		p.snapshot().schema == 2 and p.playtime() >= 17000 and p.message.contains("Migrated"),
		"v1 upgrade"
	)
	check(FileAccess.get_file_as_string(p.files.backup) == text, "Original migration backup")
	check(
		p.snapshot().heroes == legacy.heroes and not p.remove_unique("gear"),
		"Preserve progression fields and references"
	)
	check(
		(
			p.snapshot().heroes.size() == 7
			and Profile.new(directory).snapshot().heroes == legacy.heroes
		),
		"Duplicate identity"
	)
