extends SceneTree

const Gear = preload("res://data/equipment.gd")
const Generator = preload("res://player/equipment_generator.gd")
const Profile = preload("res://player/profile.gd")
const Schema = preload("res://player/schema.gd")
var folder = "user://gear-" + Schema.uid()
var checks = 0
var failures = 0


func _initialize():
	run.call_deferred()


func check(ok: bool, message: String):
	checks += 1
	if not ok:
		failures += 1
		push_error(message)


func generation():
	var slots = {}
	var tiers = {}
	var ids = {}
	var expected = [[0, 1], [1, 1], [1, 2], [2, 3], [3, 4], [4, 5]]
	var gen = Generator.new(13)
	var replay = Generator.new(13)
	check(
		gen.generate("missing").is_empty() and gen.from_pool([]).is_empty(), "Reject bad requests"
	)
	for key in Gear.definitions:
		var d = Gear.definitions[key]
		check(
			Gear.valid_definition(d) and d.id == key and d.pool[0].is_read_only(),
			"Frozen definition"
		)
		slots[d.slot] = true
		tiers[d.rarity] = true
		var counts = {}
		for i in 32:
			var a = gen.generate(key)
			var b = replay.generate(key)
			check(a.id != b.id and not ids.has(a.id), "Fresh keys")
			ids[a.id] = true
			var item = a.record
			check(item.gear_rolls == b.record.gear_rolls, "Replay")
			check(Gear.valid_instance(a.id, item), "Configured rolls")
			check(item.effects.is_empty(), "No automatic effects")
			var n = item.gear_rolls.secondary.size()
			counts[n] = true
			check(n in expected[d.rarity - 1], "Rarity counts")
			var seen = []
			for line in item.gear_rolls.secondary:
				check(not line.stat in seen, "No repeated stat")
				seen.append(line.stat)
		check(
			counts.size() == expected[d.rarity - 1].back() - expected[d.rarity - 1].front() + 1,
			"Count endpoints"
		)
	check(slots.size() == 6 and tiers.size() == 6, "All slots and rarities")
	for i in 30:
		var pool = ["test-focus", "test-coat"]
		var a = gen.from_pool(pool)
		var b = replay.from_pool(pool)
		check(
			(
				a.record.item in pool
				and a.record.item == b.record.item
				and a.record.gear_rolls == b.record.gear_rolls
			),
			"Eligible pool"
		)
	var d = Gear.definitions["test-edge"].duplicate(true)
	d.pool = [d.pool[0]]
	d.count = [2, 2]
	check(not Gear.valid_definition(d), "Impossible unique draw")
	d.duplicates = true
	check(Gear.valid_definition(d), "Explicit repeat policy")


func malformed(p, id):
	for field in [
		"item",
		"level",
		"upgrade",
		"gear_version",
		"attributes",
		"gear_rolls",
		"source",
		"acquired_at",
		"effects",
		"metadata"
	]:
		var bad = p.duplicate(true)
		bad.inventory.unique[id][field] = -1
		check(not Schema.validate(bad), "Invalid " + field)
	for attr in ["primary", "secondary"]:
		for field in ["value", "mode", "stat"]:
			var bad = p.duplicate(true)
			bad.inventory.unique[id].gear_rolls[attr][0][field] = 999999
			check(not Schema.validate(bad), "Malformed " + field)
	var bad = p.duplicate(true)
	bad.inventory.unique[id].erase("gear_version")
	check(not Schema.validate(bad), "Missing version")
	bad = p.duplicate(true)
	bad.inventory.unique[id].gear_rolls.primary[0].value = NAN
	check(not Schema.validate(bad), "Nonfinite roll")
	bad = p.duplicate(true)
	var rolls = bad.inventory.unique[id].gear_rolls.secondary
	rolls[1] = rolls[0].duplicate()
	check(not Schema.validate(bad), "Duplicate roll")
	bad = p.duplicate(true)
	bad.inventory.unique[id].gear_rolls.secondary.clear()
	check(not Schema.validate(bad), "Missing rolls")
	bad = p.duplicate(true)
	bad.inventory.unique["bad"] = bad.inventory.unique[id]
	check(not Schema.validate(bad), "Invalid ID")
	bad = p.duplicate(true)
	bad.heroes[bad.party[0]].equipment.accessory = id
	check(Schema.validate(bad), "Valid assignment reference")
	bad.heroes[bad.party[1]].equipment.accessory = id
	check(not Schema.validate(bad), "Double assignment")
	bad = p.duplicate(true)
	bad.heroes[bad.party[0]].equipment.head = id
	check(not Schema.validate(bad), "Wrong slot")


func run():
	generation()
	DirAccess.make_dir_absolute(folder)
	var profile = Profile.new(folder)
	var old = profile.add_unique("legacy", 3, 2, {"attack": 5})
	check(profile.reload(), "Initial legacy reload")
	var before = profile.snapshot()
	var stale = Profile.new(folder)
	var hub = preload("res://ui/hub.tscn").instantiate()
	hub.profile = profile
	root.add_child(hub)
	hub.open_dev()
	for child in hub.developer.get_children():
		if child is Button and child.text == "Add test gear":
			child.pressed.emit()
	hub.developer.close()
	var p = profile.snapshot()
	check(
		p.inventory.unique.size() == 9 and p.inventory.unique[old] == before.inventory.unique[old],
		"Atomic grant with legacy data"
	)
	check(
		not stale.grant_equipment_samples() and stale.snapshot().inventory == before.inventory,
		"Stale write blocked"
	)
	check(
		p.heroes == before.heroes and p.currencies == before.currencies and p.party == before.party,
		"No unrelated changes"
	)
	var copies = profile.unique_ids("test-focus")
	check(
		(
			copies.size() == 2
			and (
				profile.unique_item(copies[0]).gear_rolls
				!= profile.unique_item(copies[1]).gear_rolls
			)
		),
		"Different rolls"
	)
	var id = profile.unique_ids("test-beacon")[0]
	malformed(p, id)
	for i in 2:
		hub.open_inventory()
		var inv = hub.destination
		for key in inv.entries:
			inv.inspect_item(key)
			if inv.entries[key].id != old:
				check(
					"Primary" in inv.details.text and "Secondary" in inv.details.text,
					"Inspect rolls"
				)
		inv.back()
		await process_frame
		check(
			profile.reload() and profile.snapshot().inventory == p.inventory,
			"Browsing and reload preserve rolls"
		)
	check(Profile.new(folder).snapshot().inventory == p.inventory, "Restart preserves rolls")
	hub.queue_free()
	await process_frame
	check(profile.save(), "Rotate valid backup")
	var broken = p.duplicate(true)
	broken.inventory.unique[id].item = "unknown"
	var file = FileAccess.open(profile.files.path, FileAccess.WRITE)
	file.store_string(JSON.stringify(broken))
	file.close()
	var recovered = Profile.new(folder)
	check(
		recovered.snapshot().inventory == p.inventory and "preserved" in recovered.message,
		"Backup recovered"
	)
	var archived = false
	for name in DirAccess.get_files_at(folder):
		if "preserved" in name:
			archived = "unknown" in FileAccess.get_file_as_string(folder.path_join(name))
		DirAccess.remove_absolute(folder.path_join(name))
	check(archived, "Invalid gear preserved")
	DirAccess.remove_absolute(folder)
	print("Equipment checks: ", checks, " failures: ", failures)
	quit(int(failures > 0))
