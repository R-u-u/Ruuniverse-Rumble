extends "res://ui/screen.gd"

signal retry
signal leave
var retry_button: Button
var hub_button: Button
var outcome: Label
var extras: VBoxContainer


func present(summary: Dictionary, can_leave: bool):
	panel(Rect2(0, 0, 1120, 760)).add_theme_stylebox_override("panel", box(Color("0d1627"), 0))
	label(self, "COMBAT ARENA     /     BATTLE REPORT", 64, 52, 16, BLUE)
	outcome = label(
		self,
		"Victory" if summary.winner == 0 else "Defeat",
		60,
		82,
		54,
		GREEN if summary.winner == 0 else RED
	)
	label(self, "%.2f battle seconds" % summary.elapsed, 835, 110, 20, Color.WHITE)
	var positions = [72, 277, 461, 616, 778, 933]
	var headers = ["ALLIES", "STATUS", "DEALT", "RECEIVED", "HEALED", "SHIELDED"]
	for i in headers.size():
		label(self, headers[i], positions[i], 202, 15, BLUE)
	var scroll = ScrollContainer.new()
	place(self, scroll, Rect2(55, 236, 1010, 274))
	var rows = VBoxContainer.new()
	rows.add_theme_constant_override("separation", 9)
	scroll.add_child(rows)
	for record in summary.allies:
		var row = Panel.new()
		row.custom_minimum_size = Vector2(984, 78)
		row.add_theme_stylebox_override("panel", box(Color("1b2a41")))
		rows.add_child(row)
		var fields = [
			record.name,
			"Survived" if record.alive else "Defeated",
			record.dealt,
			record.received,
			record.healed,
			record.shielded
		]
		for i in fields.size():
			var color = Color.WHITE
			if i == 1:
				color = GREEN if record.alive else RED
			if i == 4:
				color = GREEN
			if i == 5:
				color = BLUE
			var cell = label(row, str(fields[i]), positions[i] - 55, 25, 19, color)
			cell.clip_text = true
			cell.size = Vector2(188 if i == 0 else 143, 32)
	label(
		self,
		"Damage counts HP lost. Healing counts HP restored. Shielding counts capacity granted.",
		64,
		525,
		16,
		MUTED
	)
	# Reserved for a future encounter-provided result section. No reward data exists.
	extras = VBoxContainer.new()
	place(self, extras, Rect2(64, 570, 990, 60))
	if can_leave:
		hub_button = button(self, "Return to Hub", Rect2(520, 644, 255, 62), leave.emit)
	retry_button = button(self, "Retry Battle", Rect2(792, 644, 258, 62), retry.emit)
	retry_button.add_theme_stylebox_override("normal", box(BLUE))
	retry_button.add_theme_color_override("font_color", INK)
