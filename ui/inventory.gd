extends "res://ui/management.gd"

const Gear = preload("res://data/equipment.gd")
const Inspect = preload("res://ui/inspection.gd")
const STACK = "Stackable items"
const UNIQUE = "Unique equipment"
var entries := {}
var rows := {}
var category: OptionButton
var selected_id := ""
var matches := []
var preview_icon: Control


func _ready():
	header("Inventory")
	var inv: Dictionary = profile.snapshot().inventory
	var categories := [STACK, UNIQUE]
	collection(158, 725)
	details.position.y = 232
	details.size.y -= 168
	var catalog = profile.Economy.materials()
	for key in inv.stacks:
		entries["stack/" + key] = {
			"title": catalog.get(key, {}).get("name", key).trim_suffix(" (test)"),
			"category": STACK,
			"kind": STACK,
			"quantity": inv.stacks[key],
			"asset": key,
			"tier": catalog.get(key, {}).get("rarity", 0),
			"group": catalog.get(key, {}).get("category", STACK)
		}
	for id in inv.unique:
		var item = inv.unique[id]
		var definition = Gear.definitions[item.item] if item.has("gear_version") else {}
		var group := str(item.get("category", "")).strip_edges()
		if definition:
			group = Gear.SLOTS[definition.slot]
		if group.is_empty():
			group = UNIQUE
		if not group in categories:
			categories.append(group)
		var title := str(definition.get("name", item.get("name", ""))).strip_edges()
		entries["unique/" + id] = {
			"title": title if title else item.item,
			"category": group,
			"kind": UNIQUE,
			"id": id,
			"data": item,
			"tier": definition.get("rarity", item.get("rarity", 0)),
			"asset": definition.get("art", item.item)
		}
	category = picker(Rect2(32, 82, 362, 44), ["All categories"] + categories, filter_rows)
	total = label(self, "", 430, 90, 16, MUTED)
	for key in entries:
		rows[key] = item_card(key, entries[key])
	filter_rows()


func item_card(key: String, record: Dictionary) -> Button:
	var btn = row_card(76, inspect_item.bind(key))
	var stack: bool = record.kind == STACK
	var tier = tier_of(record)
	trim_card(btn, tier)
	var color = B.RARITY[tier] if tier else B.BRASS
	mark(btn, Rect2(12, 10, 56, 56), "materials" if stack else "items", 0, color, record.asset)
	var info = "× %d" % record.quantity if stack else "Level %d" % record.data.level
	row_text(btn, record.title, Rect2(80, 12, 274, 25), B.BODY, B.IVORY)
	row_text(btn, info, Rect2(80, 41, 154, 22), 15, MUTED)
	if tier:
		mark(btn, Rect2(235, 40, 116, 22), "stars", tier, color)
	btn.tooltip_text = record.title + "   " + info
	return btn


func tier_of(record) -> int:
	var tier = record.tier
	return int(tier) if (tier is int or tier is float) and tier >= 1 and tier <= 6 else 0


func filter_rows(_index := 0):
	matches.clear()
	for key in entries:
		var record = entries[key]
		var include = category.selected == 0 or category.text in [record.kind, record.category]
		rows[key].visible = include
		if include:
			matches.append(key)
	total.text = "%d of %d records" % [matches.size(), entries.size()]
	scroll.scroll_vertical = 0
	empty.hide()
	if matches.is_empty():
		if preview_icon:
			preview_icon.hide()
		selected_id = ""
		show_empty("Inventory is empty." if entries.is_empty() else "No items in this category.")
	else:
		inspect_item(matches.front())


func inspect_item(key: String):
	selected_id = key
	highlight(rows, key)
	var record = entries[key]
	if preview_icon:
		preview_icon.free()
	preview_icon = mark(
		heading.get_parent(),
		Rect2(245, 60, 160, 150),
		"materials" if record.kind == STACK else "items",
		0,
		B.RARITY[tier_of(record)] if tier_of(record) else B.BRASS,
		record.asset
	)
	var lines := PackedStringArray([record.get("group", record.kind)])
	var tier = tier_of(record)
	heading.add_theme_color_override("font_color", B.RARITY[tier] if tier else B.IVORY)
	if tier:
		lines.append("%d★   %s" % [tier, preload("res://data/balance.gd").RARITIES[tier][0]])
	if record.title.length() > 32 or "\n" in record.title:
		lines.append(record.title)
	if record.kind == STACK:
		lines.append("Quantity    %d" % record.quantity)
	else:
		var item = record.data
		if record.category != record.kind:
			lines.append("Category    " + record.category)
		lines.append("Level    %d     ·     Upgrade    %d" % [item.level, item.upgrade])
		if item.has("gear_version"):
			lines.append_array(gear_lines(item))
			details.bbcode_enabled = false
			show_details(record.title, "\n".join(lines))
			return
		if item.get("description", "") is String and not item.get("description", "").is_empty():
			lines.append("\n" + item.description)
		lines.append("\nAttributes")
		if item.attributes.is_empty():
			lines.append("No recorded attributes")
		for stat in item.attributes:
			lines.append("%s    %s" % [stat, item.attributes[stat]])
	details.bbcode_enabled = false
	show_details(record.title, "\n".join(lines))


func gear_lines(item: Dictionary) -> PackedStringArray:
	var definition = Gear.definitions[item.item]
	var lines = PackedStringArray([definition.description])
	for group in ["primary", "secondary"]:
		lines.append("\n" + group.capitalize())
		if item.gear_rolls[group].is_empty():
			lines.append("None")
		for roll in item.gear_rolls[group]:
			var stat = Inspect.LABELS[Gear.Balance.STATS.find(roll.stat)]
			var amount = String.num(roll.value, 4) + " flat"
			if roll.mode == "relative":
				amount = String.num(roll.value * 100, 2) + "% relative"
			if roll.mode == "points":
				amount = String.num(roll.value * 100, 2) + " percentage points"
			lines.append(stat + "   +" + amount)
	if not definition.effects.is_empty():
		lines.append("\nSpecial effect reserved · inactive")
	return lines
