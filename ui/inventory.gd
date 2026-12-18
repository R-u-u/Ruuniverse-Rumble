extends "res://ui/management.gd"

const STACK = "Stackable items"
const UNIQUE = "Unique equipment"
var entries := {}
var rows := {}
var category: OptionButton
var selected_id := ""
var matches := []


func _ready():
	header("Inventory")
	var inv: Dictionary = profile.snapshot().inventory
	var categories := [STACK, UNIQUE]
	collection(158, 725)
	var catalog = profile.Economy.materials()
	for key in inv.stacks:
		entries["stack/" + key] = {
			"title": catalog.get(key, {}).get("name", key),
			"category": STACK,
			"kind": STACK,
			"quantity": inv.stacks[key]
		}
	for id in inv.unique:
		var item = inv.unique[id]
		var group := str(item.get("category", "")).strip_edges()
		if group.is_empty():
			group = UNIQUE
		if not group in categories:
			categories.append(group)
		var title := str(item.get("name", "")).strip_edges()
		entries["unique/" + id] = {
			"title": title if title else item.item,
			"category": group,
			"kind": UNIQUE,
			"id": id,
			"data": item
		}
	category = picker(Rect2(32, 82, 362, 44), ["All categories"] + categories, filter_rows)
	total = label(self, "", 430, 90, 16, MUTED)
	for key in entries:
		rows[key] = item_card(key, entries[key])
	filter_rows()


func item_card(key: String, record: Dictionary) -> Button:
	var btn := row_card(88, inspect_item.bind(key))
	var stack: bool = record.kind == STACK
	var info = (
		"Quantity %d" % record.quantity
		if stack
		else "Level %d   ·   %s" % [record.data.level, record.id.left(10)]
	)
	row_text(btn, record.title, Rect2(18, 6, 330, 25), 18, Color.WHITE)
	row_text(btn, record.category, Rect2(18, 33, 330, 22), 15, BLUE if stack else GOLD)
	row_text(btn, info, Rect2(18, 56, 330, 23), 15, MUTED)
	btn.tooltip_text = record.title + "\n" + info
	return btn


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
		selected_id = ""
		show_empty("Inventory is empty." if entries.is_empty() else "No items in this category.")
	else:
		inspect_item(matches.front())


func inspect_item(key: String):
	selected_id = key
	highlight(rows, key)
	var record = entries[key]
	var lines := PackedStringArray([record.kind])
	if record.title.length() > 32 or "\n" in record.title:
		lines.append(record.title)
	if record.kind == STACK:
		lines.append("Quantity    %d" % record.quantity)
	else:
		var item = record.data
		if record.category != record.kind:
			lines.append("Category    " + record.category)
		lines.append("Level    %d     ·     Upgrade    %d" % [item.level, item.upgrade])
		if item.get("description", "") is String and not item.get("description", "").is_empty():
			lines.append("\n" + item.description)
		lines.append("\nAttributes")
		if item.attributes.is_empty():
			lines.append("No recorded attributes")
		for stat in item.attributes:
			lines.append("%s    %s" % [stat, item.attributes[stat]])
		lines.append("\nItem    " + item.item)
		lines.append("Instance    " + record.id)
	details.bbcode_enabled = false
	show_details(record.title, "\n".join(lines))
