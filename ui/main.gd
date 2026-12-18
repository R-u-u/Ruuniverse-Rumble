extends "res://ui/screen.gd"

signal return_requested
var leave_button: Button

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
var battle: Battle
var cards := []
var status: Label
var pause_button: Button
var rates: Array[Button] = []
var history: RichTextLabel
var refresh_time := 0.0

var field
@export var arena_scene: PackedScene = preload("res://arena/field.tscn")

var profile
var developer


func _ready() -> void:
	var session = get_node_or_null("/root/PlayerSession")
	if session and not profile:
		profile = session.profile
	if return_requested.has_connections():
		leave_button = button(self, "Abandon to hub", Rect2(18, 20, 202, 40), return_requested.emit)
	else:
		label(self, "Ruuniverse Rumble", 18, 23, 21, Color.WHITE)
	status = label(self, "", 357, 27, 17, GREEN)
	pause_button = button(self, "Pause", Rect2(555, 20, 104, 40), toggle_pause)
	button(self, "Restart", Rect2(669, 20, 104, 40), restart)
	for rate in [0.5, 1.0, 2.0, 4.0]:
		var node := button(
			self,
			String.num(rate) + "×",
			Rect2(800 + 73 * rates.size(), 20, 66, 40),
			set_rate.bind(rate)
		)
		node.toggle_mode = true
		rates.append(node)
	var footer := panel(Rect2(794, 564, 308, 178))
	label(footer, "COMBAT LOG", 14, 10, 14, GOLD)
	history = RichTextLabel.new()
	history.scroll_following = true
	history.add_theme_font_size_override("normal_font_size", 13)
	place(footer, history, Rect2(14, 37, 284, 128))
	for side in Roster.PARTIES:
		for stats in side:
			var card := {}
			if cards.size() < Roster.PARTIES[0].size():
				var width: float = 768.0 / Roster.PARTIES[0].size()
				var tile := panel(Rect2(18 + cards.size() * width, 564, width - 8, 178))
				card.nameplate = label(
					tile, "%s  %s  %d★" % [stats.title, stats.name, stats.rarity], 10, 4, 15, BLUE
				)
				card.hp = label(tile, "", 135, 5, 13, Color.WHITE)
				card.hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				card.hp.size.x = width - 153
				card.shield = label(tile, "", 10, 81, 13, Color("88c8ff"))
				card.tile = tile
				card.energy = label(tile, "", 10, 53, 13, GOLD)
				card.status = label(tile, "", 114, 82, 12, MUTED)
				card.status.clip_text = true
				card.status.size = Vector2(width - 132, 19)
				for i in 3:
					var bar := ProgressBar.new()
					bar.show_percentage = false
					bar.step = 0
					bar.add_theme_stylebox_override("background", box(INK, 4))
					bar.add_theme_stylebox_override("fill", box([GREEN, BLUE, GOLD][i], 4))
					place(tile, bar, Rect2(10, [28, 43, 74][i], width - 28, 7))
					card[i] = bar
				for slot in ["catalyst", "climax"]:
					var y := 103 if slot == "catalyst" else 139
					var btn := button(
						tile, "", Rect2(8, y, width - 24, 32), use_skill.bind(cards.size(), slot)
					)
					btn.add_theme_font_size_override("font_size", 13)
					btn.add_theme_stylebox_override(
						"normal", box(GOLD if slot == "catalyst" else BLUE)
					)
					btn.add_theme_color_override("font_color", INK)
					card[slot] = btn
				card.action = card.catalyst
			else:
				card.action = null
			cards.append(card)
	add_inspection()
	restart()
	if profile:
		button(self, "DEV · Profile", Rect2(239, 20, 110, 40), open_dev)
		developer = preload("res://player/dev_panel.gd").new()
		place(self, developer, Rect2(0, 0, 1120, 760))
		developer.setup(self, profile)
		developer.dismissed.connect(on_return)
		if (
			leave_button == null
			and (
				profile.files.locked or not profile.message in ["", "Created a new local profile."]
			)
		):
			open_dev()


func open_dev():
	developer.open()


func on_return(rebuild: bool):
	if rebuild:
		restart()
	else:
		refresh()


