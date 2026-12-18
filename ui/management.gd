extends "res://ui/screen.gd"

signal return_requested
var profile
var back_button: Button
var column: VBoxContainer
var scroll: ScrollContainer
var heading: Label
var details: RichTextLabel
var empty: Label
var total: Label


func header(title: String):
	label(self, title, 32, 20, 30, Color.WHITE)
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
	menu.add_theme_stylebox_override("normal", box(Color("23334c")))
	menu.add_theme_stylebox_override("hover", box(Color("304461")))
	for entry in options:
		menu.add_item(str(entry))
	menu.item_selected.connect(callback)
	place(self, menu, rect)
	return menu


func collection(top: int, bottom: int):
	var height := bottom - top
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	place(self, scroll, Rect2(32, top, 382, height))
	column = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 8)
	scroll.add_child(column)
	empty = label(self, "", 36, top + 30, 17, MUTED)
	empty.hide()
	var card := panel(Rect2(430, top, 658, height))
	heading = label(card, "", 22, 16, 20, Color.WHITE)
	heading.clip_text = true
	heading.size = Vector2(615, 34)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.selection_enabled = true
	details.add_theme_font_size_override("normal_font_size", 16)
	details.add_theme_constant_override("line_separation", 5)
	details.add_theme_color_override("default_color", Color("dce6f4"))
	place(card, details, Rect2(22, 64, 620, height - 82))


func show_details(title: String, body: String):
	heading.text = title.replace("\n", " ")
	heading.tooltip_text = title
	details.text = body
	details.scroll_to_line(0)


func show_empty(message: String):
	empty.text = message
	empty.show()
	show_details("Nothing selected", "Choose a different filter or return to the hub.")


func row_card(height: int, callback: Callable) -> Button:
	var btn := button(column, "", Rect2(), callback)
	btn.custom_minimum_size = Vector2(0, height)
	btn.toggle_mode = true
	btn.add_theme_stylebox_override("normal", box(Color("19263b")))
	btn.add_theme_stylebox_override("hover", box(Color("263d59")))
	var active := box(Color("1c4056"))
	active.set_border_width_all(2)
	active.border_color = BLUE
	btn.add_theme_stylebox_override("pressed", active)
	btn.add_theme_stylebox_override("hover_pressed", active)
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
