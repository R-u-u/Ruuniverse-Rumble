extends Node2D

const CONTACT = 0.30
@export var background: Texture2D
@export var slots: Array[Vector2] = [
	Vector2(350, 344), Vector2(155, 268), Vector2(175, 427), Vector2(457, 244), Vector2(475, 446)
]
var actors := {}
var effects := []
var numbers := []
var clock := 0.0


func bind(battle) -> void:
	$Backdrop.background = background
	$Backdrop.queue_redraw()
	var count := [0, 0]
	for unit in battle.units:
		var point := slots[count[unit.side]]
		count[unit.side] += 1
		if unit.side == 1:
			point.x = 1120 - point.x
		var actor = preload("res://arena/actor.tscn").instantiate()
		$Actors.add_child(actor)
		actor.setup(unit, point)
		actors[unit] = actor
	battle.action_started.connect(on_action)
	battle.struck.connect(on_strike)
	battle.changed.connect(on_change)
	battle.blocked.connect(on_block)


func on_block(at: float, target, amount: int) -> void:
	render_at(at)
	var actor = actors[target]
	var tag := number(0, actor.position + Vector2(-145, -66))
	tag.text = "Block %d" % amount
	tag.add_theme_font_size_override("font_size", 18)
	tag.add_theme_color_override("font_color", Color("88c8ff"))


func on_action(at: float, source, target, slot: String) -> void:
	render_at(at)
	var actor = actors[source]
	actor.action = source.skills[slot]
	actor.begin(at, actors[target], slot != "basic")
	actor.sample(at)


func on_change(at: float, target, amount: int) -> void:
	render_at(at)
	var actor = actors[target]
	effects.append(
		{
			"at": at,
			"victim": actor,
			"lethal": target.hp == 0,
			"amount": -amount,
			"mode": "change",
			"landed": false,
			"fx": null
		}
	)


func on_strike(at: float, source, target, amount: int, special: bool) -> void:
	render_at(at)
	var actor = actors[source]
	var victim = actors[target]
	var mode := "spell" if special else ("projectile" if not actor.moving else "melee")
	var scene = actor.action.get("visual")
	if not scene:
		scene = actor.look.get("effect")
	var fx = scene.instantiate() if scene else preload("res://arena/effect.gd").new()
	add_child(fx)
	fx.visible = false
	effects.append(
		{
			"at": at,
			"actor": actor,
			"victim": victim,
			"lethal": target.hp == 0,
			"amount": amount,
			"mode": mode,
			"fx": fx,
			"color": actor.look.get("color", actor.tint),
			"landed": false
		}
	)
	render_at(at)


func number(amount: int, point: Vector2) -> Label:
	var label := Label.new()
	label.text = "%+d" % amount
	label.add_theme_color_override("font_color", Color("64ffb3") if amount > 0 else Color("ffb09b"))
	label.add_theme_color_override("font_outline_color", Color("15182e"))
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_font_size_override("font_size", 24)
	add_child(label)
	label.position = point
	numbers.append({"label": label, "at": clock, "point": point})
	return label


func sample_actors(at: float) -> void:
	for actor in actors.values():
		actor.sample(at)


func render_at(now: float) -> void:
	clock = now
	# Sample contact at its exact time even if one frame crosses several hits.
	for event in effects:
		var contact: float = event.at + CONTACT
		if not event.landed and now >= contact:
			sample_actors(contact)
			event.landed = true
			if event.amount > 0:
				event.victim.impact(contact, event.lethal)
			event.point = event.victim.position + Vector2(0, -40)
			var offset := 0
			for other in effects:
				if (
					other != event
					and other.landed
					and other.victim == event.victim
					and contact - other.at - CONTACT < 0.45
				):
					offset += 1
			event.anchor = event.point + Vector2(68, -43 - 29 * offset)
			if event.amount != 0:
				number(-event.amount, event.anchor)
				numbers.back().at = contact
	sample_actors(now)
	for item in numbers.duplicate():
		var age: float = now - item.at
		if age >= 0.85:
			item.label.queue_free()
			numbers.erase(item)
		else:
			item.label.position = item.point - Vector2(0, age * 64)
			item.label.modulate.a = 1 - smoothstep(0.43, 0.85, age)
	for event in effects.duplicate():
		var age: float = now - event.at
		var t := age - CONTACT
		if event.mode == "change":
			if event.landed:
				effects.erase(event)
			continue
		var fx = event.fx
		if t >= 0.85:
			fx.queue_free()
			effects.erase(event)
		elif event.landed:
			fx.visible = t < 0.21
			fx.position = event.point
			if fx.visible:
				fx.sample("impact", t / 0.21, event.color)
		elif event.mode != "melee":
			var start := to_local(event.actor.get_node("Pivot/Socket").global_position)
			var end: Vector2 = event.victim.position + Vector2(0, -38)
			fx.visible = true
			fx.position = start.lerp(end, age / CONTACT)
			fx.rotation = (end - start).angle()
			fx.sample(event.mode, age / CONTACT, event.color)
