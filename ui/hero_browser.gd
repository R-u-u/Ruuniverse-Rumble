extends "res://ui/management.gd"

const Inspect = preload("res://ui/inspection.gd")
const Fighter = preload("res://combat/fighter.gd")

var records: Dictionary
var catalog: Dictionary
var selected_id := ""
var roster_buttons := {}
var tags := {}
var badges := {}
var progress_labels := {}
var formation: Array


func load_collection(top: int, bottom: int, grid := false):
	var p: Dictionary = profile.snapshot()
	records = p.heroes
	formation = p.party
	catalog = profile.Schema.catalog()
	collection(top, bottom, grid)
	for id in records:
		var record = records[id]
		var hero = catalog[record.definition]
		var btn := row_card(260 if grid else 100, choose_hero.bind(id))
		btn.tooltip_text = (
			hero.name + " · " + Inspect.classification(hero) + " · " + Inspect.rarity(hero)
		)
		roster_buttons[id] = btn
		trim_card(btn, hero.rarity)
		var color = B.RARITY[hero.rarity]
		btn.accessibility_name = hero.name
		if not record.unlocked:
			btn.tooltip_text += " · Locked"
		if grid:
			btn.custom_minimum_size.x = 162
			mark(btn, Rect2(18, 13, 126, 112), "portraits", 0, color, hero.id)
			mark(btn, Rect2(0, 127, 162, 18), "stars", hero.rarity, color)
			centered(btn, hero.name, Rect2(4, 148, 154, 27), B.NAME_SIZE, B.IVORY)
			centered(
				btn,
				hero.archetype if record.unlocked else hero.archetype + " · Locked",
				Rect2(4, 176, 154, 22),
				B.SMALL,
				MUTED
			)
			progress_labels[id] = centered(btn, "", Rect2(8, 201, 146, 22), 15, GOLD)
			badges[id] = mark(btn, Rect2(21, 228, 120, 20), "prestige")
		else:
			mark(btn, Rect2(10, 14, 68, 68), "portraits", 0, color, hero.id)
			row_text(btn, hero.name, Rect2(82, 9, 166, 24), B.NAME_SIZE, B.IVORY)
			tags[id] = row_text(btn, "", Rect2(249, 9, 100, 22), 14, GREEN)
			tags[id].horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row_text(btn, Inspect.classification(hero), Rect2(82, 36, 268, 24), 15, MUTED)
			progress_labels[id] = row_text(btn, "", Rect2(82, 64, 142, 23), B.SMALL, color)
			badges[id] = mark(btn, Rect2(225, 63, 120, 22), "prestige")
		update_progress(id)
	update_tags(formation)


func update_progress(id):
	var row = records[id]
	var prefix = Inspect.rarity(catalog[row.definition]) + "   " if id in tags else ""
	progress_labels[id].text = prefix + "Lv. %d    P%d" % [row.level, row.prestige]
	badges[id].amount = row.prestige
	badges[id].queue_redraw()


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
	heading.add_theme_color_override("font_color", B.RARITY[hero.rarity])
	show_details(title, Inspect.owned_body(owned, unit, profile))
	highlight(roster_buttons, id)


func choose_hero(id: String):
	inspect_hero(id)
