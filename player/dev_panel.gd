extends Control

signal dismissed(rebuild: bool)
var profile
var host
var lab
var changed := false
var identity: Label
var display: LineEdit
var status: Label
var raw: TextEdit
var slots := []
var wallet := {}
var stack: Label
var unique: OptionButton
var confirm: ConfirmationDialog
var initial_pause := false
var keys: Array
var warning: Label
const B = preload("res://ui/boreal.gd")
const GOLD = B.GOLD
const BLUE = B.BLUE


func place(node: Control, x: int, y: int, w: int, h: int):
	add_child(node)
	node.position = Vector2(x, y)
	node.size = Vector2(w, h)
	return node


func caption(text: String, x: int, y: int, width: int, color := B.IVORY) -> Label:
	var node := Label.new()
	node.text = text
	node.clip_text = true
	node.add_theme_color_override("font_color", color)
	return place(node, x, y, width, 26)


func action(text: String, x: int, y: int, w: int, callable: Callable) -> Button:
	var btn := Button.new()
	B.interact(btn)
	btn.text = text
	btn.pressed.connect(callable)
	return place(btn, x, y, w, 38)


func setup(owner_ui, store):
	host = owner_ui
	profile = store
	var bg := ColorRect.new()
	bg.color = B.MIDNIGHT
	place(bg, 0, 0, 1120, 760)
	caption("DEVELOPMENT ONLY    /    LOCAL PLAYER STATE", 32, 20, 780, GOLD)
	action("Progression lab", 507, 14, 188, open_lab)
	action("Test resources", 710, 14, 178, func(): apply(profile.grant_test_resources))
	action("Back to battle" if host else "Back to hub", 906, 14, 180, close)
	identity = caption("", 32, 62, 1054)
	display = place(LineEdit.new(), 32, 101, 280, 38)
	display.max_length = 36
	action("Update name", 324, 101, 156, func(): apply(profile.rename_player.bind(display.text)))
	caption("PARTY    /    Select three different heroes", 32, 157, 490, BLUE)
	for i in 3:
		caption("A%d" % (i + 1), 32, 198 + 44 * i, 40)
		slots.append(place(OptionButton.new(), 74, 192 + i * 44, 206, 38))
	action("Apply party", 294, 236, 186, save_party)
	caption("TEST BALANCES", 32, 333, 460, BLUE)
	for key in profile.Schema.MONEY:
		var y := 371 + wallet.size() * 44
		caption(key, 32, y, 157)
		wallet[key] = caption("", 190, y, 115, GOLD)
		action("− 10", 316, y - 5, 76, profile_change.bind("debit", key, 10))
		action("+ 10", 404, y - 5, 76, profile_change.bind("credit", key, 10))
	caption("TEST INVENTORY", 32, 548, 460, BLUE)
	stack = caption("", 32, 586, 265)
	action("− 1", 316, 581, 76, profile_change.bind("remove_stack", "sample", 1))
	action("+ 1", 404, 581, 76, profile_change.bind("add_stack", "sample", 1))
	unique = place(OptionButton.new(), 32, 628, 225, 38)
	action("Remove", 268, 628, 102, remove_item)
	action("Add unique", 378, 628, 115, func(): apply(profile.add_unique.bind("test-item")))
	caption("PROFILE SNAPSHOT    /    Owned heroes and items", 514, 105, 400, BLUE)
	action("Equipment lab", 908, 99, 178, open_gear)
	raw = place(TextEdit.new(), 514, 143, 574, 375)
	raw.editable = false
	raw.add_theme_color_override("font_readonly_color", Color("c6daed"))
	raw.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	raw.add_theme_font_size_override("font_size", 14)
	var file: LineEdit = place(LineEdit.new(), 514, 530, 574, 38)
	file.editable = false
	file.add_theme_color_override("font_uneditable_color", Color("c6daed"))
	file.text = ProjectSettings.globalize_path(profile.files.path)
	file.tooltip_text = file.text
	action("Open folder", 514, 580, 140, func(): OS.shell_open(file.text.get_base_dir()))
	action("Save", 665, 580, 95, func(): apply(profile.save))
	action("Reload", 772, 580, 109, reload_profile)
	action("Reset profile", 892, 580, 196, ask_reset)
	action("Add test gear", 514, 628, 155, func(): apply(profile.grant_equipment_samples))
	warning = caption("Test fixtures only. Edits save immediately.", 681, 633, 410)
	status = caption("", 32, 688, 1056, GOLD)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.size.y = 60
	confirm = ConfirmationDialog.new()
	confirm.title = "Reset this local test profile?"
	confirm.dialog_text = "Replace heroes, party, inventory, currency and playtime with starter data?\nExisting files will be archived."
	confirm.confirmed.connect(reset)
	add_child(confirm)
	hide()


