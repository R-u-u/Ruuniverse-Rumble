extends "res://ui/screen.gd"

const Inspect = preload("res://ui/inspection.gd")
const Heroes = preload("res://ui/heroes.gd")
const Inventory = preload("res://ui/inventory.gd")
const Party = preload("res://ui/party.gd")
const Arena = preload("res://ui/main.tscn")
const Dev = preload("res://player/dev_panel.gd")

var profile
var home: Control
var destination: Control
var developer
var player_name: Label
var balances := {}
var lineup := []
var warning: Label
var navigation := {}
var party_button: Button
var arena_button: Button


func _ready():
	if not profile:
		profile = get_node("/root/PlayerSession").profile
	home = Control.new()
	place(self, home, Rect2(0, 0, 1120, 760))
	var wallet = Panel.new()
	place(home, wallet, Rect2(32, 24, 1056, 80))
	label(wallet, "PLAYER", 22, 15, B.SMALL, GOLD)
	player_name = label(wallet, "", 22, 35, 21, B.IVORY)
	player_name.clip_text = true
	player_name.size.x = 205
	balances = currency_row(wallet, profile.Schema.MONEY, Rect2(246, 16, 806, 50))
	mark(home, Rect2(32, 110, 1056, 168), "sky", 0, B.BRASS, "sky")
	centered(home, "Ruuniverse Rumble", Rect2(0, 146, 1120, 72), 48, B.IVORY, true)
	mark(home, Rect2(385, 227, 350, 16), "rule")
	label(home, "ACTIVE FORMATION", 40, 536, B.SMALL, GOLD)
	var width: float = 1056.0 / profile.Schema.PARTY_SIZE
	for i in profile.Schema.PARTY_SIZE:
		var tile = Panel.new()
		place(home, tile, Rect2(32 + width * i, 568, width - 8, 86))
		centered(tile, "A%d" % (i + 1), Rect2(10, 15, 60, 56), 22, B.BRASS, true)
		var nameplate = label(tile, "", 76, 16, B.NAME_SIZE, B.IVORY)
		var archetype = label(tile, "", 76, 44, 15)
		for line in [nameplate, archetype]:
			line.clip_text = true
			line.size.x = width - 90
		lineup.append([nameplate, archetype])
	var routes = {
		"Heroes": open_heroes,
		"Party": open_party,
		"Inventory": open_inventory,
		"Combat Arena": open_arena
	}
	for title in routes:
		var btn = button(
			home,
			"",
			Rect2(32 + 267 * navigation.size(), 290, 255, 192),
			routes[title],
			"Navigation"
		)
		btn.accessibility_name = title
		mark(btn, Rect2(81, 24, 90, 90), "ornaments", 0, B.BRASS, title)
		centered(btn, title, Rect2(0, 128, 252, 40), 22, B.IVORY, true)
		navigation[title] = btn
	party_button = navigation.Party
	arena_button = navigation["Combat Arena"]
	warning = label(home, "", 32, 688, 15, GOLD)
	button(home, "DEV · Profile", Rect2(938, 681, 150, 43), open_dev)
	developer = Dev.new()
	place(self, developer, Rect2(0, 0, 1120, 760))
	developer.setup(null, profile)
	developer.dismissed.connect(func(_changed): refresh())
	refresh()


func refresh():
	var snapshot: Dictionary = profile.snapshot()
	player_name.text = snapshot.display_name.replace("\n", " ")
	player_name.mouse_filter = Control.MOUSE_FILTER_STOP
	player_name.tooltip_text = snapshot.display_name
	for key in balances:
		balances[key].text = str(snapshot.currencies[key])
		balances[key].tooltip_text = balances[key].text
	for i in lineup.size():
		var hero = profile.owned_copy(snapshot.party[i]).definition
		lineup[i][0].text = hero.name + "  ·  " + Inspect.rarity(hero)
		lineup[i][0].add_theme_color_override("font_color", B.RARITY[hero.rarity])
		lineup[i][1].text = Inspect.classification(hero)
	warning.text = ""
	if profile.files.locked:
		warning.text = "Read-only profile. Open DEV · Profile for recovery details."
	elif profile.files.diagnostic not in ["", "Created a new local profile."]:
		warning.text = profile.files.diagnostic


func open_dev():
	if not destination:
		developer.open()


func open_heroes():
	if not destination and not developer.visible:
		enter(Heroes.new())


func open_inventory():
	if not destination and not developer.visible:
		enter(Inventory.new())


func open_party():
	if not destination and not developer.visible:
		enter(Party.new())


func open_arena():
	if not destination and not developer.visible:
		enter(Arena.instantiate())


func enter(view):
	home.hide()
	destination = view
	view.profile = profile
	view.return_requested.connect(return_home)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func return_home():
	destination.process_mode = Node.PROCESS_MODE_DISABLED
	destination.hide()
	destination.queue_free()
	destination = null
	refresh()
	home.show()
	B.fade(home)


func _unhandled_key_input(event: InputEvent):
	if developer.visible and event.is_action_pressed("ui_cancel"):
		developer.close()
