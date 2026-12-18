extends "res://ui/management.gd"

const Gear = preload("res://data/equipment.gd")
const Actions = preload("res://player/gear_actions.gd")
const Inspect = preload("res://ui/inspection.gd")
var hero_id: String
var slots = {}
var slot = "weapon"
var selected = ""
var choices: OptionButton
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
	attribute = picker(
		Rect2(537, 10, 234, 40), ["All attributes"] + Inspect.LABELS, func(_i): refresh()
	)
	for key in Gear.SLOTS:
		var n = slots.size()
		var btn = button(
			self,
			"",
			Rect2(16 + n % 3 * 255, 63 + floori(n / 3.0) * 67, 245, 59),
			select_slot.bind(key),
			"Card"
		)
		btn.toggle_mode = true
		btn.add_theme_font_size_override("font_size", B.SMALL)
		slots[key] = btn
	choices = picker(Rect2(16, 205, 556, 42), [], choose)
	sort = picker(
		Rect2(582, 205, 189, 42), ["Name", "Rarity ↓", "Level ↓", "Free first"], func(_i): refresh()
	)
	info = RichTextLabel.new()
	info.bbcode_enabled = true
	place(self, info, Rect2(19, 260, 752, 312))
	change = button(self, "Equip", Rect2(16, 586, 242, 47), assign, "Primary")
	remove = button(self, "Unequip", Rect2(268, 586, 242, 47), func(): commit("", ""), "Danger")
	improve = button(self, "Upgrade item", Rect2(520, 586, 250, 47), upgrade)
	notice = label(self, "", 18, 653, B.BODY, GOLD)
	notice.size = Vector2(750, 58)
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
	return Inspect.gear_name(item) + " · " + id.left(6)


func owner_name(id):
	var owner = Actions.owner(p, id)
	return profile.owned_copy(owner).definition.name if owner else "Free"


func refresh():
	p = profile.snapshot()
	var record = p.heroes[hero_id]
	var hero = profile.owned_copy(hero_id).definition
	for key in slots:
		var btn = slots[key]
		btn.set_pressed_no_signal(slot == key)
		var item = p.inventory.unique.get(record.equipment.get(key, ""), {})
		btn.text = Gear.SLOTS[key] + "\n" + (Inspect.gear_name(item) if item else "Empty")
		if key in icons:
			icons[key].free()
		if item.has("gear_version"):
			var d = Gear.definitions[item.item]
			btn.text += "  %d★" % d.rarity
			icons[key] = mark(btn, Rect2(4, 13, 32, 32), "items", 0, B.RARITY[d.rarity], d.art)
			trim_card(btn, d.rarity)
		else:
			for state in ["normal", "hover", "pressed", "hover_pressed"]:
				btn.remove_theme_stylebox_override(state)
			icons.erase(key)
	choices.clear()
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
	for id in ids:
		var tier = Gear.definitions[p.inventory.unique[id].item].rarity
		choices.add_item("%d★   %s   ·   %s" % [tier, title(id), owner_name(id)])
		choices.set_item_metadata(choices.item_count - 1, id)
	if not ids.has(selected):
		selected = current() if ids.has(current()) else ids.front() if ids else ""
	choices.disabled = ids.is_empty()
	if choices.disabled:
		choices.text = "No compatible items"
	else:
		choices.select(ids.find(selected))
	choose(choices.selected)


func choose(i):
	if i >= 0:
		choices.select(i)
		selected = choices.get_item_metadata(i)
	upgrade_controls.hide()
	for node in [change, remove, improve]:
		node.show()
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
	var before = Inspect.gear_lines(item)
	var after = Inspect.gear_lines(projected)
	for i in after.size():
		var old = before[i] if i < before.size() else "New"
		lines.append(old if old == after[i] else old + " → " + B.GREEN_TAG + after[i] + "[/color]")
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
