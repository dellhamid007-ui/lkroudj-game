@tool
extends "res://Scripts/wall.gd"

# Looks like a locked wooden door. The collision still reaches the ceiling,
# so it cannot be jumped over.

var opened := false

func set_open(value: bool) -> void:
	opened = value
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", value)
	queue_redraw()

func _draw() -> void:
	var floor_y := size.y / 2
	var stone := Color("6a6370")
	# Stone frame with an arched top.
	draw_circle(Vector2(0, floor_y - 122), 54, stone)
	draw_rect(Rect2(-54, floor_y - 122, 108, 122), stone)
	var wood := Color("120f1a") if opened else Color("5a3a24")
	draw_circle(Vector2(0, floor_y - 122), 44, wood)
	draw_rect(Rect2(-44, floor_y - 122, 88, 122), wood)
	if opened:
		draw_rect(Rect2(-44, floor_y - 122, 14, 122), Color("5a3a24")) # the door, swung aside
		return
	for x in [-22.0, 0.0, 22.0]:
		draw_line(Vector2(x, floor_y - 156), Vector2(x, floor_y), Color("382318"), 3.0)
	for y in [115.0, 28.0]:
		draw_rect(Rect2(-44, floor_y - y, 88, 9), Color("41434c"))
	# Padlock.
	draw_arc(Vector2(0, floor_y - 74), 10, PI, TAU, 16, Color("c9ced6"), 4.0)
	draw_rect(Rect2(-15, floor_y - 74, 30, 25), Color("d9a93f"))
	draw_circle(Vector2(0, floor_y - 64), 4, Color("2b2731"))
	draw_rect(Rect2(-2, floor_y - 64, 4, 9), Color("2b2731"))
