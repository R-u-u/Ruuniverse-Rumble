extends "res://ui/management.gd"

const Gear = preload("res://data/equipment.gd")
const Actions = preload("res://player/gear_actions.gd")
const Inspect = preload("res://ui/inspection.gd")
var hero_id: String
var slots = {}
var slot = "weapon"
var selected = ""
var choices: VBoxContainer
var copies = {}
var cards = []
var scroll_list: ScrollContainer
var focus_panel: Panel
var summary: RichTextLabel
var detail_button: Button
var expanded = false
var list_title: Label
var candidate_ids = []
var slot_labels = {}
var item_header: Label
var item_icon: Control
var sort: OptionButton
var attribute: OptionButton
var change: Button
var improve: Button
var remove: Button
var info: RichTextLabel
var notice: Label
var upgrade_controls: Control
var level: SpinBox
var price: Label
var buy: Button
var dialog: ConfirmationDialog
var icons = {}
var pending = {}
var p: Dictionary


func setup(store, id):
	profile = store
	hero_id = id
	panel(Rect2(0, 0, 790, 720))
	label(self, "Equipment", 18, 8, B.TITLE, B.IVORY).theme_type_variation = "Display"
	attribute = picker(Rect2(456, 12, 152, 38), ["All stats"] + Inspect.LABELS, func(_i): refresh())
	sort = picker(
		Rect2(618, 12, 154, 38),
		["By name", "Rarest first", "Highest level", "Free first"],
		func(_i): refresh()
	)
	for key in Gear.SLOTS:
		var n = slots.size()
		var btn = button(self, "", Rect2(16 + n * 128, 68, 117, 127), select_slot.bind(key), "Card")
		btn.toggle_mode = true
		btn.add_theme_font_size_override("font_size", B.SMALL)
		slots[key] = btn
		centered(btn, Gear.SLOTS[key], Rect2(0, 5, 117, 23), 14, B.IVORY)
		slot_labels[key] = centered(btn, "", Rect2(1, 95, 115, 24), 13, MUTED)
	list_title = label(self, "", 18, 216, 15, GOLD)
	scroll_list = ScrollContainer.new()
	scroll_list.follow_focus = true
	scroll_list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(self, scroll_list, Rect2(16, 251, 292, 335))
	choices = VBoxContainer.new()
	choices.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll_list.add_child(choices)
	focus_panel = inset(self, Rect2(320, 215, 453, 371))
	item_header = label(focus_panel, "", 82, 18, 20, B.IVORY)
	detail_button = button(self, "Details", Rect2(654, 229, 104, 38), toggle_details)
	summary = RichTextLabel.new()
	summary.bbcode_enabled = true
	summary.add_theme_constant_override("line_separation", 7)
	place(focus_panel, summary, Rect2(19, 77, 419, 276))
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	place(self, info, Rect2(22, 270, 740, 310))
	info.hide()
	change = button(self, "Equip", Rect2(522, 604, 250, 49), assign, "Primary")
	remove = button(self, "Unequip", Rect2(16, 604, 292, 49), func(): commit("", ""), "Danger")
	improve = button(self, "Upgrade", Rect2(320, 604, 190, 49), upgrade)
	notice = label(self, "", 18, 663, B.BODY, GOLD)
	notice.size = Vector2(750, 52)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialog = confirmation("Transfer equipment?", "", "Transfer", confirm_transfer)
	upgrade_controls = Control.new()
	place(self, upgrade_controls, Rect2(16, 520, 760, 135))
	level = SpinBox.new()
	level.rounded = true
	place(upgrade_controls, level, Rect2(0, 0, 90, 42))
	level.value_changed.connect(func(_n): preview())
	button(upgrade_controls, "+1", Rect2(98, 0, 55, 42), preset.bind("one"))
	button(upgrade_controls, "Milestone", Rect2(160, 0, 125, 42), preset.bind("gate"))
	button(upgrade_controls, "Max affordable", Rect2(292, 0, 155, 42), preset.bind("max"))
	buy = button(upgrade_controls, "Upgrade", Rect2(455, 0, 165, 42), purchase, "Primary")
	button(upgrade_controls, "Back", Rect2(628, 0, 125, 42), refresh)
	price = label(upgrade_controls, "", 0, 53, 15, MUTED)
	price.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	price.size = Vector2(748, 80)
	refresh()


func select_slot(key):
	slot = key
	selected = ""
	refresh()


func current():
	return p.heroes[hero_id].equipment.get(slot, "")


func title(id):
	if id == "":
		return "Empty"
	var item = p.inventory.unique[id]
	return copies.get(id, item.get("name", "Legacy item")) + "   Lv. " + str(item.level)


