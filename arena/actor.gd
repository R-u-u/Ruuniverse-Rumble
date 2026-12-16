extends Node2D

var action := {}
var home: Vector2
var unit
var look: Dictionary
var facing: int
var tint: Color
var rig: Node2D
var state := "idle"
var started := -10.0
var hit_at := -10.0
var down_at := INF
var origin: Vector2
var destination: Vector2
var casting := false
var overlay_until := -INF
var sample_time := 0.0
var moving := false
const BAR_WIDTH = 84.0
const SHIELD_BLUE = Color("368aff")


func hp_width() -> float:
	return BAR_WIDTH * unit.hp_fraction()


func shield_width() -> float:
	if unit.shield() == 0:
		return 0.0
	return clampf(BAR_WIDTH * unit.shield() / unit.shield_cap(), 3.0, BAR_WIDTH)


func setup(fighter, slot: Vector2) -> void:
	unit = fighter
	unit.vitals_changed.connect(queue_redraw)
	home = slot
	position = slot
	facing = 1 if unit.side == 0 else -1
	tint = Color("68e3ff") if facing == 1 else Color("ff8d77")
	look = unit.stats.get("visual", {})
	$Pivot.scale = Vector2(facing, 1) * look.get("scale", 1.0)
	if look.has("rig"):
		rig = look.rig.instantiate()
	elif look.has("sprite"):
		rig = Sprite2D.new()
		rig.texture = look.sprite
		rig.offset.y = -rig.texture.get_height() * 0.5
	else:
		rig = preload("res://arena/dummy.gd").new()
		rig.tint = tint
	$Pivot.add_child(rig)
	$Pivot/Socket.position = look.get("socket", Vector2(24, -32))
	if look.has("attachment"):
		$Pivot/Socket.add_child(look.attachment.instantiate())


func begin(at: float, target, special: bool) -> void:
	if special and moving and at - started < 0.71:
		overlay_until = at + 0.30
		return
	started = at
	origin = position
	casting = special
	moving = not special and not look.get("ranged", false)
	destination = home
	if moving:
		destination = target.home - Vector2(facing * 62, 0)
		# Opposing runners meet between their slots instead of crossing.
		if (
			target.moving
			and at - target.started < 0.30
			and target.destination.distance_to(home) < 80
		):
			var middle := home.lerp(target.home, 0.5)
			destination = middle - Vector2(facing * 31, 0)
			target.destination = middle + Vector2(facing * 31, 0)


func impact(at: float, lethal: bool) -> void:
	hit_at = at
	if lethal:
		down_at = at


func sample(now: float) -> void:
	sample_time = now
	var age := now - started
	var hit := now - hit_at
	var phase := age
	var lean := 0.0
	if now >= down_at:
		state = "defeat"
		phase = now - down_at
		lean = -1.5 * smoothstep(0, 0.36, phase)
		modulate.a = 1.0 - smoothstep(0.35, 0.86, phase)
	elif age < 0.38:
		state = "cast" if casting else ("advance" if moving and age < 0.23 else "basic")
		position = origin.lerp(destination, smoothstep(0, 0.27, age))
		lean = -0.24 if casting else (0.34 if age > 0.22 else 0.13)
	elif age < 0.71 and moving:
		state = "return"
		phase -= 0.38
		position = destination.lerp(home, smoothstep(0, 0.33, phase))
	else:
		position = home
		state = "hit" if hit < 0.16 else "idle"
		phase = hit if state == "hit" else now
	var flash := 1.0 - smoothstep(0, 0.15, hit)
	$Pivot.position = Vector2(
		-flash * 7 * facing, -absf(sin(now * 3 + home.x)) * 2 if state == "idle" else 0.0
	)
	$Pivot.rotation = facing * (lean - 0.19 * flash)
	$Pivot.modulate = Color.WHITE * (1.0 + flash * 2)
	if rig.has_method("pose"):
		var clip = action.get("animation", "")
		rig.pose(clip if clip != "" and state in ["basic", "cast"] else state, phase)
	queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.28))
	draw_circle(Vector2.ZERO, 34, Color("080d2399"))
	draw_arc(Vector2.ZERO, 33, 0, TAU, 36, tint, 2)
	draw_set_transform(Vector2.ZERO)
	if overlay_until > sample_time:
		draw_arc(Vector2(0, -38), 34, 0, TAU, 36, Color("ffe69c"), 3, true)
	if unit.hp <= 0:
		return
	draw_rect(Rect2(-61, -113, 122, 32), Color("101729ef"))
	draw_string(ThemeDB.fallback_font, Vector2(-56, -91), unit.stats.title, 0, 30, 13, tint)
	draw_rect(Rect2(-28, -103, BAR_WIDTH, 11), Color("38425a"))
	draw_rect(Rect2(-28, -103, hp_width(), 11), tint)
	# The upper edge is reserved for shielding, leaving HP readable underneath.
	if unit.shield() > 0:
		draw_rect(Rect2(-28, -109, BAR_WIDTH, 5), Color("253c62"))
		draw_rect(Rect2(-28, -109, shield_width(), 5), SHIELD_BLUE)
		draw_string_outline(
			ThemeDB.fallback_font,
			Vector2(-38, -118),
			"Shield %d" % unit.shield(),
			0,
			-1,
			13,
			3,
			Color("102032")
		)
		draw_string(
			ThemeDB.fallback_font,
			Vector2(-38, -118),
			"Shield %d" % unit.shield(),
			0,
			-1,
			13,
			Color("88c8ff")
		)
	draw_rect(Rect2(-28, -88, BAR_WIDTH * unit.initiative_fraction(), 3), Color("ffda8c"))
	if not unit.effects.is_empty():
		var marks := PackedStringArray()
		for e in unit.effects:
			if e.type == "shield":
				continue
			marks.append(
				(
					("−" if e.get("harmful", false) or e.type == "dot" else "+")
					+ str({"hot": "Regen", "dot": "Burn"}.get(e.id, e.id))
				)
			)
		var y := -135 if unit.shield() > 0 else -118
		draw_string(
			ThemeDB.fallback_font, Vector2(-43, y), " ".join(marks), 0, 125, 13, Color("ffdf91")
		)
