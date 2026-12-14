extends Control

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
const BLUE = Color("66daff")
const RED = Color("ff9382")
const GOLD = Color("ffce73")
const MUTED = Color("aec0d8")
const GREEN = Color("64e3b2")
const INK = Color("102032")

var battle: Battle
var cards := []
var status: Label
var pause_button: Button
var rates: Array[Button] = []
var history: RichTextLabel
var refresh_time := 0.0


func box(color: Color, radius := 8) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	return style


func place(parent: Control, node: Control, rect: Rect2) -> void:
	parent.add_child(node)
	node.position = rect.position
	node.size = rect.size


func panel(rect: Rect2) -> Panel:
	var node := Panel.new()
	node.add_theme_stylebox_override("panel", box(Color("19263b"), 14))
	place(self, node, rect)
	return node


func label(parent: Control, title: String, x: int, y: int, size_px := 16, color := MUTED) -> Label:
	var node := Label.new()
	node.text = title
	node.add_theme_font_size_override("font_size", size_px)
	node.add_theme_color_override("font_color", color)
	place(parent, node, Rect2(x, y, 0, 0))
	return node


func button(parent: Control, title: String, rect: Rect2, callback: Callable) -> Button:
	var node := Button.new()
	node.text = title
	node.pressed.connect(callback)
	node.add_theme_stylebox_override("normal", box(Color("304461")))
	node.add_theme_stylebox_override("hover", box(Color("425c80")))
	node.add_theme_stylebox_override("pressed", box(BLUE))
	node.add_theme_stylebox_override("disabled", box(Color("23334c")))
	node.add_theme_color_override("font_pressed_color", INK)
	node.add_theme_color_override("font_disabled_color", MUTED)
	place(parent, node, rect)
	return node


var field
@export var arena_scene: PackedScene = preload("res://arena/field.tscn")


func _ready() -> void:
	label(self, "Ruuniverse Rumble", 32, 20, 28, Color.WHITE)
	status = label(self, "", 330, 27, 19, GREEN)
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
				label(
					tile, "%s  %s  %d★" % [stats.title, stats.name, stats.rarity], 10, 4, 15, BLUE
				)
				card.hp = label(tile, "", 165, 5, 13, Color.WHITE)
				card.tile = tile
				card.energy = label(tile, "", 10, 53, 13, GOLD)
				card.status = label(tile, "", 10, 82, 12, MUTED)
				card.status.clip_text = true
				card.status.size = Vector2(width - 28, 19)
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
	restart()


func restart() -> void:
	if field:
		field.free()
	field = arena_scene.instantiate()
	add_child(field)
	field.position.y = 76
	battle = Battle.new(Roster.PARTIES)
	field.bind(battle)
	field.render_at(0)
	battle.logged.connect(write_log)
	history.clear()
	write_log("Battle started")
	set_rate(1.0)
	refresh()


func write_log(message: String) -> void:
	history.push_color(MUTED)
	history.add_text("%06.2f s     " % battle.elapsed)
	history.pop()
	history.push_color(GOLD if "HP" not in message else Color.WHITE)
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
	if battle.paused:
		return
	if battle.winner != -1:
		if field.clock < battle.elapsed + 1.2:
			field.render_at(field.clock + delta * battle.rate)
		return
	battle.advance(delta)
	field.render_at(battle.elapsed)
	refresh_time += delta
	if refresh_time >= 0.05 or battle.winner != -1:
		refresh_time = 0
		refresh()


func refresh() -> void:
	pause_button.text = "Resume" if battle.paused else "Pause"
	pause_button.disabled = battle.winner != -1
	var state := "Paused" if battle.paused else "In combat"
	if battle.winner != -1:
		state = "Victory" if battle.winner == 0 else "Defeat"
	status.text = "%s    %.1f s" % [state, battle.elapsed]
	for i in cards.size():
		var card: Dictionary = cards[i]
		var unit := battle.units[i]
		if card.action:
			card.hp.text = "%d / %d" % [unit.hp, unit.stats.hp] if unit.hp else "OUT"
			card[0].value = 100.0 * unit.hp / unit.stats.hp
			card[1].value = unit.initiative
			card.energy.text = "Energy %d/100      Initiative %d%%" % [unit.energy, unit.initiative]
			var active := PackedStringArray()
			for e in unit.effects:
				var sign_text := "−" if e.get("harmful", false) or e.type == "dot" else "+"
				active.append("%s%s %.1fs" % [sign_text, e.id, maxf(0, e.end - battle.elapsed)])
			card.status.text = "  ".join(active) if unit.hp else "Defeated"
			card.status.tooltip_text = card.status.text
			var info := PackedStringArray([unit.hero.description])
			for key in unit.KEYS:
				info.append("%s   %.2f" % [key.to_upper(), unit.stats[key]])
			for key in ["passive1", "passive2"]:
				info.append(unit.skills[key].title + " · " + unit.skills[key].description)
			card.tile.tooltip_text = "\n".join(info)
			for slot in ["catalyst", "climax"]:
				var skill: Dictionary = unit.skills[slot]
				var cooldown := maxf(0, unit.ready.get(skill.id, 0) - battle.elapsed)
				var btn: Button = card[slot]
				btn.disabled = not battle.can_cast(unit, slot)
				btn.text = "%s · %s  %d" % [slot.capitalize(), skill.title, skill.cost]
				btn.tooltip_text = (
					"%s\nRequires %d energy. Cooldown %.1fs. Remaining %.1fs."
					% [skill.description, skill.cost, skill.cooldown, cooldown]
				)
				if not skill.condition.is_empty():
					btn.tooltip_text += "\n" + str(skill.condition)
