extends Control

const Battle = preload("res://combat/battle.gd")
const Roster = preload("res://data/roster.gd")
const Avatar = preload("res://ui/avatar.gd")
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
	place(parent, node, Rect2(x,y,0,0))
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

func bar(parent: Control, y: int, color: Color) -> ProgressBar:
	var node := ProgressBar.new()
	node.show_percentage = false
	node.step = 0
	node.add_theme_stylebox_override("background", box(Color("0d1626"), 4))
	node.add_theme_stylebox_override("fill", box(color, 4))
	place(parent, node, Rect2(198,y,162,9))
	return node

func _ready() -> void:
	label(self, "Combat sandbox", 32,20,28,Color.WHITE)
	status = label(self,"",305,27,19,GREEN)
	pause_button = button(self,"Pause",Rect2(555,20,104,40),toggle_pause)
	button(self,"Restart",Rect2(669,20,104,40),restart)
	for rate in [0.5,1.0,2.0,4.0]:
		var node := button(self,String.num(rate) + "×",Rect2(800+73*rates.size(),20,66,40),set_rate.bind(rate))
		node.toggle_mode = true
		rates.append(node)
	label(self,"YOUR PARTY",32,84,16,BLUE)
	label(self,"OPPOSITION",570,84,16,RED)
	for side in 2:
		for slot in 3:
			make_card(side, slot)
	var footer := panel(Rect2(32,555,1056,181))
	label(footer,"COMBAT LOG",20,13,15,Color.WHITE)
	label(footer,"Specials light up when ready. Click to spend energy.",595,13,15)
	history = RichTextLabel.new()
	history.scroll_following = true
	history.add_theme_font_size_override("normal_font_size",15)
	place(footer,history,Rect2(20,43,1016,126))
	restart()

func make_card(side: int, slot: int) -> void:
	var card := panel(Rect2(32+538*side,116+146*slot,518,134))
	var stats: Dictionary = Roster.PARTIES[side][slot]
	var color := BLUE if side == 0 else RED
	var avatar := Avatar.new()
	avatar.tint = color
	avatar.slot = slot+1
	place(card,avatar,Rect2(16,29,72,72))
	label(card,stats.title,105,10,21,color)
	label(card,"ATK  %d      DEF  %d      SPD  %d" % [stats.attack,stats.defense,stats.speed],164,15,14)
	label(card,"Health",105,44,14)
	label(card,"Initiative",105,71,14)
	var energy_text := label(card,"Energy",105,98,14)
	var action: Button
	if stats.has("skill"):
		action = button(card,"%s\n%d energy" % [stats.skill.title,stats.skill.cost],
			Rect2(382,42,118,71),use_skill.bind(cards.size()))
		action.add_theme_stylebox_override("normal",box(GOLD))
		action.add_theme_color_override("font_color",INK)
	else:
		label(card,"Basic only",407,68,14)
	var hp := bar(card,50,GREEN)
	hp.max_value = stats.hp
	hp.size.x = 77
	cards.append({"panel":card,"hp":hp,"value":label(card,"",281,44,13,Color.WHITE),
		"initiative":bar(card,77,color),"energy_text":energy_text,"energy":bar(card,104,GOLD),"action":action})

func restart() -> void:
	battle = Battle.new(Roster.PARTIES)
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
	history.add_text(message+"\n")
	history.pop()

func toggle_pause() -> void:
	battle.paused = not battle.paused
	refresh()

func set_rate(rate: float) -> void:
	battle.rate = rate
	for node in rates:
		node.set_pressed_no_signal(node.text == String.num(rate) + "×")

func use_skill(index: int) -> void:
	battle.cast(battle.units[index])
	refresh()

func _process(delta: float) -> void:
	if battle.paused or battle.winner != -1:
		return
	battle.advance(delta)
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
	status.text = "%s    %.1f s" % [state,battle.elapsed]
	for i in cards.size():
		var card: Dictionary = cards[i]
		var unit := battle.units[i]
		card.panel.modulate = Color.WHITE if unit.hp else Color("8993a6")
		card.hp.value = unit.hp
		card.value.text = "%d / %d" % [unit.hp,unit.stats.hp] if unit.hp else "OUT"
		card.initiative.value = unit.initiative
		card.energy.value = unit.energy
		card.energy_text.text = "Energy  %d" % unit.energy
		if card.action:
			card.action.disabled = not battle.can_cast(unit)
