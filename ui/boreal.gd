extends RefCounted

const BASE = preload("res://ui/boreal.tres")
const BLACKWOOD = Color("171411")
const HEARTWOOD = Color("29201C")
const WALNUT = Color("3C2D26")
const MIDNIGHT = Color("101C25")
const TARN = Color("172D35")
const CYAN = Color("24444A")
const ASH = Color("8D9895")
const BRASS = Color("AC8C5E")
const IVORY = Color("DCD8C9")
const MUTED = Color("b2b9b3")
const GOLD = Color("dabc89")
const BLUE = Color("9bcacb")
const GREEN = Color("92ceaa")
const RED = Color("ef9f8e")
const SHIELD = Color("73baff")
const RARITY = [
	ASH,
	Color("999999"),
	Color("79AC75"),
	Color("669CD2"),
	Color("A382D2"),
	Color("D8AD50"),
	Color("D76D68")
]
const SMALL = 14
const BODY = 16
const NAME_SIZE = 18
const SECTION = 24
const TITLE = 32
const GAP = 12
const INSET = 32
const MENU = 0.18
const TAB = 0.12
const HOVER = 0.10
const PRESS = 0.065
const END = 0.30
const PULSE = 0.38
static var BLUE_TAG = "[color=#" + BLUE.to_html(false) + "]"
static var GOLD_TAG = "[color=#" + GOLD.to_html(false) + "]"
static var GREEN_TAG = "[color=#" + GREEN.to_html(false) + "]"
static var themes = {}


static func box(color: Color, radius := 6, edge := Color.TRANSPARENT, width := 1) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	if edge.a:
		style.set_border_width_all(width)
		style.border_color = edge
	return style


static func family(cool: bool) -> Theme:
	if themes.has(cool):
		return themes[cool]
	var t: Theme = BASE.duplicate()
	var surface = TARN if cool else HEARTWOOD
	var raised = CYAN if cool else WALNUT
	var dark = MIDNIGHT if cool else BLACKWOOD
	var edge = raised.lerp(ASH, 0.32)
	t.set_stylebox("panel", "Panel", box(surface, 8, raised))
	t.set_stylebox("panel", "PanelContainer", box(surface, 8, raised))
	for kind in ["Button", "OptionButton", "Primary", "Danger", "Navigation", "Tab", "Card"]:
		if kind not in ["Button", "OptionButton"]:
			t.set_type_variation(kind, "Button")
		var fill = raised
		var rim = edge
		if kind == "Primary":
			fill = BRASS
			rim = GOLD
		elif kind == "Danger":
			rim = RED.darkened(0.4)
		elif kind in ["Navigation", "Card", "Tab"]:
			fill = surface
		var normal = box(fill, 6, rim)
		var hover = box(fill.lerp(IVORY, 0.1), 6, BRASS)
		var down = box(raised.lerp(BRASS, 0.16), 6, BRASS, 2)
		for key in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
			t.set_stylebox(
				key,
				kind,
				{
					"normal": normal,
					"hover": hover,
					"pressed": down,
					"hover_pressed": down,
					"focus": box(Color.TRANSPARENT, 6, IVORY, 2),
					"disabled": box(surface, 6, raised)
				}[key]
			)
		for key in [
			"font_color",
			"font_hover_color",
			"font_focus_color",
			"font_pressed_color",
			"font_hover_pressed_color",
			"font_disabled_color"
		]:
			var color = IVORY
			if kind == "Primary":
				color = BLACKWOOD
			if kind == "Danger":
				color = RED
			if "pressed" in key:
				color = GOLD
			if "disabled" in key:
				color = ASH
			t.set_color(key, kind, color)
	for kind in ["Label", "LineEdit", "PopupMenu", "TooltipLabel", "Window"]:
		t.set_color("font_color", kind, IVORY)
	t.set_color("default_color", "RichTextLabel", IVORY)
	t.set_stylebox("normal", "LineEdit", box(dark, 5, edge))
	t.set_stylebox("hover", "PopupMenu", box(raised))
	for kind in ["PopupMenu", "TooltipPanel", "AcceptDialog"]:
		var style = box(surface, 6, BRASS)
		style.set_content_margin_all(GAP)
		t.set_stylebox("panel", kind, style)
	t.set_stylebox("background", "ProgressBar", box(dark, 3))
	for key in ["Health", "Energy", "Initiative", "Level", "Shield"]:
		t.set_type_variation(key, "ProgressBar")
		t.set_stylebox(
			"fill",
			key,
			box(
				{
					"Health": GREEN,
					"Energy": GOLD,
					"Initiative": BLUE,
					"Level": BRASS,
					"Shield": SHIELD
				}[key],
				3
			)
		)
	themes[cool] = t
	return t


static func animate(node: Control, property: String, target, duration: float):
	var key = "motion_" + property
	if node.has_meta(key):
		node.get_meta(key).kill()
	var tween = node.create_tween().set_ignore_time_scale(true)
	node.set_meta(key, tween)
	tween.tween_property(node, property, target, duration).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_OUT
	)


static func fade(node: Control, seconds := MENU):
	node.modulate.a = 0.4
	animate(node, "modulate", Color.WHITE, seconds)


static func feedback(node: Control, color: Color):
	node.modulate = color
	animate(node, "modulate", Color.WHITE, PULSE)


static func interact(btn: Button):
	btn.mouse_entered.connect(
		func():
			if not btn.disabled:
				animate(btn, "modulate", Color.WHITE * 1.09, HOVER)
	)
	btn.mouse_exited.connect(func(): animate(btn, "modulate", Color.WHITE, HOVER))
	btn.button_down.connect(
		func():
			btn.pivot_offset = btn.size * 0.5
			animate(btn, "scale", Vector2.ONE * 0.975, PRESS)
	)
	btn.button_up.connect(func(): animate(btn, "scale", Vector2.ONE, PRESS))


static func texture(group: String, key: String) -> Texture2D:
	var path = "res://art/%s/%s.png" % [group, key.validate_filename()]
	return load(path) if ResourceLoader.exists(path) else null
