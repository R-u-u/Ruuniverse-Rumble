extends "res://ui/management.gd"
const Config = preload("res://data/balance.gd")
const Budget = preload("res://data/stat_budget.gd")
const Fighter = preload("res://combat/fighter.gd")
const Inspect = preload("res://ui/inspection.gd")
var ids = []
var choice: OptionButton
var compare: OptionButton
var inputs = {}
var materials = []
var resource: OptionButton
var quantity: SpinBox
var start: SpinBox
var finish: SpinBox
var output: RichTextLabel
var status: Label
var host
var dirty = false


func spin(x, y, width, minimum, maximum, initial):
	var value = SpinBox.new()
	value.min_value = minimum
	value.max_value = maximum
	value.rounded = true
	value.value = initial
	place(self, value, Rect2(x, y, width, 40))
	return value


func setup(store, arena):
	profile = store
	host = arena
	panel(Rect2(0, 0, 1120, 760))
	label(self, "DEV   /   Progression lab", 28, 18, 24, GOLD)
	button(self, "Back to profile", Rect2(902, 15, 188, 42), back)
	var records = profile.snapshot().heroes
	ids = records.keys().filter(func(id): return records[id].unlocked)
	var names = ids.map(func(key): return profile.owned_copy(key).definition.name + " · " + key)
	choice = picker(Rect2(28, 84, 245, 40), names, load_hero)
	compare = picker(Rect2(288, 84, 240, 40), names, func(_i): render())
	label(self, "Edit preview", 28, 58, 14, BLUE)
	label(self, "Compare with saved", 288, 58, 14, BLUE)
	var fields = ["level", "prestige"] + profile.Schema.SLOTS
	var labels = ["Hero Level", "Prestige", "Catalyst", "Passive I", "Passive II", "Climax"]
	for i in fields.size():
		var x = 28 + (i % 3) * 170
		var y = 136 + floori(i / 3.0) * 78
		label(self, labels[i], x, y, 15)
		var high = (
			Config.LEVEL_MAX if i == 0 else (Config.PRESTIGE_MAX if i == 1 else Config.ABILITY_MAX)
		)
		inputs[fields[i]] = spin(x, y + 25, 150, 0 if i == 1 else 1, high, 1)
		inputs[fields[i]].value_changed.connect(func(_v): render())
	button(self, "Save hero", Rect2(28, 298, 235, 41), save_hero)
	button(self, "Reset this hero", Rect2(278, 298, 250, 41), ask_reset.bind(true))
	label(self, "Level cost   ·   From / To", 28, 356, 16, BLUE)
	start = spin(28, 385, 120, 1, Config.LEVEL_MAX, 1)
	finish = spin(160, 385, 120, 1, Config.LEVEL_MAX, 25)
	button(self, "Preview costs", Rect2(292, 385, 236, 40), render)
	label(self, "Resources   ·   changes save immediately", 28, 442, 16, BLUE)
	materials = ["Drachma"] + profile.Economy.materials().keys()
	resource = picker(
		Rect2(28, 472, 296, 42),
		materials.map(func(item): return profile.Economy.item_name(item)),
		func(_i): render()
	)
	quantity = spin(338, 472, 190, 1, profile.Schema.LIMIT, 100)
	button(self, "Grant", Rect2(28, 526, 152, 40), adjust.bind(true))
	button(self, "Remove", Rect2(192, 526, 152, 40), adjust.bind(false))
	button(self, "Clear resources", Rect2(356, 526, 172, 40), ask_reset.bind(false))
	label(self, "Preview changes stay local until Save hero.", 28, 594, 16)
	label(self, "Battle changes restart the encounter on exit.", 28, 620, 16)
	status = label(self, "", 28, 658, 16, GOLD)
	status.size = Vector2(490, 82)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	output = RichTextLabel.new()
	output.bbcode_enabled = true
	output.add_theme_constant_override("line_separation", 5)
	place(self, output, Rect2(555, 75, 539, 650))
	load_hero(0)


func load_hero(index):
	var o = profile.owned_copy(ids[index])
	for field in inputs:
		inputs[field].set_value_no_signal(
			o.ability_levels[field] if field in o.ability_levels else o.get(field)
		)
	render()


func proposed():
	var o = profile.owned_copy(ids[choice.selected])
	o.level = int(inputs.level.value)
	o.prestige = int(inputs.prestige.value)
	for slot in profile.Schema.SLOTS:
		o.ability_levels[slot] = int(inputs[slot].value)
	return o