func owner_name(id):
	var owner = Actions.owner(p, id)
	return profile.owned_copy(owner).definition.name if owner else "Free"


func refresh():
	p = profile.snapshot()
	copies = Inspect.copy_names(p.inventory.unique)
	var record = p.heroes[hero_id]
	var hero = profile.owned_copy(hero_id).definition
	for key in slots:
		var btn = slots[key]
		btn.set_pressed_no_signal(slot == key)
		var item = p.inventory.unique.get(record.equipment.get(key, ""), {})
		if key in icons:
			icons[key].free()
		var d = Gear.definitions[item.item] if item.has("gear_version") else {}
		var color = B.RARITY[d.rarity] if d else B.ASH.darkened(0.24)
		icons[key] = insignia(btn, Rect2(27, 29, 64, 64), key, color, d.art if d else "")
		slot_labels[key].text = (
			"%d★   Lv. %d" % [d.rarity, item.level] if d else "Empty" if not item else "Legacy"
		)
		slot_labels[key].add_theme_color_override("font_color", color if d else MUTED)
		btn.tooltip_text = Gear.SLOTS[key] + " · " + title(record.equipment.get(key, ""))
		btn.accessibility_name = btn.tooltip_text
		btn.add_theme_stylebox_override("pressed", B.box(B.CYAN, 7, B.GOLD, 2))
		btn.add_theme_stylebox_override("hover_pressed", B.box(B.CYAN.lightened(.07), 7, B.GOLD, 2))
	for child in choices.get_children():
		child.free()
	cards.clear()
	var ids = []
	var ranks = {}
	for id in p.inventory.unique:
		var item = p.inventory.unique[id]
		if not item.has("gear_version"):
			continue
		var d = Gear.definitions[item.item]
		if d.slot != slot or not Gear.compatible(d, hero):
			continue
		if attribute.selected:
			var stat = Gear.Balance.STATS[attribute.selected - 1]
			if not Gear.Rules.attributes(d, item).any(func(line): return line.stat == stat):
				continue
		ids.append(id)
		ranks[id] = [d.name, -d.rarity, -item.level, int(Actions.owner(p, id) != "")][sort.selected]
	ids.sort_custom(func(a, b): return ranks[a] < ranks[b] if ranks[a] != ranks[b] else a < b)
	candidate_ids = ids
	list_title.text = Gear.SLOTS[slot].to_upper() + "  /  " + str(ids.size()) + " available"
	for id in ids:
		var item = p.inventory.unique[id]
		var d = Gear.definitions[item.item]
		var btn = button(choices, "", Rect2(), choose.bind(cards.size()), "Card")
		btn.custom_minimum_size = Vector2(0, 94)
		btn.toggle_mode = true
		btn.accessibility_name = title(id)
		var tint = B.RARITY[d.rarity]
		insignia(btn, Rect2(9, 18, 55, 55), slot, tint, d.art)
		row_text(btn, copies[id], Rect2(71, 9, 198, 24), 17, B.IVORY)
		row_text(
			btn,
			"%d★   Lv. %d   ·   %s" % [d.rarity, item.level, owner_name(id)],
			Rect2(71, 36, 199, 22),
			14,
			tint
		)
		row_text(
			btn, Inspect.bonus(Gear.Rules.attributes(d, item)[0]), Rect2(71, 61, 195, 21), 14, GREEN
		)
		cards.append(btn)
	if not ids.has(selected):
		selected = current() if ids.has(current()) else ids.front() if ids else ""
	choose(ids.find(selected))
	if selected:
		reveal_selection.call_deferred()


