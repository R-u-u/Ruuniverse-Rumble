extends "res://ui/management.gd"

const Config = preload("res://data/balance.gd")
const Economy = preload("res://data/economy.gd")
const Upgrades = preload("res://player/upgrades.gd")
const Inspect = preload("res://ui/inspection.gd")
const Dummy = preload("res://arena/dummy.gd")
var id: String
var track = "level"
var identity: Label
var report: RichTextLabel
var controls: Control
var target: SpinBox
var buy: Button
var notice: Label
var tabs = {}
var ability_menu: OptionButton
var upcoming: Label
var title_label: Label
var policy: Label


func setup(store, key):
	profile = store
	id = key
	panel(Rect2(0, 0, 1120, 760))
	var side = panel(Rect2(22, 20, 275, 720))
	side.add_theme_stylebox_override("panel", box(Color("101c30")))
	var hero = profile.owned_copy(id).definition
	var portrait = Dummy.new()
	portrait.tint = hero.visual.get("color", BLUE)
	portrait.scale = Vector2.ONE * 1.8
	portrait.position = Vector2(135, 155)
	side.add_child(portrait)
	identity = label(side, "", 18, 173, 17, Color.WHITE)
	identity.size = Vector2(242, 155)
	identity.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var sections = {
		"level": "Overview & Level",
		"catalyst": "Abilities",
		"prestige": "Prestige",
		"equipment": "Equipment",
		"skins": "Skins"
	}
	for key_name in sections:
		tabs[key_name] = button(
			side,
			sections[key_name],
			Rect2(16, 332 + tabs.size() * 56, 243, 46),
			select.bind(key_name)
		)
	back_button = button(side, "‹  Hero Collection", Rect2(16, 650, 243, 48), back)
	title_label = label(self, "", 324, 24, 26, Color.WHITE)
	upcoming = label(self, "", 324, 71, 16, BLUE)
	report = RichTextLabel.new()
	report.bbcode_enabled = true
	report.add_theme_font_size_override("normal_font_size", 17)
	report.add_theme_constant_override("line_separation", 6)
	place(self, report, Rect2(324, 118, 760, 430))
	controls = Control.new()
	place(self, controls, Rect2(324, 570, 760, 128))
	target = SpinBox.new()
	target.rounded = true
	place(controls, target, Rect2(0, 0, 118, 45))
	target.value_changed.connect(func(_value): preview())
	button(controls, "+1", Rect2(130, 0, 74, 45), preset.bind("one"))
	button(controls, "Next milestone", Rect2(215, 0, 164, 45), preset.bind("next"))
	button(controls, "Max affordable", Rect2(390, 0, 170, 45), preset.bind("max"))
	buy = button(controls, "Upgrade", Rect2(572, 0, 180, 45), purchase)
	policy = label(controls, "", 0, 60, 16, GOLD)
	policy.size = Vector2(752, 62)
	policy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice = label(self, "", 324, 699, 16, GREEN)
	notice.size = Vector2(750, 42)
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ability_menu = picker(
		Rect2(765, 20, 310, 46),
		["Catalyst", "Passive I", "Passive II", "Climax"],
		func(i): select(profile.Schema.SLOTS[i])
	)
	select(track)


func select(section: String):
	track = section
	notice.text = ""
	refresh_page()
	report.scroll_to_line(0)