func restart() -> void:
	if results:
		retry_battle()
		return
	close_inspector()
	update_notices(10)
	if field:
		field.free()
	field = arena_scene.instantiate()
	add_child(field)
	move_child(field, 0)
	field.position.y = 76
	battle = Battle.new([profile.combat_party(), Roster.PARTIES[1]] if profile else Roster.PARTIES)
	field.bind(battle)
	for i in battle.units.size():
		battle.units[i].vitals_changed.connect(sync_vitals.bind(i))
		sync_vitals(i)
	field.render_at(0)
	battle.logged.connect(write_log)
	history.clear()
	write_log("Battle started")
	battle.feedback.connect(on_feedback)
	for entry in battle.opening:
		on_feedback(entry)
	set_rate(1.0)
	refresh()


func write_log(message: String) -> void:
	history.push_color(MUTED)
	history.add_text("%06.2f s     " % battle.elapsed)
	history.pop()
	var color = Color.WHITE
	if "Passive" in message:
		color = GOLD
	elif "Shield" in message:
		color = BLUE
	elif "+" in message and "HP" in message:
		color = GREEN
	history.push_color(color)
	history.add_text(message + "\n")
	history.pop()


func toggle_pause() -> void:
	battle.paused = not battle.paused
	refresh()


func set_rate(rate: float) -> void:
	battle.rate = rate
	for node in rates:
		node.set_pressed_no_signal(node.text == String.num(rate) + "×")


func use_skill(index: int, slot := "catalyst") -> void:
	battle.cast(battle.units[index], slot)
	refresh()


func _process(delta: float) -> void:
	if results or battle.paused:
		return
	update_notices(delta)
	if battle.winner != -1:
		if field.clock < battle.elapsed + 1.2:
			field.render_at(field.clock + delta * battle.rate)
		if field.clock >= battle.elapsed + 1.2:
			show_results()
		return
	battle.advance(delta)
	field.render_at(battle.elapsed)
	refresh_time += delta
	if refresh_time >= 0.05 or battle.winner != -1:
		refresh_time = 0
		refresh()


# Vitals change immediately, independent of HUD polling and animation contact.
func sync_vitals(index: int) -> void:
	var unit := battle.units[index]
	var hero = unit.hero
	var card: Dictionary = cards[index]
	var capacity := "Shield %d" % unit.shield()
	selectors[index].button.text = (
		"%s  %s  ·  %s\n%s"
		% [hero.title, hero.name, capacity if unit.hp else "Out", Inspect.classification(hero)]
	)
	if card.action:
		card.hp.text = "%d / %d" % [unit.hp, unit.stats.hp] if unit.hp else "OUT"
		card[0].value = 100.0 * unit.hp_fraction()
		card.shield.text = capacity
	if selected == index:
		details.text = Inspect.body(battle, unit)


func refresh() -> void:
	if leave_button:
		leave_button.text = "Return to hub" if battle.winner != -1 else "Abandon to hub"
	pause_button.text = "Resume" if battle.paused else "Pause"
	pause_button.disabled = battle.winner != -1 or selected >= 0
	var state := "Paused" if battle.paused else "In combat"
	if battle.winner != -1:
		state = "Victory" if battle.winner == 0 else "Defeat"
	status.text = "%s    %.1f s" % [state, battle.elapsed]
	for i in cards.size():
		var card: Dictionary = cards[i]
		var unit := battle.units[i]
		var hero = unit.hero
		selectors[i].button.disabled = battle.winner != -1
		selectors[i].passive.visible = selected < 0
		selectors[i].notice.visible = selected < 0
		if card.action:
			card.nameplate.text = "%s  %s  %d★" % [hero.title, hero.name, hero.rarity]
			card[1].value = unit.initiative_fraction() * 100.0
			card.energy.text = (
				"Energy %d/%d      Initiative %d%%"
				% [unit.energy, Battle.ENERGY_CAP, card[1].value]
			)
			var active := PackedStringArray()
			for e in unit.effects:
				if e.type == "shield":
					continue
				var sign_text := "−" if e.get("harmful", false) or e.type == "dot" else "+"
				var remaining = "" if is_inf(e.end) else " %.1fs" % maxf(0, e.end - battle.elapsed)
				active.append(sign_text + str(e.id) + remaining)
			card.status.text = "  ".join(active) if unit.hp else "Defeated"
			card.status.tooltip_text = card.status.text
			var info := PackedStringArray([unit.hero.description])
			for key in unit.KEYS:
				info.append("%s   %.2f" % [key.to_upper(), unit.stats[key]])
			for key in ["passive1", "passive2"]:
				info.append(unit.skills[key].title + " · " + Inspect.describe(unit.skills[key]))
			card.tile.tooltip_text = "\n".join(info)
			for slot in ["catalyst", "climax"]:
				var skill: Dictionary = unit.skills[slot]
				var cooldown := maxf(0, unit.ready.get(skill.id, 0) - battle.elapsed)
				var btn: Button = card[slot]
				btn.disabled = not battle.can_cast(unit, slot)
				btn.text = "%s · %s  %d" % [slot.capitalize(), skill.title, skill.cost]
				btn.tooltip_text = (
					"%s\nRequires %d energy. Cooldown %.1fs. Remaining %.1fs."
					% [Inspect.resolved_text(skill), skill.cost, skill.cooldown, cooldown]
				)
				if not skill.condition.is_empty():
					btn.tooltip_text += "\n" + str(skill.condition)


