extends "res://ui/management.gd"

const Inspect = preload("res://ui/inspection.gd")
const Fighter = preload("res://combat/fighter.gd")
const Dummy = preload("res://arena/dummy.gd")

var records: Dictionary
var catalog: Dictionary
var selected_id := ""
var roster_buttons := {}
var tags := {}
var progress_labels := {}
var formation: Array


func load_collection(top: int, bottom: int):
	var p: Dictionary = profile.snapshot()
	records = p.heroes
	formation = p.party
	catalog = profile.Schema.catalog()
	collection(top, bottom)
	for id in records:
		var record = records[id]
		var hero = catalog[record.definition]
		var btn := row_card(94, choose_hero.bind(id))
		btn.tooltip_text = hero.name + " · " + id
		roster_buttons[id] = btn
		var portrait = Dummy.new()
		portrait.tint = hero.get("visual", {}).get("color", BLUE)
		portrait.position = Vector2(42, 78)
		portrait.scale = Vector2.ONE * 0.84
		btn.add_child(portrait)
		row_text(btn, hero.name, Rect2(82, 8, 166, 24), 18, Color.WHITE)
		tags[id] = row_text(btn, "", Rect2(249, 9, 100, 22), 14, GREEN)
		tags[id].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		progress_labels[id] = row_text(
			btn,
			(
				"%s    Level %d    ·    Prestige %d"
				% [Inspect.rarity(hero), record.level, record.prestige]
			),
			Rect2(82, 35, 268, 24),
			15,
			GOLD
		)
		row_text(btn, Inspect.classification(hero), Rect2(82, 60, 268, 24), 15, MUTED)
	update_tags(formation)


func update_tags(order: Array):
	for id in tags:
		var i := order.find(id)
		tags[id].text = "Active  A%d" % (i + 1) if i >= 0 else "Reserve"
		if not records[id].unlocked:
			tags[id].text = "Locked"
		tags[id].add_theme_color_override("font_color", GREEN if i >= 0 else MUTED)


func inspect_hero(id: String):
	selected_id = id
	var owned = profile.owned_copy(id)
	var unit = Fighter.new(owned, 0, 0)
	var hero = unit.hero
	var title = (
		"%s   ·   %s   /   %s" % [hero.name, Inspect.rarity(hero), Inspect.classification(hero)]
	)
	show_details(title, Inspect.owned_body(owned, unit))
	highlight(roster_buttons, id)


func choose_hero(id: String):
	inspect_hero(id)
