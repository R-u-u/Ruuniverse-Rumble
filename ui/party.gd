extends "res://ui/hero_browser.gd"

var summary: Control
var toggle: Button
var draft: Array
var saved: Array
var slot_buttons := []
var remove_buttons := []
var status: Label
var save_button: Button
var discard: ConfirmationDialog


func _ready():
	header("Party")
	load_collection(85, 480)
	toggle = button(self, "Details", Rect2(937, 96, 136, 42), toggle_panel)
	heading.size.x = 473
	summary = Control.new()
	place(self, summary, Rect2(450, 150, 617, 312))
	details.hide()
	saved = formation
	draft = saved.duplicate()
	label(self, "FORMATION", 32, 500, 15, BLUE)
	label(self, "Select a hero, then choose a slot to place or swap them.", 175, 498, 16)
	var width := 1068.0 / draft.size()
	for i in draft.size():
		var x := 32 + width * i
		var slot := button(self, "", Rect2(x, 538, width - 12, 50), assign.bind(i))
		slot.clip_text = true
		slot_buttons.append(slot)
		remove_buttons.append(
			button(self, "Remove", Rect2(x, 594, width - 12, 34), clear_slot.bind(i), "Danger")
		)
	status = label(self, "", 32, 677, 16, MUTED)
	save_button = button(self, "Save formation", Rect2(852, 659, 235, 60), save)
	save_button.theme_type_variation = "Primary"
	discard = confirmation(
		"Discard unsaved formation?",
		"Your last saved formation will remain active.",
		"Discard",
		return_requested.emit
	)
	inspect_hero(draft[0])


func inspect_hero(id: String):
	super(id)
	for child in summary.get_children():
		child.free()
	var owned = profile.owned_copy(id)
	var unit = Fighter.new(owned, 0, 0)
	var hero = unit.hero
	mark(summary, Rect2(12, 3, 136, 136), "portraits", 0, B.RARITY[hero.rarity], hero.id)
	label(summary, "Level %d   ·   Prestige %d" % [owned.level, owned.prestige], 179, 7, 18, GOLD)
	for i in 3:
		var key = ["hp", "attack", "speed"][i]
		var x = 178 + i * 143
		var tile = inset(summary, Rect2(x, 52, 131, 77))
		centered(tile, Inspect.STAT_NAMES[key], Rect2(0, 6, 131, 24), 14, MUTED)
		centered(tile, Inspect.number(unit.stats[key]), Rect2(0, 30, 131, 35), 20, B.IVORY)
	var skills = RichTextLabel.new()
	skills.bbcode_enabled = true
	place(summary, skills, Rect2(14, 159, 594, 149))
	for key in ["catalyst", "climax"]:
		var skill = unit.skills[key]
		skills.text += (
			B.BLUE_TAG
			+ skill.title
			+ "[/color]    "
			+ key.capitalize()
			+ "   ·   %d energy\n" % skill.cost
			+ Inspect.resolved_text(skill)
			+ ("\n\n" if key == "catalyst" else "")
		)
	update_controls()


func toggle_panel():
	details.visible = not details.visible
	summary.visible = not details.visible
	toggle.text = "Summary" if details.visible else "Details"
	B.fade(summary if summary.visible else details, B.TAB)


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
	update_tags(draft)
	for i in draft.size():
		var key = draft[i]
		var title = "Empty" if key == "" else catalog[records[key].definition].name
		slot_buttons[i].text = "A%d    %s" % [i + 1, title]
		slot_buttons[i].disabled = not records[selected_id].unlocked
		slot_buttons[i].add_theme_color_override(
			"font_color", BLUE if key == selected_id else B.IVORY
		)
		remove_buttons[i].disabled = key == ""
	save_button.disabled = draft.has("") or draft == saved or profile.files.locked
	status.text = "Formation saved." if draft == saved else "Unsaved changes"
	if draft.has(""):
		status.text = "Fill every slot before saving."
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
	if discard.visible:
		return
	if draft == saved:
		return_requested.emit()
	else:
		discard.popup_centered()