func refresh_page():
	var owned = profile.owned_copy(id)
	var hero = owned.definition
	identity.text = (
		"%s   %d★ %s\n%s\nLevel %d / %d   ·   P%d / %d\n%s"
		% [
			hero.name,
			hero.rarity,
			Config.RARITIES[hero.rarity][0],
			Inspect.classification(hero),
			owned.level,
			Config.LEVEL_MAX,
			owned.prestige,
			Config.PRESTIGE_MAX,
			id
		]
	)
	var is_skill = track in profile.Schema.SLOTS
	ability_menu.visible = is_skill
	if is_skill:
		ability_menu.select(profile.Schema.SLOTS.find(track))
	var section = "catalyst" if is_skill else track
	for key in tabs:
		tabs[key].disabled = key == section
	title_label.text = tabs[section].text
	if track in ["equipment", "skins"]:
		show_reserved(owned)
		return
	var record = profile.snapshot().heroes[id]
	var info = Upgrades.bounds(record, track)
	var maximum = info[0] >= info[1]
	target.set_block_signals(true)
	target.min_value = 0
	for child in controls.get_children():
		if child != buy and child != policy:
			child.visible = track != "prestige"
	target.max_value = info[1]
	target.min_value = min(info[1], info[0] + 1)
	target.value = target.min_value
	target.set_block_signals(false)
	controls.visible = not maximum and record.unlocked
	report.size.y = 430 if controls.visible else 560
	upcoming.text = "Current %d / %d    ·    " % [info[0], info[1]]
	if maximum:
		upcoming.text += "Maximum reached"
	elif not record.unlocked:
		upcoming.text += "Locked"
	else:
		upcoming.text += (
			"Next milestone %d    ·    Choose a target below" % Upgrades.next_gate(record, track)
		)
	if track == "prestige" and not maximum:
		upcoming.text = "P%d → P%d   ·   Maximum P%d" % [info[0], info[0] + 1, info[1]]
	preview()


func preset(mode: String):
	var p = profile.snapshot()
	var record = p.heroes[id]
	var value = Upgrades.bounds(record, track)[0] + 1
	if mode == "next":
		value = Upgrades.next_gate(record, track)
	if mode == "max":
		value = Upgrades.affordable_target(p, id, track)
	target.value = value
	preview()


func preview():
	if track in ["equipment", "skins"]:
		return
	var p = profile.snapshot()
	var owned = profile.owned_copy(id)
	var q = Upgrades.quote(p, id, track, int(target.value))
	var lines = PackedStringArray()
	var before = Upgrades.Resolver.permanent(owned.definition, p.heroes[id])
	var after = q.get("after", before)
	lines.append("[color=#77e8ff]Stat                    Current   →   Projected[/color]")
	for i in Config.STATS.size():
		var key = Config.STATS[i]
		lines.append(
			(
				"%-8s          %8.2f    →    %.2f"
				% [Inspect.LABELS[i], before.rows[key].permanent, after.rows[key].permanent]
			)
		)
	if track == "prestige":
		lines.insert(
			0,
			(
				"Copies %d    ·    Nectar %d"
				% [
					profile.count_stack(Economy.copy_id(owned.definition.id)),
					profile.count_stack(Economy.NECTAR)
				]
			)
		)
		for stage in range(Config.PRESTIGE_MILESTONES.size() - 1, -1, -1):
			var rank = Config.PRESTIGE_MILESTONES[stage]
			for slot in profile.Schema.SLOTS:
				var patch = owned.definition[slot].prestige_modifications.get(rank)
				if patch:
					lines.insert(
						1,
						(
							"P%d   %s   ·   %s"
							% [
								rank,
								"Active" if owned.prestige >= rank else "Upcoming",
								patch.get("label", "Authored change")
							]
						)
					)
		for key in Config.STATS:
			if before.rows[key].prestige != 0:
				lines.append("%s  Prestige bonus  %+.2f" % [key, before.rows[key].prestige])
	if track in profile.Schema.SLOTS:
		lines = ability_lines(owned, q, p.heroes[id])
	if controls.visible:
		if track == "level":
			var gate = Upgrades.next_gate(p.heroes[id], track)
			var bonuses = owned.definition.progression.get("milestones", Config.MILESTONES)
			lines.append(
				"Level %d boon   +%.0f%% to eligible stats" % [gate, 100 * bonuses.get(gate, 0)]
			)
		var costs = PackedStringArray(
			["Drachma %d  (own %d)" % [q.get("cost", 0), p.currencies.Drachma]]
		)
		if track == "prestige":
			costs.clear()
		if not q.has("items"):
			buy.disabled = true
			notice.text = q.error
			return
		for item in q.items:
			costs.append(
				(
					"%s ×%d  (own %d)"
					% [Economy.item_name(item), q.items[item], p.inventory.stacks.get(item, 0)]
				)
			)
		policy.text = "     ·     ".join(costs)
		buy.text = "Upgrade to %d" % int(target.value)
		if track == "prestige":
			buy.text = "Fuse to P%d" % int(target.value)
		buy.disabled = q.error != "" or profile.files.locked
		notice.text = "Read-only profile." if profile.files.locked else q.error
		notice.add_theme_color_override("font_color", RED)
	if owned.level != before.level or owned.prestige != before.prestige:
		lines.insert(
			0,
			"Stats use Level %d and P%d. Saved values retained." % [before.level, before.prestige]
		)
	report.text = "\n".join(lines)