func render():
	if not output:
		return
	var o = proposed()
	var other = profile.owned_copy(ids[compare.selected])
	var item = materials[resource.selected]
	var amount = profile.balance(item) if item == "Drachma" else profile.count_stack(item)
	var lines = PackedStringArray(
		[B.BLUE_TAG + "%s owned   %d[/color]" % [profile.Economy.item_name(item), amount]]
	)
	var snapshot = profile.snapshot()
	snapshot.heroes[o.instance_id].level = int(start.value)
	var q = profile.Upgrades.quote(snapshot, o.instance_id, "level", int(finish.value))
	if q.has("cost"):
		lines.append(
			"L%d → L%d   %d Drachma   %s" % [start.value, finish.value, q.cost, str(q.items)]
		)
	else:
		lines.append("Select a higher destination Level.")
	var a = Fighter.new(o, 0, 0)
	var b = Fighter.new(other, 0, 0)
	for record in [o, other]:
		var budget = Budget.validate(record.definition)
		lines.append(
			(
				"\n%s · %d★   L%d P%d   Skills %s"
				% [
					record.definition.name,
					record.definition.rarity,
					record.level,
					record.prestige,
					str(record.ability_levels.values())
				]
			)
		)
		lines.append(
			(
				"Authored budget %.2f / %.2f     growth %.2f / %.2f"
				% [budget.base, budget.target_base, budget.growth, budget.target_growth]
			)
		)
	lines.append("\n" + B.BLUE_TAG + "Preview raw → capped    /    Saved raw → capped[/color]")
	for i in Config.STATS.size():
		var key = Config.STATS[i]
		var row = a.breakdown[key]
		lines.append(
			(
				"%s   %.3f → %.3f    /    %.3f → %.3f"
				% [
					Inspect.LABELS[i],
					row.uncapped_permanent,
					row.final,
					b.breakdown[key].uncapped_permanent,
					b.stats[key]
				]
			)
		)
		if row.cap.policy != "none":
			lines.append(
				(
					"     %s   T %s   M %s"
					% [row.cap.policy, row.cap.get("threshold", "–"), row.cap.ceiling]
				)
			)
	lines.append(
		"\n" + B.BLUE_TAG + "Contributions   ·   base + growth + milestone + Prestige[/color]"
	)
	for key in Config.STATS:
		var r = a.breakdown[key]
		lines.append(
			"%s   %.3f + %.3f + %.3f + %.3f" % [key, r.base, r.growth, r.milestone, r.prestige]
		)
	var bare = profile.Upgrades.Resolver.permanent(
		o.definition, {"level": o.level, "prestige": o.prestige}
	)
	lines.append("\nEquipment · intrinsic / bare capped / geared raw / permanent")
	for stat in Config.STATS:
		var row = a.breakdown[stat]
		lines.append(
			(
				"%s   %.4f / %.4f / %.4f / %.4f"
				% [
					stat,
					row.intrinsic,
					bare.rows[stat].permanent,
					row.uncapped_permanent,
					row.permanent
				]
			)
		)
		for line in row.sources:
			lines.append("  " + line.source + " · " + Inspect.gear_line(line))
	for unit in [a, b]:
		lines.append("\n" + B.BLUE_TAG + unit.hero.name + "   ·   Resolved skills[/color]")
		for skill in unit.skills.values():
			if skill.has("sources"):
				lines.append(skill.title + "   " + Inspect.skill_summary(skill))
	if host:
		lines.insert(
			0,
			(
				B.BLUE_TAG
				+ "Live targeting   ·   base / permanent / flat / percent / effective[/color]"
			)
		)
		var order = 1
		for u in host.battle.units:
			var r = u.breakdown.agr
			lines.insert(
				order,
				(
					"%s %s   %.1f / %.1f / %+.1f / %+.1f%% / %.1f"
					% [
						u.hero.title,
						u.hero.name,
						r.base,
						r.permanent,
						r.temporary_flat,
						r.temporary_percent * 100,
						r.final
					]
				)
			)
			order += 1
		var decisions = host.battle.target_log.duplicate()
		decisions.reverse()
		lines.insert(order, "Recent actions, newest first\n" + "\n".join(decisions))
		lines.append("\n" + B.BLUE_TAG + "Live battle   ·   permanent → effective[/color]")
		for unit in host.battle.units:
			lines.append(unit.hero.title + "   " + unit.hero.name)
			for t in unit.gear_traits:
				lines.append(
					(
						t.source
						+ " "
						+ t.title
						+ " active "
						+ str(unit.trait_active(t, host.battle.units))
					)
				)
			for e in unit.effects:
				if e.has("gear_id"):
					lines.append(e.gear_id + " " + Inspect.effect_text(e))
			for key in Config.STATS:
				lines.append(
					"%s   %.3f → %.3f" % [key, unit.breakdown[key].permanent, unit.stats[key]]
				)
	output.text = "\n".join(lines)


func save_hero():
	var o = proposed()
	if profile.dev_set_progression(o.instance_id, o.level, o.prestige, o.ability_levels):
		dirty = true
	status.text = profile.message
	render()


func adjust(grant):
	var item = materials[resource.selected]
	var count = int(quantity.value)
	if item == "Drachma":
		if grant:
			profile.credit(item, count)
		else:
			profile.debit(item, count)
	elif grant:
		profile.add_stack(item, count)
	else:
		profile.remove_stack(item, count)
	status.text = profile.message
	render()


func ask_reset(hero):
	var title = (
		"Reset this hero to Level 1, P0 and four Lv. 1 skills?"
		if hero
		else "Clear Drachma and all progression materials and copies?"
	)
	var dialog = confirmation(title, "This change saves immediately.", "Reset", reset.bind(hero))
	dialog.visibility_changed.connect(
		func():
			if not dialog.visible:
				dialog.queue_free()
	)
	dialog.popup_centered()


func reset(hero):
	if hero:
		for key in inputs:
			inputs[key].value = inputs[key].min_value
		save_hero()
	else:
		profile.dev_clear_resources()
		status.text = profile.message
		render()
