extends "res://ui/screen.gd"

signal return_requested

const Inspect = preload("res://ui/inspection.gd")
const Fighter = preload("res://combat/fighter.gd")

var profile
var draft: Array
var saved: Array
var records: Dictionary
var selected_id: String
var roster_buttons := {}
var slot_buttons := []
var remove_buttons := []
var heading: Label
var details: RichTextLabel
var status: Label
var save_button: Button
var back_button: Button
var discard: ConfirmationDialog


func _ready():
	var p: Dictionary = profile.snapshot()
	records = p.heroes
	saved = p.party
	draft = saved.duplicate()
	label(self, "Party Management", 32, 22, 30, Color.WHITE)
	back_button = button(self, "Back to hub", Rect2(920, 20, 168, 42), back)
	label(self, "OWNED HEROES", 32, 91, 15, BLUE)
	var scroll := ScrollContainer.new()
	place(self, scroll, Rect2(32, 126, 278, 332))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	for id in records:
		var btn := button(column, "", Rect2(0, 0, 252, 47), inspect_hero.bind(id))
		btn.custom_minimum_size = Vector2(252, 47)
		btn.toggle_mode = true
		btn.tooltip_text = id
		roster_buttons[id] = btn
	var card := panel(Rect2(316, 87, 772, 371))
	heading = label(card, "", 21, 16, 22, Color.WHITE)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 16)
	details.add_theme_constant_override("line_separation", 7)
	place(card, details, Rect2(22, 66, 730, 285))
	label(self, "FORMATION", 32, 483, 15, BLUE)
	label(self, "Select a hero above, then choose a slot to place or swap them.", 175, 481, 16)
	for i in draft.size():
		var x := 32 + 356 * i
		slot_buttons.append(button(self, "", Rect2(x, 526, 241, 67), assign.bind(i)))
		remove_buttons.append(
			button(self, "Remove", Rect2(x + 247, 526, 96, 67), clear_slot.bind(i))
		)
	status = label(self, "", 32, 650, 16, MUTED)
	save_button = button(self, "Save formation", Rect2(852, 632, 235, 60), save)
	save_button.add_theme_stylebox_override("normal", box(GOLD))
	save_button.add_theme_color_override("font_color", INK)
	discard = ConfirmationDialog.new()
	discard.title = "Discard unsaved formation?"
	discard.dialog_text = "Your last saved formation will remain active."
	discard.ok_button_text = "Discard"
	discard.confirmed.connect(return_requested.emit)
	add_child(discard)
	inspect_hero(draft[0])


func inspect_hero(id: String):
	selected_id = id
	var unit = Fighter.new(profile.owned_copy(id), 0, 0)
	heading.text = (
		"%s   ·   %d★   /   %s"
		% [unit.hero.name, unit.hero.rarity, Inspect.classification(unit.hero)]
	)
	details.text = Inspect.body(null, unit)
	details.scroll_to_line(0)
	update_controls()


func assign(index: int):
	if not records[selected_id].unlocked:
		return
	var old := draft.find(selected_id)
	if old >= 0:
		draft[old] = draft[index]
	draft[index] = selected_id
	update_controls()


func clear_slot(index: int):
	draft[index] = ""
	update_controls()


func update_controls():
	var catalog: Dictionary = profile.Schema.catalog()
	for id in roster_buttons:
		var btn: Button = roster_buttons[id]
		var hero = catalog[records[id].definition]
		var index := draft.find(id)
		var tag := "A%d" % (index + 1) if index >= 0 else "Reserve"
		if not records[id].unlocked:
			tag = "Locked"
		btn.text = "%s   ·   %s" % [hero.name, tag]
		btn.set_pressed_no_signal(selected_id == id)
	for i in draft.size():
		var key = draft[i]
		var title = "Empty" if key == "" else catalog[records[key].definition].name
		slot_buttons[i].text = "A%d    %s" % [i + 1, title]
		slot_buttons[i].disabled = not records[selected_id].unlocked
		remove_buttons[i].disabled = key == ""
	save_button.disabled = draft.has("") or draft == saved or profile.files.locked
	status.text = "Formation saved." if draft == saved else "Unsaved changes"
	if draft.has(""):
		status.text = "Fill all three slots before saving."
	if profile.files.locked:
		status.text = "Read-only profile. Check DEV · Profile in the hub."


func save():
	if save_button.disabled:
		return
	if profile.set_party(draft):
		saved = draft.duplicate()
		update_controls()
	else:
		status.text = profile.message


func back():
	if draft == saved:
		return_requested.emit()
	else:
		discard.popup_centered()


func _unhandled_key_input(event: InputEvent):
	if event.is_action_pressed("ui_cancel") and not discard.visible:
		back()
