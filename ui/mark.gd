extends Control

const B = preload("res://ui/boreal.gd")
var kind: String
var amount: int
var ink: Color
var asset: Texture2D


func _init(style: String, n: int, color: Color, key: String):
	mouse_filter = MOUSE_FILTER_IGNORE
	kind = style
	amount = n
	ink = color
	if not key.is_empty():
		asset = B.texture(style, key)
	if style == "ornaments":
		kind = key


func diamond(p: Vector2, r: float, color: Color, filled: bool):
	var path = PackedVector2Array(
		[
			p + Vector2.UP * r,
			p + Vector2.RIGHT * r,
			p + Vector2.DOWN * r,
			p + Vector2.LEFT * r,
			p + Vector2.UP * r
		]
	)
	if filled:
		draw_colored_polygon(path, color)
	else:
		draw_polyline(path, color, 1.3, true)


func line(points: Array, color: Color):
	draw_polyline(PackedVector2Array(points), color, 2, true)


func _draw():
	var c = size * 0.5
	if asset:
		var dim = asset.get_size()
		dim *= minf(size.x / dim.x, size.y / dim.y)
		draw_texture_rect(asset, Rect2(c - dim * 0.5, dim), false)
		return
	if kind == "sky":
		# Static compass lines, drawn once behind the hub title.
		var rng = RandomNumberGenerator.new()
		rng.seed = 66
		for i in 94:
			var p = Vector2(rng.randf_range(0, size.x), rng.randf_range(0, size.y))
			if absf(p.x - c.x) > 302:
				diamond(p, rng.randf_range(0.6, 2.4), Color(ink, 0.55), true)
		for side in [-1, 1]:
			var p = c + Vector2(391 * side, 0)
			for r in [56, 65]:
				draw_arc(p, r, 0, TAU, 80, Color(B.CYAN, 0.75), 1, true)
			for i in 12:
				var dir = Vector2.RIGHT.rotated(i * TAU / 12)
				draw_line(p + dir * 52, p + dir * 69, B.CYAN, 1, true)
			for i in 4:
				var dir = Vector2.RIGHT.rotated(i * PI / 2)
				draw_colored_polygon(
					[p + dir * 45, p + dir.orthogonal() * 8, p - dir.orthogonal() * 8],
					Color(ink, 0.76)
				)
			diamond(p, 13, B.MIDNIGHT, true)
			diamond(p, 6, ink, true)
		return
	if kind == "prestige":
		for i in 6:
			var p = Vector2((i + 0.5) * size.x / 6, c.y)
			var col = B.BRASS if amount > i else B.ASH.darkened(0.42)
			diamond(p, 5, col, amount > i)
			if i in [2, 5]:
				diamond(p, 8, col, false)
		return
	if kind == "stars":
		for i in amount:
			var p = c + Vector2((i - (amount - 1) * 0.5) * 17, 0)
			var vertices = PackedVector2Array()
			for j in 10:
				vertices.append(p + Vector2.UP.rotated(j * PI / 5) * (8 if j % 2 == 0 else 3.8))
			draw_colored_polygon(vertices, ink)
		return
	if kind == "rule":
		for side in [-1, 1]:
			draw_line(c + Vector2(side * 14, 0), c + Vector2(side * c.x, 0), ink, 1)
		diamond(c, 6, ink, true)
		return
	var scale_factor = minf(size.x, size.y) / 100
	draw_set_transform(c, 0, Vector2.ONE * scale_factor)
	draw_circle(
		Vector2.ZERO,
		46,
		B.BLACKWOOD if kind in ["portraits", "illustrations", "items", "materials"] else B.MIDNIGHT
	)
	draw_arc(Vector2.ZERO, 45, 0, TAU, 90, ink, 1.3, true)
	draw_arc(Vector2.ZERO, 39, 0.22, PI - 0.22, 45, ink, 1, true)
	diamond(Vector2(0, -45), 4, ink, true)
	match kind:
		"portraits", "illustrations":
			# Neutral mantle silhouette. The same outline is used for every hero.
			draw_circle(Vector2(0, -10), 19, ink)
			draw_colored_polygon(
				[Vector2(-19, -10), Vector2(19, -10), Vector2(22, 15), Vector2(-22, 15)], ink
			)
			draw_colored_polygon(
				[
					Vector2(0, -21),
					Vector2(14, -10),
					Vector2(11, 1),
					Vector2(0, 10),
					Vector2(-11, 1),
					Vector2(-14, -10)
				],
				B.BLACKWOOD
			)
			draw_colored_polygon(
				[
					Vector2(-32, 16),
					Vector2(-19, 6),
					Vector2(0, 14),
					Vector2(19, 6),
					Vector2(32, 16),
					Vector2(20, 28),
					Vector2(0, 34),
					Vector2(-20, 28)
				],
				ink.darkened(0.36)
			)
			diamond(Vector2(0, 18), 7, B.BLACKWOOD, true)
			diamond(Vector2(0, 18), 4, B.IVORY, true)
		"currencies":
			match amount:
				0:
					draw_circle(Vector2.ZERO, 21, ink, false, 5, true)
				1:
					diamond(Vector2.ZERO, 23, ink, true)
				2:
					draw_colored_polygon(
						[
							Vector2(0, -29),
							Vector2(18, 6),
							Vector2(12, 20),
							Vector2(-12, 20),
							Vector2(-18, 6)
						],
						ink
					)
				3:
					for i in [-1, 1]:
						diamond(Vector2(10 * i, 0), 17, ink, true)
		"Heroes":
			draw_circle(Vector2(0, -8), 13, ink)
			draw_arc(Vector2(0, 29), 23, PI + 0.2, TAU - 0.2, 38, ink, 5, true)
			diamond(Vector2(0, 19), 5, ink, true)
		"Party":
			for i in [-1, 1, 0]:
				var p = Vector2(i * 17, -6 - abs(i) * 7)
				draw_circle(p, 8, ink)
				draw_arc(p + Vector2(0, 25), 11, PI, TAU, 28, ink, 3, true)
		"Inventory":
			line(
				[
					Vector2(-23, 17),
					Vector2(-23, -12),
					Vector2(-16, -19),
					Vector2(16, -19),
					Vector2(23, -12),
					Vector2(23, 17),
					Vector2(-23, 17)
				],
				ink
			)
			draw_line(Vector2(-23, -3), Vector2(23, -3), ink, 2)
			diamond(Vector2(0, -2), 6, ink, true)
		"Combat Arena":
			for i in [-1, 1]:
				draw_line(Vector2(i * 21, 21), Vector2(-i * 21, -21), ink, 4, true)
				draw_line(Vector2(i * 5, 20), Vector2(i * 20, 5), ink, 3, true)
		_:
			diamond(Vector2.ZERO, 25, ink, false)
			diamond(Vector2.ZERO, 13, ink, true)