func purchase():
	var ok = profile.upgrade(id, track, int(target.value))
	if ok:
		notice.text = ""
		refresh_page()
	notice.add_theme_color_override("font_color", GREEN if ok else RED)
	if not ok:
		notice.text = profile.message
	elif notice.text == "":
		notice.text = "Saved."
	else:
		notice.text = "Saved. Next upgrade · " + notice.text


func ability_lines(owned, q, record):
	var lines = PackedStringArray()
	var live = owned.resolve(track)
	lines.append("[color=#77e8ff]%s   ·   Current Lv. %d[/color]" % [live.title, live.level])
	lines.append(Inspect.skill_summary(live))
	if q.has("projected"):
		var projected = profile.owned_copy(id)
		projected.ability_levels = q.projected.ability_levels
		lines.append("\n[color=#ffd485]Projected Lv. %d[/color]" % q.target)
		lines.append(Inspect.skill_summary(projected.resolve(track)))
		var gate = Upgrades.next_gate(record, track)
		var change = owned.definition[track].milestones.get(gate, {})
		lines.append("Milestone %d   ·   %s" % [gate, change.get("label", "No additional change")])
	lines.append(
		"\n[color=#77e8ff]Basic[/color]   " + Inspect.resolved_text(owned.resolve("basic"))
	)
	for i in profile.Schema.SLOTS.size():
		var slot = profile.Schema.SLOTS[i]
		if slot == track:
			continue
		var skill = owned.resolve(slot)
		lines.append(
			(
				"\n[color=#77e8ff]%s   ·   %s   Lv. %d / %d[/color]"
				% [ability_menu.get_item_text(i), skill.title, skill.level, Config.ABILITY_MAX]
			)
		)
		lines.append(Inspect.skill_summary(skill))
	return lines


func show_reserved(owned):
	controls.hide()
	report.size.y = 560
	upcoming.text = "Read only   ·   Transactions unavailable"
	var lines = PackedStringArray()
	if track == "skins":
		lines.append(
			(
				"Selected skin   ·   "
				+ (Inspect.literal(owned.skin) if owned.skin else "None selected")
			)
		)
		lines.append("Skin selection and acquisition are unavailable.")
	else:
		lines.append("Equipment contributes no combat stats in this build.")
		if owned.equipment.is_empty():
			lines.append("No equipped slots recorded. Slot layout is pending.")
		for slot in owned.equipment:
			var ref = owned.equipment[slot]
			var item = profile.unique_item(ref)
			lines.append(
				(
					"\n[color=#77e8ff]%s   ·   %s[/color]"
					% [
						Inspect.literal(slot),
						Inspect.literal(item.get("name", item.get("item", ref)))
					]
				)
			)
			lines.append("Instance   " + Inspect.literal(ref))
			if item.has("description"):
				lines.append(Inspect.literal(item.description))
			lines.append("Stored attributes   " + Inspect.literal(item.get("attributes", {})))
	report.text = "\n".join(lines)