func choose(i):
	selected = candidate_ids[i] if i >= 0 else ""
	for j in cards.size():
		cards[j].set_pressed_no_signal(i == j)
	upgrade_controls.hide()
	detail_button.show()
	for node in [change, remove, improve]:
		node.show()
	info.position.y = 270
	info.size.y = 312
	notice.text = ""
	var equipped = current()
	var locked = profile.files.locked or not p.heroes[hero_id].unlocked
	remove.disabled = locked or not equipped
	improve.disabled = not selected
	change.disabled = locked or not selected or selected == equipped
	var owner = Actions.owner(p, selected)
	change.text = (
		"Equipped"
		if selected and selected == equipped
		else "Transfer" if owner and owner != hero_id else "Replace" if equipped else "Equip"
	)
	var lines = PackedStringArray(
		[B.GOLD_TAG + "Equipped   " + Inspect.literal(title(equipped)) + "[/color]"]
	)
	for key in p.heroes[hero_id].equipment:
		if key not in slots:
			lines.append(Inspect.literal(key + " · " + title(p.heroes[hero_id].equipment[key])))
	if selected:
		lines.append(
			(
				B.BLUE_TAG
				+ "Selected   "
				+ title(selected)
				+ "   ·   "
				+ owner_name(selected)
				+ "[/color]"
			)
		)
		lines.append_array(Inspect.gear_lines(p.inventory.unique[selected]))
	else:
		lines.append("No compatible equipment in your inventory.")
	if selected or equipped:
		var candidate = "" if selected == equipped else selected
		var q = Actions.assignment(p, hero_id, slot, candidate)
		if not q.error:
			lines.append(
				(
					"\n"
					+ B.GOLD_TAG
					+ ("Unequip" if not candidate else "Equip")
					+ "   ·   Current → projected   /   Change[/color]"
				)
			)
			for stat in Gear.Balance.STATS:
				var a = q.before.rows[stat]
				var b = q.after.rows[stat]
				var delta = b.permanent - a.permanent
				var color = (
					B.GREEN_TAG
					if delta > 0
					else "[color=#" + RED.to_html(false) + "]" if delta < 0 else B.BLUE_TAG
				)
				var cap = ""
				if b.cap.policy != "none":
					cap = "   ·   %s cap %.2f" % [b.cap.policy, b.cap.ceiling]
					if b.cap.has("threshold"):
						cap += " from %.2f" % b.cap.threshold
					if b.uncapped_permanent != b.permanent:
						cap += "  (raw %.3f)" % b.uncapped_permanent
				lines.append(
					(
						"%s   %.4f → %.4f   %s%+.4f[/color]%s"
						% [
							Inspect.LABELS[Gear.Balance.STATS.find(stat)],
							a.permanent,
							b.permanent,
							color,
							delta,
							cap
						]
					)
				)
	if equipped and selected != equipped and p.inventory.unique[equipped].has("gear_version"):
		lines.append("\nCurrent item")
		lines.append_array(Inspect.gear_lines(p.inventory.unique[equipped]))
	info.text = "\n".join(lines)
	info.scroll_to_line(0)
	focus_item(equipped)
	set_details(false)


func focus_item(equipped):
	if item_icon:
		item_icon.free()
	var item = p.inventory.unique.get(selected, {})
	var d = Gear.definitions[item.item] if item else {}
	item_header.text = copies.get(selected, "No matching item")
	item_icon = insignia(
		focus_panel,
		Rect2(14, 8, 56, 56),
		slot,
		B.RARITY[d.rarity] if d else B.ASH,
		d.art if d else ""
	)
	var lines = PackedStringArray()
	if not selected:
		lines.append(
			(
				"Try another slot or clear the stat filter."
				if attribute.selected
				else "You don’t own an item for this slot yet."
			)
		)
	else:
		if equipped == selected:
			lines.append(B.GOLD_TAG + "Equipped by " + owner_name(selected) + "[/color]")
			for line in Gear.Rules.attributes(d, item):
				lines.append(B.GREEN_TAG + Inspect.bonus(line) + "[/color]")
		else:
			var q = Actions.assignment(p, hero_id, slot, selected)
			lines.append(
				(
					B.GOLD_TAG
					+ (
						"Replacing " + Inspect.literal(title(equipped))
						if equipped
						else "If equipped"
					)
					+ "[/color]"
				)
			)
			if q.error:
				lines.append(q.error)
			else:
				for key in Gear.Balance.STATS:
					var a = q.before.rows[key].permanent
					var b = q.after.rows[key].permanent
					if a == b:
						continue
					var tint = GREEN if b > a else RED
					lines.append(
						(
							"[color=#%s]%s %s[/color]    %s  →  %s"
							% [
								tint.to_html(false),
								"↑" if b > a else "↓",
								Inspect.STAT_NAMES[key],
								Inspect.display_stat(key, a),
								Inspect.display_stat(key, b)
							]
						)
					)
				if lines.size() == 1:
					lines.append("No permanent stat changes.")
		for t in Gear.Rules.traits(d, item):
			lines.append("\n" + B.BLUE_TAG + t.title + "[/color]\n" + Inspect.trait_text(t))
	summary.text = "\n".join(lines)
	summary.scroll_to_line(0)
	B.fade(focus_panel, B.TAB)


func toggle_details():
	set_details(not expanded)


