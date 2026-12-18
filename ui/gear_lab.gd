extends "res://ui/management.gd"

const Gear = preload("res://data/equipment.gd")
const Inspect = preload("res://ui/inspection.gd")
var definition: OptionButton
var slot: OptionButton
var tier: OptionButton
var roll_seed: SpinBox
var choice: OptionButton
var level: SpinBox
var output: RichTextLabel
var status: Label
var dirty = false
var owned = []
var host


func setup(store, arena):
	profile = store
	host = arena
	panel(Rect2(0, 0, 1120, 760))
	label(self, "DEV   /   Equipment lab", 32, 24, 24, GOLD)
	button(self, "Back to profile", Rect2(893, 18, 194, 44), back)
	definition = picker(
		Rect2(32, 102, 416, 42), ["Any definition"] + Gear.definitions.keys(), func(_i): pass
	)
	slot = picker(Rect2(32, 155, 200, 42), ["Any slot"] + Gear.SLOTS.values(), func(_i): pass)
	tier = picker(
		Rect2(240, 155, 208, 42), ["Any rarity", "1★", "2★", "3★", "4★", "5★", "6★"], func(_i): pass
	)
	label(self, "Seed", 32, 220)
	roll_seed = SpinBox.new()
	roll_seed.max_value = 2147483647
	roll_seed.value = Gear.SAMPLE_SEED
	place(self, roll_seed, Rect2(94, 210, 154, 42))
	button(self, "Generate", Rect2(258, 210, 190, 42), generate, "Primary")
	button(
		self,
		"Grant test resources",
		Rect2(32, 265, 416, 42),
		func(): finish(profile.grant_test_resources())
	)
	label(self, "Owned equipment", 32, 348, 18, BLUE)
	choice = picker(Rect2(32, 383, 416, 44), [], inspect_item)
	level = SpinBox.new()
	level.min_value = Gear.START_LEVEL
	place(self, level, Rect2(32, 441, 100, 42))
	button(self, "Set level", Rect2(144, 441, 136, 42), set_level)
	button(self, "Remove", Rect2(290, 441, 158, 42), remove, "Danger")
	label(self, "Only unequipped test items can be removed.", 32, 503)
	label(self, "Developer changes save immediately.", 32, 531)
	status = label(self, "", 32, 592, 16, GOLD)
	status.size = Vector2(416, 120)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	output = RichTextLabel.new()
	place(self, output, Rect2(488, 92, 600, 630))
	refresh()


func refresh(id := ""):
	choice.clear()
	owned.clear()
	for key in profile.unique_ids():
		var item = profile.unique_item(key)
		if not item.has("gear_version"):
			continue
		owned.append(key)
		choice.add_item(Inspect.gear_name(item) + " · " + key.left(8))
	if owned.is_empty():
		output.text = "Generate an item or use Add test gear."
		return
	choice.select(maxi(0, owned.find(id)))
	inspect_item(choice.selected)


func finish(ok, id := ""):
	dirty = dirty or ok
	status.text = profile.message
	refresh(id)


func generate():
	var pool = []
	for key in Gear.definitions:
		var d = Gear.definitions[key]
		if definition.selected and definition.text != key:
			continue
		if tier.selected and tier.selected != d.rarity:
			continue
		if slot.selected and slot.text != Gear.SLOTS[d.slot]:
			continue
		pool.append(key)
	var id = profile.grant_gear(pool, int(roll_seed.value))
	finish(id != "", id)


func remove():
	if owned.is_empty():
		return
	var id = owned[choice.selected]
	var d = Gear.definitions[profile.unique_item(id).item]
	if "test" not in d.tags or profile.GearActions.owner(profile.snapshot(), id):
		status.text = "Unequip the test item before removal."
		return
	finish(profile.remove_unique(id))


func set_level():
	if owned.is_empty():
		return
	var id = owned[choice.selected]
	finish(profile.dev_gear_level(id, int(level.value)), id)


func inspect_item(i):
	var id = owned[i]
	var item = profile.unique_item(id)
	level.max_value = Gear.definitions[item.item].levels.maximum
	level.value = item.level
	var owner = profile.GearActions.owner(profile.snapshot(), id)
	var lines = PackedStringArray(
		[id, item.item, "Owner · " + (owner if owner else "None"), "Original rolls"]
	)
	for group in item.gear_rolls.values():
		for roll in group:
			lines.append(Inspect.gear_line(roll))
	lines.append("\nCurrent values")
	lines.append_array(Inspect.gear_lines(item))
	if owner:
		lines.append("Equipped by " + profile.owned_copy(owner).definition.name)
	if host:
		for unit in host.battle.units:
			for t in unit.gear_traits:
				if t.source == id:
					lines.append(
						t.title + " active · " + str(unit.trait_active(t, host.battle.units))
					)
	output.text = "\n".join(lines)