const Inspect = preload("res://ui/inspection.gd")
var selectors := []
var inspector: Panel
var heading: Label
var details: RichTextLabel
var selected := -1
var was_paused := false


func add_inspection() -> void:
	for index in cards.size():
		var width := 1086.0 / cards.size()
		var x := 17 + width * index
		var control := button(self, "", Rect2(x, 80, width - 7, 55), inspect.bind(index))
		control.add_theme_font_size_override("font_size", 13)
		control.tooltip_text = "Inspect hero and pause"
		control.add_theme_color_override(
			"font_color", BLUE if index < Roster.PARTIES[0].size() else RED
		)
		var passive := label(self, "", x, 138, 13, GOLD)
		var notice := label(self, "", x, 158, 13, Color.WHITE)
		for line in [passive, notice]:
			line.add_theme_color_override("font_outline_color", INK)
			line.add_theme_constant_override("outline_size", 5)
			line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			line.size = Vector2(width - 7, 20)
		selectors.append(
			{"button": control, "passive": passive, "notice": notice, "p_time": 0.0, "n_time": 0.0}
		)
	inspector = panel(Rect2(130, 143, 860, 400))
	heading = label(inspector, "", 22, 15, 21, Color.WHITE)
	button(inspector, "Close", Rect2(746, 12, 95, 34), close_inspector)
	details = RichTextLabel.new()
	details.bbcode_enabled = true
	details.add_theme_font_size_override("normal_font_size", 16)
	details.add_theme_constant_override("line_separation", 5)
	place(inspector, details, Rect2(22, 58, 816, 329))
	inspector.hide()


func inspect(index: int) -> void:
	if selected == index:
		close_inspector()
		return
	if selected == -1:
		was_paused = battle.paused
	selected = index
	battle.paused = true
	var unit = battle.units[index]
	var hero = unit.hero
	heading.text = (
		"%s   %s   %d★    /    %s"
		% [hero.title, hero.name, hero.rarity, Inspect.classification(hero)]
	)
	details.text = Inspect.body(battle, unit)
	details.scroll_to_line(0)
	inspector.show()
	refresh()


func close_inspector() -> void:
	if selected >= 0:
		selected = -1
		inspector.hide()
		battle.paused = was_paused
		refresh()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if developer and developer.visible:
			developer.close()
			return
		close_inspector()


func on_feedback(entry: Dictionary) -> void:
	write_log(entry.line)
	if entry.banner == "":
		return
	var item = selectors[entry.index]
	if entry.banner.begins_with("Passive"):
		item.passive.text = entry.banner
		item.p_time = 2.5
	else:
		item.notice.text = entry.banner
		item.notice.add_theme_color_override(
			"font_color", GREEN if entry.banner.begins_with("Heal") else BLUE
		)
		item.n_time = 2.0


func update_notices(delta: float) -> void:
	for item in selectors:
		item.p_time -= delta
		item.n_time -= delta
		if item.p_time <= 0:
			item.passive.text = ""
		if item.n_time <= 0:
			item.notice.text = ""


var results


func show_results():
	if results:
		return
	for card in cards:
		if card.action:
			card.action.disabled = true
			card.climax.disabled = true
	for child in get_children():
		if child is Control and child != developer:
			child.hide()
	field.hide()
	results = preload("res://ui/results.gd").new()
	place(self, results, Rect2(0, 0, 1120, 760))
	results.retry.connect(retry_battle)
	results.leave.connect(return_requested.emit)
	results.present(battle.summary(), leave_button != null)


func retry_battle():
	if results:
		results.hide()
		results.queue_free()
		results = null
		for child in get_children():
			if (
				child is Control
				and child != developer
				and child != inspector
				and not child.is_queued_for_deletion()
			):
				child.show()
	restart()
