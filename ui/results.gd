extends "res://ui/screen.gd"

signal retry
signal leave
var retry_button: Button
var hub_button: Button
var outcome: Label
var extras: VBoxContainer


func present(summary: Dictionary, can_leave: bool, units := []):
	B.fade(self, B.END)
	var win = summary.winner == 0
	var accent = GOLD if win else RED
	outcome = centered(
		self, "Victory" if win else "Defeat", Rect2(0, 28, 1120, 80), 54, accent, true
	)
	mark(self, Rect2(130, 66, 220, 18), "rule")
	mark(self, Rect2(770, 66, 220, 18), "rule")
	centered(
		self,
		"Combat Arena    ·    %.2f seconds" % summary.elapsed,
		Rect2(0, 113, 1120, 28),
		18,
		MUTED
	)
	var fields = {
		"dealt": "Damage dealt",
		"received": "Damage taken",
		"healed": "Healing",
		"shielded": "Shielding"
	}
	var totals = {}
	for key in fields:
		totals[key] = 0
		for ally in summary.allies:
			totals[key] += ally[key]
	var colors = [GOLD, RED, GREEN, B.SHIELD]
	var width = 1040.0 / summary.allies.size()
	for i in summary.allies.size():
		var ally = summary.allies[i]
		var hero = units[i].hero if i < units.size() else {}
		var color = B.RARITY[hero.rarity] if hero else B.BRASS
		var w = width - 16
		var tile = panel(Rect2(48 + i * width, 179, w, 406))
		mark(tile, Rect2(w / 2 - 51, 18, 102, 102), "portraits", 0, color, hero.get("id", ""))
		centered(tile, ally.name, Rect2(5, 126, w - 10, 36), 21, B.IVORY, true)
		centered(
			tile,
			"Survived" if ally.alive else "Defeated",
			Rect2(0, 162, w, 24),
			15,
			GREEN if ally.alive else RED
		)
		for j in fields.size():
			var key = fields.keys()[j]
			var y = 205 + j * 48
			label(tile, fields[key], 22, y, 15, MUTED)
			var value = label(tile, str(ally[key]), w - 149, y, 16, colors[j])
			value.size.x = 127
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			var bar = meter(tile, Rect2(22, y + 26, w - 44, 5), "Health")
			bar.add_theme_stylebox_override("fill", B.box(colors[j], 3))
			bar.max_value = maxi(totals[key], 1)
			bar.value = ally[key]
	centered(
		self,
		"Each bar shows this hero’s share of the party total.",
		Rect2(0, 597, 1120, 30),
		15,
		MUTED
	)
	# Reserved for a future encounter-provided result section. No reward data exists.
	extras = VBoxContainer.new()
	place(self, extras, Rect2(64, 570, 990, 60))
	if can_leave:
		hub_button = button(self, "Return to Hub", Rect2(293, 653, 255, 62), leave.emit)
	retry_button = button(self, "Retry Battle", Rect2(568, 653, 258, 62), retry.emit)
	retry_button.theme_type_variation = "Primary"
