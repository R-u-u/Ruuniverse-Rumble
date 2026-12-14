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
	label(home, "RUUNIVERSE RUMBLE", 66, 48, 18, BLUE)
	label(home, "Hub", 64, 80, 44, Color.WHITE)
	player_name = label(home, "", 65, 151, 24)
	player_name.clip_text = true
	player_name.size.x = 982
	balances = currency_row(home, profile.Schema.MONEY, Rect2(66, 185, 990, 66))
	label(home, "ACTIVE FORMATION", 66, 280, 15, BLUE)
	var width: float = 1000.0 / profile.Schema.PARTY_SIZE
	for i in profile.Schema.PARTY_SIZE:
		var tile := Panel.new()
		tile.add_theme_stylebox_override("panel", box(Color("19263b"), 14))
		place(home, tile, Rect2(66 + width * i, 315, width - 14, 106))
		label(tile, "A%d" % (i + 1), 17, 21, 17, BLUE)
		var nameplate := label(tile, "", 56, 17, 20, Color.WHITE)
		var archetype := label(tile, "", 56, 56, 15)
		for line in [nameplate, archetype]:
			line.clip_text = true
			line.size.x = width - 80
		lineup.append([nameplate, archetype])
	var routes = {
		"Heroes": open_heroes,
		"Party": open_party,
		"Inventory": open_inventory,
		"Combat Arena": open_arena
	}
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	place(home, scroll, Rect2(66, 458, 1006, 177))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 14)
	scroll.add_child(grid)
	for title in routes:
		var btn := button(grid, title, Rect2(), routes[title])
		btn.custom_minimum_size = Vector2(485, 78)
		btn.add_theme_font_size_override("font_size", 21)
		navigation[title] = btn
	party_button = navigation.Party
	arena_button = navigation["Combat Arena"]
	arena_button.add_theme_stylebox_override("normal", box(BLUE))
	arena_button.add_theme_stylebox_override("hover", box(BLUE.lightened(0.2)))
	arena_button.add_theme_color_override("font_color", INK)
	arena_button.add_theme_color_override("font_hover_color", INK)
	warning = label(home, "", 66, 676, 15, GOLD)
	button(home, "DEV · Profile", Rect2(902, 666, 150, 43), open_dev)
	developer = Dev.new()
	place(self, developer, Rect2(0, 0, 1120, 760))
	developer.setup(null, profile)
	developer.dismissed.connect(func(_changed): refresh())
	refresh()


func refresh():
	var snapshot: Dictionary = profile.snapshot()
	player_name.text = snapshot.display_name.replace("\n", " ")
	player_name.tooltip_text = snapshot.display_name
	for key in balances:
		balances[key].text = str(snapshot.currencies[key])
	for i in lineup.size():
		var hero = profile.owned_copy(snapshot.party[i]).definition
		lineup[i][0].text = hero.name + "  ·  " + Inspect.rarity(hero)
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


func _unhandled_key_input(event: InputEvent):
	if developer.visible and event.is_action_pressed("ui_cancel"):
		developer.close()
