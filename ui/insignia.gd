extends "res://ui/mark.gd"


# Simple silhouettes for navigation. Imported item art takes precedence.
func _init(symbol: String, color: Color, key: String):
	super("items", 0, color, key)
	kind = symbol


func shape(coords: Array, color: Color):
	var points = PackedVector2Array()
	for i in range(0, coords.size(), 2):
		points.append(Vector2(coords[i], coords[i + 1]))
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, color, 1.2, true)


func _draw():
	if asset:
		super()
		return
	var r = minf(size.x, size.y) * 0.5
	draw_set_transform(size * 0.5, 0, Vector2.ONE * r / 50)
	var dark = ink.darkened(0.68)
	draw_circle(Vector2.ZERO, 48, B.BLACKWOOD)
	draw_arc(Vector2.ZERO, 46, 0, TAU, 72, dark, 2, true)
	draw_arc(Vector2.ZERO, 46, -2.2, -0.94, 24, ink, 2, true)
	draw_arc(Vector2.ZERO, 46, 0.94, 2.2, 24, ink, 2, true)
	var bright = ink.lerp(B.IVORY, 0.47)
	match kind:
		"weapon", "attack":
			shape([-27, 22, 19, -24, 27, -27, 24, -16, -22, 28], ink)
			shape([-14, 10, 19, -24, 27, -27, -11, 13], bright)
			shape([-28, 3, -20, 4, -4, 20, -3, 28], bright)
			diamond(Vector2(-24, 24), 5, bright, true)
		"head", "defense":
			shape(
				[
					-23,
					-7,
					-16,
					-22,
					0,
					-28,
					16,
					-22,
					23,
					-7,
					19,
					19,
					8,
					25,
					9,
					4,
					18,
					-4,
					5,
					-1,
					0,
					13,
					-5,
					-1,
					-18,
					-4,
					-9,
					4,
					-8,
					25,
					-19,
					19
				],
				ink
			)
			shape([-4, -25, 0, -33, 4, -25, 0, 5], bright)
		"body":
			shape(
				[
					-30,
					-12,
					-23,
					-22,
					-11,
					-25,
					0,
					-13,
					11,
					-25,
					23,
					-22,
					30,
					-12,
					18,
					-6,
					14,
					19,
					0,
					27,
					-14,
					19,
					-18,
					-6
				],
				ink
			)
			shape([-16, -11, 0, 0, 16, -11, 10, 15, 0, 22, -10, 15], dark)
			diamond(Vector2(0, 5), 7, bright, true)
		"hands":
			shape(
				[
					-13,
					28,
					-12,
					16,
					-24,
					2,
					-25,
					-11,
					-18,
					-12,
					-12,
					-2,
					-13,
					-23,
					-7,
					-24,
					-5,
					-10,
					-4,
					-30,
					2,
					-30,
					4,
					-10,
					6,
					-26,
					12,
					-25,
					12,
					-7,
					16,
					-19,
					22,
					-18,
					19,
					2,
					12,
					16,
					14,
					28
				],
				ink
			)
			draw_line(Vector2(-14, 16), Vector2(14, 16), dark, 4)
			diamond(Vector2(2, 3), 7, bright, true)
		"footwear", "speed":
			shape([-20, -25, 8, -25, 1, 4, 11, 11, 27, 15, 29, 24, -18, 24, -19, 8, -12, 2], ink)
			shape([-23, -25, 14, -27, 9, -17, -21, -16], bright)
			draw_line(Vector2(-20, 19), Vector2(28, 19), dark, 3)
			for i in 3:
				draw_line(Vector2(-24, -10 + i * 6), Vector2(-5, -10 + i * 6), bright, 2, true)
		"hp":
			shape(
				[
					0,
					25,
					-25,
					0,
					-27,
					-13,
					-18,
					-22,
					-9,
					-22,
					0,
					-13,
					9,
					-22,
					18,
					-22,
					27,
					-13,
					25,
					0
				],
				ink
			)
			draw_line(Vector2(-12, -3), Vector2(12, -3), dark, 4)
			draw_line(Vector2(0, -15), Vector2(0, 9), dark, 4)
		_:
			draw_arc(Vector2(0, -16), 11, 0, TAU, 40, ink, 3, true)
			diamond(Vector2(0, 7), 23, ink, true)
			diamond(Vector2(0, 7), 16, dark, true)
			diamond(Vector2(0, 7), 9, bright, true)