func open():
	if host:
		host.close_inspector()
		initial_pause = host.battle.paused
		host.battle.paused = true
	changed = false
	refresh(true)
	show()


func close():
	if lab:
		close_lab()
		return
	if confirm.visible:
		return
	hide()
	if host:
		host.battle.paused = initial_pause
	dismissed.emit(changed)


func apply(operation: Callable):
	operation.call()
	refresh(false)


func profile_change(method: String, key: String, amount: int):
	apply(Callable(profile, method).bind(key, amount))


func save_party():
	var ids := []
	for slot in slots:
		ids.append(keys[slot.selected])
	if profile.set_party(ids):
		changed = true
		profile.message = "Party saved. Your next battle will use this formation."
	refresh(false)


func remove_item():
	if unique.selected >= 0:
		apply(profile.remove_unique.bind(unique.get_item_metadata(unique.selected)))


func reload_profile():
	if profile.reload():
		changed = true
		if profile.message.is_empty():
			profile.message = "Loaded saved profile."
	refresh(true)


func ask_reset():
	confirm.popup_centered()


func reset():
	if profile.reset_confirmed():
		changed = true
	refresh(true)


func refresh(rebuild: bool):
	var p: Dictionary = profile.snapshot()
	warning.text = (
		"Protected file. Showing unsaved data."
		if profile.files.locked
		else "Test fixtures only. Edits save immediately."
	)
	identity.text = (
		"%s   ·   Schema %d   ·   %s   ·   Created %s   ·   Played %ds"
		% [p.display_name, p.schema, p.profile_id, p.created_at, p.playtime_ms / 1000]
	)
	if rebuild:
		display.text = p.display_name
		var catalog: Dictionary = profile.Schema.catalog()
		keys = p.heroes.keys().filter(func(id): return p.heroes[id].unlocked)
		for i in slots.size():
			var slot = slots[i]
			slot.clear()
			for key in keys:
				slot.add_item(
					(
						catalog[p.heroes[key].definition].name
						+ "  ·  "
						+ key.trim_prefix("starter-demo_").left(8)
					)
				)
			slot.select(keys.find(p.party[i]))
	for key in wallet:
		wallet[key].text = str(profile.balance(key))
	stack.text = "Sample stack   × %d" % profile.count_stack("sample")
	unique.clear()
	for id in profile.unique_ids("test-item"):
		unique.add_item("Unique   " + id.left(12))
		unique.set_item_metadata(unique.item_count - 1, id)
	if unique.item_count == 0:
		unique.text = "No unique items"
	raw.text = JSON.stringify(p, "  ", true, true)
	status.text = ("READ-ONLY   " if profile.files.locked else "") + profile.message


func open_gear():
	if lab:
		return
	lab = preload("res://ui/gear_lab.gd").new()
	place(lab, 0, 0, 1120, 760)
	lab.setup(profile, host)
	lab.return_requested.connect(close_lab)


func open_lab():
	if lab:
		return
	lab = preload("res://ui/diagnostics.gd").new()
	place(lab, 0, 0, 1120, 760)
	lab.setup(profile, host)
	lab.return_requested.connect(close_lab)


func close_lab():
	changed = changed or lab.dirty
	lab.queue_free()
	lab = null
	refresh(true)
