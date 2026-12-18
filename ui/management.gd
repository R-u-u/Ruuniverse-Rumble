extends "res://ui/screen.gd"

signal return_requested
var profile
var back_button: Button
var column: Container
var scroll: ScrollContainer
var heading: Label
var details: RichTextLabel
var empty: Label
var total: Label


func is_cool() -> bool:
	return false


func header(title: String):
	label(self, title, B.INSET, 14, B.TITLE, B.IVORY).theme_type_variation = "Display"
	back_button = button(self, "Back to hub", Rect2(920, 20, 168, 42), back)


func back():
	return_requested.emit()


func _unhandled_key_input(event: InputEvent):
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()


func confirmation(
	title: String, description: String, accept: String, callback: Callable
) -> ConfirmationDialog:
	var dialog := ConfirmationDialog.new()
	dialog.theme = theme
	dialog.get_ok_button().theme_type_variation = "Danger"
	dialog.title = title
	dialog.dialog_text = description
	dialog.ok_button_text = accept
	dialog.confirmed.connect(callback)
	add_child(dialog)
	return dialog


func picker(rect: Rect2, options: Array, callback: Callable) -> OptionButton:
	var menu := OptionButton.new()
	menu.get_popup().max_size = Vector2i(0, 480)
	menu.fit_to_longest_item = false
	menu.clip_text = true
	B.interact(menu)
	for entry in options:
		menu.add_item(str(entry))
	menu.item_selected.connect(callback)
	place(self, menu, rect)
	return menu


func collection(top: int, bottom: int, grid := false):
	var height := bottom - top
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	place(self, scroll, Rect2(32, top, 1056 if grid else 382, height))
	column = GridContainer.new() if grid else VBoxContainer.new()
	if grid:
		column.columns = 6
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(column)
	empty = label(self, "", 36, top + 30, 17, MUTED)
	empty.hide()
	if grid:
		return
	var card := panel(Rect2(430, top, 658, height))
	heading = label(card, "", 22, 16, 20, B.IVORY)
	heading.clip_text = true
	heading.size = Vector2(615, 34)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.selection_enabled = true
	place(card, details, Rect2(22, 64, 620, height - 82))


func show_details(title: String, body: String):
	heading.text = title.replace("\n", " ")
	heading.tooltip_text = title
	details.text = body
	details.scroll_to_line(0)


func show_empty(message: String):
	empty.text = message
	empty.show()
	if details:
		show_details("Nothing selected", "Choose a different filter or return to the hub.")


func row_card(height: int, callback: Callable) -> Button:
	var btn := button(column, "", Rect2(), callback)
	btn.custom_minimum_size = Vector2(0, height)
	btn.toggle_mode = true
	btn.theme_type_variation = "Card"
	return btn


func row_text(btn: Button, title: String, rect: Rect2, px: int, color: Color) -> Label:
	var text := label(btn, title.replace("\n", " "), 0, 0, px, color)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.position = rect.position
	text.clip_text = true
	text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	text.size = rect.size
	return text


func highlight(rows: Dictionary, key: String):
	for id in rows:
		rows[id].set_pressed_no_signal(id == key)


func trim_card(btn: Button, tier: int):
	if tier < 1 or tier > 6:
		return
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var frame = theme.get_stylebox(state, "Card").duplicate()
		frame.border_color = B.RARITY[tier]
		frame.border_width_top = 3
		btn.add_theme_stylebox_override(state, frame)
