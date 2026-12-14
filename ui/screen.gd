extends Control

const BLUE = Color("66daff")
const RED = Color("ff9382")
const GOLD = Color("ffce73")
const MUTED = Color("aec0d8")
const GREEN = Color("64e3b2")
const INK = Color("102032")


func box(color: Color, radius := 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func panel(rect: Rect2) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", box(Color("19263b"), 14))
	place(self, node, rect)
	return node


func label(parent: Control, title: String, x: int, y: int, size_px := 16, color := MUTED) -> Label:
	var node := Label.new()
	node.text = title
	node.add_theme_font_size_override("font_size", size_px)
	node.add_theme_color_override("font_color", color)
	place(parent, node, Rect2(x, y, 0, 0))
	return node


func button(parent: Control, title: String, rect: Rect2, callback: Callable) -> Button:
	var node := Button.new()
	node.text = title
	node.pressed.connect(callback)
	node.add_theme_stylebox_override("normal", box(Color("304461")))
	node.add_theme_stylebox_override("hover", box(Color("425c80")))
	node.add_theme_stylebox_override("pressed", box(BLUE))
	node.add_theme_stylebox_override("disabled", box(Color("23334c")))
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	place(parent, node, rect)
	return node


func currency_row(parent: Control, keys: Array, rect: Rect2) -> Dictionary:
	var fields := {}
	var width := rect.size.x / keys.size()
	for key in keys:
		var x := rect.position.x + width * fields.size()
		label(parent, key, x, rect.position.y, 16)
		fields[key] = label(parent, "", x, rect.position.y + 26, 21, GOLD)
	return fields
