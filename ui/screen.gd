extends Control
const B = preload("res://ui/boreal.gd")
const Mark = preload("res://ui/mark.gd")
const BLUE = B.BLUE
const RED = B.RED
const GOLD = B.GOLD
const MUTED = B.MUTED
const GREEN = B.GREEN
const INK = B.MIDNIGHT


func _enter_tree():
	theme = B.family(is_cool())
	B.fade(self, B.MENU)


func is_cool() -> bool:
	return true


func _draw():
	draw_rect(Rect2(Vector2.ZERO, size), B.MIDNIGHT if is_cool() else B.BLACKWOOD)
	var backdrop = B.texture("backgrounds", "world" if is_cool() else "management")
	if backdrop:
		draw_texture_rect(backdrop, Rect2(Vector2.ZERO, size), false)
	var texture = B.texture("textures", "world" if is_cool() else "management")
	if texture:
		draw_texture_rect(texture, Rect2(Vector2.ZERO, size), true)


func box(color: Color, radius := 6) -> StyleBoxFlat:
	return B.box(color, radius)


func place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func mark(
	parent: Control, rect: Rect2, kind: String, n := 0, color := B.BRASS, key := ""
) -> Control:
	var node = Mark.new(kind, n, color, key)
	place(parent, node, rect)
	return node


func panel(rect: Rect2) -> Panel:
	var node := Panel.new()
	place(self, node, rect)
	return node


func label(
	parent: Control, title: String, x: int, y: int, size_px := B.BODY, color := MUTED
) -> Label:
	var node := Label.new()
	node.text = title
	node.add_theme_font_size_override("font_size", size_px)
	node.add_theme_color_override("font_color", color)
	place(parent, node, Rect2(x, y, 0, 0))
	return node


func centered(
	parent: Control, title: String, rect: Rect2, px: int, color: Color, display := false
) -> Label:
	var node = label(parent, title, 0, 0, px, color)
	if display:
		node.theme_type_variation = "Display"
	node.mouse_filter = MOUSE_FILTER_IGNORE
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.clip_text = true
	node.position = rect.position
	node.size = rect.size
	return node


func button(
	parent: Control, title: String, rect: Rect2, callback: Callable, style := "Button"
) -> Button:
	var node := Button.new()
	node.text = title
	node.theme_type_variation = style
	node.pressed.connect(callback)
	B.interact(node)
	place(parent, node, rect)
	return node


func meter(parent: Control, rect: Rect2, kind: String) -> ProgressBar:
	var bar = ProgressBar.new()
	bar.theme_type_variation = kind
	bar.show_percentage = false
	bar.step = 0
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	place(parent, bar, rect)
	return bar


func currency_row(parent: Control, keys: Array, rect: Rect2) -> Dictionary:
	var fields := {}
	var width := rect.size.x / keys.size()
	for key in keys:
		var x := rect.position.x + width * fields.size()
		mark(
			parent, Rect2(x, rect.position.y + 6, 36, 36), "currencies", fields.size(), B.BRASS, key
		)
		label(parent, key, x + 44, rect.position.y, B.SMALL)
		var value = label(parent, "", x + 44, rect.position.y + 21, B.NAME_SIZE, B.IVORY)
		value.mouse_filter = Control.MOUSE_FILTER_STOP
		value.clip_text = true
		value.size.x = width - 48
		fields[key] = value
	return fields


func insignia(parent: Control, rect: Rect2, symbol: String, color: Color, key := "") -> Control:
	var icon = preload("res://ui/insignia.gd").new(symbol, color, key)
	place(parent, icon, rect)
	return icon


func inset(parent: Control, rect: Rect2, fill := B.BLACKWOOD, edge := B.WALNUT) -> Panel:
	var surface = Panel.new()
	surface.add_theme_stylebox_override("panel", B.box(fill, 9, edge))
	place(parent, surface, rect)
	return surface
