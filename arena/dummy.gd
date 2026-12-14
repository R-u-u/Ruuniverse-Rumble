extends Node2D

var tint: Color
var stride := 0.0
var reach := 0.0

func pose(state: String, age: float) -> void:
	stride = sin(age*40)*8 if state in ["advance","return"] else 0.0
	reach = 15.0 if state == "basic" else 0.0
	queue_redraw()

func _draw() -> void:
	var dark := Color("161d33")
	for side in [-1,1]:
		var foot := Vector2(side*(11+stride),-5)
		draw_line(Vector2(0,-25),foot,dark,11,true)
		draw_circle(foot,5,tint)
	draw_colored_polygon([Vector2(-16,-43),Vector2(14,-43),Vector2(10,-20),Vector2(-11,-20)],tint.darkened(0.22))
	draw_line(Vector2(-13,-37),Vector2(-23,-23),dark,9,true)
	draw_line(Vector2(9,-38),Vector2(23+reach,-32),dark,10,true)
	draw_circle(Vector2(23+reach,-32),6,tint)
	draw_circle(Vector2(0,-56),18,dark)
	draw_circle(Vector2(0,-57),15,tint)
	draw_rect(Rect2(-6,-61,23,10),dark)
	draw_rect(Rect2(1,-58,12,3),Color.WHITE)
	draw_line(Vector2(-12,-42),Vector2(-33,-49+stride),tint,6,true)
