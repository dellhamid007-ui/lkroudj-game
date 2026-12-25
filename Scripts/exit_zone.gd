@tool
extends Area2D

func has_player() -> bool:
	for body in get_overlapping_bodies():
		if "input_prefix" in body:
			return true
	return false

func _draw() -> void:
	draw_rect(Rect2(-36, -96, 72, 96), Color(1.0, 0.9, 0.4, 0.55))
	draw_rect(Rect2(-36, -96, 72, 96), Color.GOLD, false, 4.0)
