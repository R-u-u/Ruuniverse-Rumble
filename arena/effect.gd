extends Node2D

var tint: Color
var progress: float
var kind: String

func sample(mode: String, fraction: float, color: Color) -> void:
	kind = mode
	progress = fraction
	tint = color
	queue_redraw()

func _draw() -> void:
	if kind == "impact":
		for i in 8:
			var v := Vector2.RIGHT.rotated(i*TAU/8)
			draw_line(v*progress*40,v*(15+progress*32),tint,3*(1-progress),true)
	elif kind == "spell":
		draw_arc(Vector2.ZERO,17,0,TAU,32,tint,3,true)
		draw_circle(Vector2.ZERO,11,tint)
	else:
		draw_line(Vector2(-35,0),Vector2.ZERO,tint,5,true)
		draw_circle(Vector2.ZERO,6,tint)
	draw_circle(Vector2.ZERO,4,Color.WHITE)
