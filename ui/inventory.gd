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
	var snapshot = profile.snapshot()
	var inv: Dictionary = snapshot.inventory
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
	var copies = Inspect.copy_names(inv.unique)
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
			"title": copies[id] if definition else (title if title else item.item),
			"owner": profile.GearActions.owner(snapshot, id),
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
	item_icon(btn, Rect2(12, 10, 56, 56), record)
	var info = "× %d" % record.quantity if stack else "Level %d" % record.data.level
	if not stack and record.data.has("gear_version"):
		info = (
			"Lv.%d · %s · %s"
			% [
				record.data.level,
				record.category,
				profile.owned_copy(record.owner).definition.name if record.owner else "Free"
			]
		)
	row_text(btn, record.title, Rect2(80, 12, 274, 25), B.BODY, B.IVORY)
	row_text(btn, info, Rect2(74, 41, 173, 22), 13, MUTED)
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
	total.text = "%d of %d items" % [matches.size(), entries.size()]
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
	preview_icon = item_icon(heading.get_parent(), Rect2(245, 60, 160, 150), record)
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
			var d = Gear.definitions[item.item]
			var owner = (
				"Worn by " + profile.owned_copy(record.owner).definition.name
				if record.owner
				else "Unequipped"
			)
			var text = (
				"[center]"
				+ B.GOLD_TAG
				+ (
					"%d★   %s    ·    Level %d / %d[/color]\n"
					% [d.rarity, record.category, item.level, d.levels.maximum]
				)
				+ owner
				+ "[/center]\n"
			)
			for line in Gear.Rules.attributes(d, item):
				text += (
					"\n"
					+ B.GREEN_TAG
					+ Inspect.bonus(line)
					+ "[/color]   ·   "
					+ line.group.capitalize()
				)
			if item.gear_rolls.secondary.is_empty():
				text += "\nSecondary · None"
			for t in Gear.Rules.traits(d, item):
				text += "\n\n" + B.BLUE_TAG + t.title + "[/color]   " + Inspect.trait_text(t)
			var gates = []
			for n in d.levels.milestones:
				if n <= item.level:
					gates.append(str(n))
			if gates:
				text += "\n\nMilestones reached    " + "   ·   ".join(gates)
			text += "\n\nEquip or upgrade from Heroes → Equipment."
			details.bbcode_enabled = true
			show_details(record.title, text)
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


func item_icon(parent, rect, record):
	var tier = tier_of(record)
	var color = B.RARITY[tier] if tier else B.BRASS
	if record.kind == UNIQUE and record.data.has("gear_version"):
		return insignia(parent, rect, Gear.definitions[record.data.item].slot, color, record.asset)
	return mark(
		parent, rect, "materials" if record.kind == STACK else "items", 0, color, record.asset
	)
