extends "res://ui/hero_browser.gd"

var order: OptionButton
var rarity: OptionButton
var level: OptionButton
var archetype: OptionButton
var matches := []


func _ready():
	header("Heroes")
	load_collection(165, 728)
	var stars := []
	var levels := []
	var classes := []
	for record in records.values():
		var hero = catalog[record.definition]
		if not hero.rarity in stars:
			stars.append(hero.rarity)
		if not record.level in levels:
			levels.append(record.level)
		if not hero.archetype in classes:
			classes.append(hero.archetype)
	stars.sort()
	levels.sort()
	classes.sort()
	order = picker(
		Rect2(32, 82, 240, 43),
		["Sort by name", "Rarity · high first", "Level · high first", "Archetype · A–Z"],
		filter_rows
	)
	rarity = picker(
		Rect2(283, 82, 155, 43),
		["All rarities"] + stars.map(func(v): return "%d stars" % v),
		filter_rows
	)
	level = picker(
		Rect2(449, 82, 155, 43),
		["All levels"] + levels.map(func(v): return "Level %d" % v),
		filter_rows
	)
	archetype = picker(Rect2(615, 82, 218, 43), ["All archetypes"] + classes, filter_rows)
	button(self, "Clear filters", Rect2(844, 82, 153, 43), reset_filters)
	total = label(self, "", 1009, 90, 15, MUTED)
	for i in stars.size():
		rarity.set_item_metadata(i + 1, stars[i])
	for i in levels.size():
		level.set_item_metadata(i + 1, levels[i])
	filter_rows()


func reset_filters():
	for menu in [rarity, level, archetype]:
		menu.select(0)
	filter_rows()


func earlier(left: String, right: String) -> bool:
	var a = catalog[records[left].definition]
	var b = catalog[records[right].definition]
	match order.selected:
		1:
			if a.rarity != b.rarity:
				return a.rarity > b.rarity
		2:
			if records[left].level != records[right].level:
				return records[left].level > records[right].level
		3:
			if a.archetype != b.archetype:
				return a.archetype < b.archetype
	return a.name < b.name if a.name != b.name else left < right


func filter_rows(_index := 0):
	matches.clear()
	for id in records:
		var record = records[id]
		var hero = catalog[record.definition]
		var include = (
			(not rarity.selected or hero.rarity == rarity.get_item_metadata(rarity.selected))
			and (not level.selected or record.level == level.get_item_metadata(level.selected))
			and (not archetype.selected or hero.archetype == archetype.text)
		)
		roster_buttons[id].visible = include
		if include:
			matches.append(id)
	matches.sort_custom(earlier)
	for i in matches.size():
		column.move_child(roster_buttons[matches[i]], i)
	total.text = "%d / %d" % [matches.size(), records.size()]
	scroll.scroll_vertical = 0
	empty.hide()
	if matches.is_empty():
		selected_id = ""
		show_empty("No heroes match these filters.")
	else:
		inspect_hero(matches.front())


var page


func choose_hero(id: String):
	inspect_hero(id)
	if page:
		page.free()
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_DISABLED
	page = preload("res://ui/hero_page.gd").new()
	place(self, page, Rect2(0, 0, 1120, 760))
	page.setup(profile, id)
	page.return_requested.connect(close_page)


func close_page():
	var old_scroll = scroll.scroll_vertical
	var focus_id = selected_id
	for child in get_children():
		child.process_mode = Node.PROCESS_MODE_INHERIT
	page.queue_free()
	page = null
	records = profile.snapshot().heroes
	var record = records[focus_id]
	progress_labels[focus_id].text = (
		"%s    Level %d    ·    Prestige %d"
		% [Inspect.rarity(catalog[record.definition]), record.level, record.prestige]
	)
	var levels = []
	var old_level = level.get_item_metadata(level.selected)
	for row in records.values():
		if row.level not in levels:
			levels.append(row.level)
	levels.sort()
	level.clear()
	level.add_item("All levels")
	for n in levels:
		level.add_item("Level %d" % n)
		level.set_item_metadata(level.item_count - 1, n)
		if old_level == n:
			level.select(level.item_count - 1)
	filter_rows()
	if focus_id in matches:
		inspect_hero(focus_id)
	scroll.set_deferred("scroll_vertical", old_scroll)


func _unhandled_key_input(event: InputEvent):
	if not page:
		super(event)
