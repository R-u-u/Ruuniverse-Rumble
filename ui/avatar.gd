extends Control

var tint: Color
var slot: int

func _draw() -> void:
	draw_circle(Vector2(36,36), 36, Color("101827"))
	draw_arc(Vector2(36,36), 33, 0, TAU, 64, tint.darkened(0.5), 2, true)
	draw_colored_polygon(PackedVector2Array([
		Vector2(14,26), Vector2(24,17), Vector2(48,17), Vector2(58,26),
		Vector2(54,48), Vector2(42,56), Vector2(30,56), Vector2(18,48)]), tint)
	draw_rect(Rect2(19,29,34,13), Color("142032"))
	for x in [24,41]:
		draw_rect(Rect2(x,33,7,5), Color.WHITE)
	for i in slot:
		draw_rect(Rect2(36-slot*4+i*8,47,4,4), Color("142032"))
