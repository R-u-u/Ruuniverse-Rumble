extends Node2D

var background: Texture2D

const B = preload("res://ui/boreal.gd")


func _draw() -> void:
	if background:
		draw_texture_rect(background, Rect2(0, 0, 1120, 470), false)
		return

	var image = B.texture("backgrounds", "valley")
	if image:
		draw_texture_rect(image, Rect2(0, 0, 1120, 470), false)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 75
	for y in 120:
		draw_rect(Rect2(0, y * 2, 1120, 2), B.MIDNIGHT.lerp(B.BLUE, y / 120.0))
	for i in 60:
		draw_circle(
			Vector2(rng.randf_range(0, 1120), rng.randf_range(2, 115)),
			rng.randf_range(0.4, 1.4),
			Color("ffe5bd")
		)
	for r in [105, 84, 66]:
		draw_circle(Vector2(560, 130), r, Color("ffde9520"))
	draw_circle(Vector2(560, 130), 53, Color("ffe5ae"))
	for layer in 3:
		var ridge := PackedVector2Array([Vector2(0, 250)])
		for x in range(0, 1200, 70):
			var y := 155 + layer * 31 - absf(x - 560) * 0.17 + rng.randf_range(-43, 25)
			ridge.append(Vector2(x, y))
		ridge.append(Vector2(1120, 250))
		draw_colored_polygon(ridge, [B.BLUE.darkened(0.28), B.CYAN, B.TARN][layer])
	for i in 110:
		var x := rng.randf_range(0, 1120)
		var h := rng.randf_range(18, 55) + pow(absf(x - 560) / 560, 4) * 120
		draw_colored_polygon(
			[Vector2(x - 18, 240), Vector2(x, 240 - h), Vector2(x + 18, 240)], B.MIDNIGHT
		)
	draw_rect(Rect2(0, 228, 1120, 242), B.TARN)
	for y in [234, 254, 285, 329, 390, 465]:
		draw_line(Vector2(0, y), Vector2(1120, y), B.MIDNIGHT, 3)
		draw_line(Vector2(0, y + 2), Vector2(1120, y + 2), B.CYAN)
	for x in range(-900, 1000, 120):
		draw_line(Vector2(560 + x, 228), Vector2(560 + x * 1.8, 470), B.MIDNIGHT, 2)
	draw_set_transform(Vector2(560, 340), 0, Vector2(1, 0.38))
	for radius in [260, 249, 92, 81]:
		draw_arc(Vector2.ZERO, radius, 0, TAU, 96, B.BRASS, 3, true)
	for i in 12:
		var v := Vector2.RIGHT.rotated(i * TAU / 12)
		draw_colored_polygon(
			[v * 110, v * 170 + v.orthogonal() * 14, v * 231, v * 170 - v.orthogonal() * 14],
			B.BRASS.darkened(0.3)
		)
	draw_set_transform(Vector2.ZERO)
	for x in [43, 422, 698, 1077]:
		draw_rect(Rect2(x - 9, 175, 18, 61), B.MIDNIGHT)
		draw_rect(Rect2(x - 15, 172, 30, 8), B.BRASS)
		for radius in [42, 30, 18]:
			draw_circle(Vector2(x, 161), radius, Color("ffa95718"))
		draw_colored_polygon(
			[
				Vector2(x - 8, 170),
				Vector2(x - 10, 159),
				Vector2(x + 4, 137),
				Vector2(x + 10, 164),
				Vector2(x + 6, 170)
			],
			Color("ffca70")
		)
