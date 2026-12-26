@tool
extends Area2D

var opened := false

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("exits")

func open() -> void:
	opened = true # stays open after the button is released
	queue_redraw()

func has_player() -> bool:
	if not opened:
		return false
	for body in get_overlapping_bodies():
		if "input_prefix" in body:
			return true
	return false

# An arched doorway: closed at first, then open with stairs and warm light.
func _draw() -> void:
	var stone := Color("6a6370")
	draw_circle(Vector2(0, -74), 46, stone)
	draw_rect(Rect2(-46, -74, 92, 74), stone)
	var dark := Color("140f18")
	draw_circle(Vector2(0, -74), 36, dark)
	draw_rect(Rect2(-36, -74, 72, 74), dark)
	if not opened:
		var wood := Color("5a3a24")
		draw_circle(Vector2(0, -74), 36, wood)
		draw_rect(Rect2(-36, -74, 72, 74), wood)
		for x in [-18.0, 0.0, 18.0]:
			draw_line(Vector2(x, -104), Vector2(x, 0), Color("2a1a12"), 3.0)
		for y in [-70.0, -18.0]:
			draw_rect(Rect2(-36, y, 72, 8), Color("41434c"))
		draw_circle(Vector2(22, -40), 5, Color("d9a93f")) # handle
	else:
		draw_opening()
	draw_joints()

func draw_opening() -> void:
	draw_circle(Vector2(0, -74), 26, Color(1.0, 0.75, 0.35, 0.25))
	for i in 5:
		var width := 72.0 - i * 10.0
		draw_rect(Rect2(-width / 2, -11 * (i + 1), width, 10), Color(1.0, 0.75, 0.35, 0.2 + i * 0.13))

func draw_joints() -> void:
	# Joints between the arch stones.
	for i in 7:
		var direction := Vector2.LEFT.rotated(PI * i / 6.0)
		var center := Vector2(0, -74)
		draw_line(center + direction * 36, center + direction * 46, Color("2b2731"), 2.0)