func set_details(open):
	expanded = open
	detail_button.text = "Back" if open else "Details"
	info.visible = open
	scroll_list.visible = not open
	focus_panel.visible = not open
	list_title.text = (
		"Full comparison" if open else Gear.SLOTS[slot] + " choices   ·   " + str(cards.size())
	)
	if open:
		info.scroll_to_line(0)


func assign():
	var owner = Actions.owner(p, selected)
	if owner and owner != hero_id:
		pending = {"owner": owner, "id": selected, "slot": slot}
		dialog.dialog_text = (
			"Move %s from %s to %s?\nCurrent slot: %s. Replaced gear returns to inventory."
			% [
				title(selected),
				owner_name(selected),
				profile.owned_copy(hero_id).definition.name,
				title(current())
			]
		)
		dialog.popup_centered()
	else:
		commit(selected, "")


func confirm_transfer():
	if pending and pending.slot == slot and pending.id == selected:
		commit(pending.id, pending.owner)
	pending = {}


func commit(id, owner):
	profile.assign_gear(hero_id, slot, id, owner)
	refresh()
	notice.text = profile.message


func next_gate(item):
	var levels = Gear.definitions[item.item].levels
	for n in levels.milestones:
		if n > item.level:
			return n
	return levels.maximum


func upgrade():
	var item = p.inventory.unique[selected]
	for node in [change, remove, improve]:
		node.hide()
	upgrade_controls.show()
	set_details(true)
	detail_button.hide()
	list_title.text = "Upgrade preview"
	info.position.y = 253
	info.size.y = 249
	level.set_block_signals(true)
	level.min_value = Gear.START_LEVEL
	level.max_value = Gear.definitions[item.item].levels.maximum
	level.min_value = minf(level.max_value, item.level + 1)
	level.value = level.min_value
	level.set_block_signals(false)
	preview()
	info.scroll_to_line(0)


func preset(mode):
	var item = p.inventory.unique[selected]
	level.value = (
		next_gate(item)
		if mode == "gate"
		else Actions.affordable(p, selected) if mode == "max" else item.level + 1
	)
	preview()


func preview():
	var item = p.inventory.unique[selected]
	var d = Gear.definitions[item.item]
	var q = Actions.quote(p, selected, int(level.value))
	var maximum = item.level == d.levels.maximum
	buy.disabled = maximum or profile.files.locked or q.error != ""
	buy.text = "Upgrade to %d" % level.value
	notice.text = (
		"Maximum level reached"
		if maximum
		else "Read-only profile" if profile.files.locked else q.error
	)
	var lines = PackedStringArray(
		[
			(
				B.GOLD_TAG
				+ (
					"%d★   %s    /    Lv. %d max[/color]"
					% [d.rarity, title(selected), d.levels.maximum]
				)
			)
		]
	)
	var gate = next_gate(item)
	var projected = q.get("projected", item)
	var before = Gear.Rules.attributes(d, item)
	var after = Gear.Rules.attributes(d, projected)
	for i in after.size():
		var line = after[i]
		var old = before[i] if i < before.size() else {}
		var prior = Inspect.bonus(old).get_slice(" ", 0) if old else "New"
		var value = Inspect.bonus(line).get_slice(" ", 0)
		var unit = "  percentage points" if line.mode == "points" else ""
		lines.append(
			(
				Inspect.STAT_NAMES[line.stat]
				+ "     "
				+ prior
				+ ("  →  " + B.GREEN_TAG + value + "[/color]" if prior != value else "")
				+ unit
			)
		)
	var traits = Gear.Rules.traits(d, item)
	var future = Gear.Rules.traits(d, projected)
	for i in future.size():
		var text = Inspect.trait_text(future[i])
		if i >= traits.size() or Inspect.trait_text(traits[i]) != text:
			lines.append(B.BLUE_TAG + future[i].title + "[/color]   " + text)
	info.text = "\n".join(lines)
	price.text = ""
	if maximum:
		return
	price.text = "Drachma %d (own %d)" % [q.cost, p.currencies.Drachma]
	for key in q.items:
		price.text += (
			"   ·   %s %d (own %d)"
			% [profile.Economy.item_name(key), q.items[key], p.inventory.stacks.get(key, 0)]
		)
	price.text += (
		"\nNext milestone   Lv. %d   ·   Seals required  %d" % [gate, Gear.Rules.GATES[gate]]
	)


func purchase():
	if profile.upgrade_gear(selected, int(level.value)):
		refresh()
		upgrade()
		B.feedback(info, GOLD)
	else:
		notice.text = profile.message


func reveal_selection():
	var i = candidate_ids.find(selected)
	if i >= 0 and scroll_list.is_visible_in_tree():
		scroll_list.ensure_control_visible(cards[i])
