@tool
extends "res://Scripts/wall.gd"

func set_open(value: bool) -> void:
	for child in get_children():
		if child is CollisionShape2D:
			child.set_deferred("disabled", value)
	modulate.a = 0.2 if value else 1.0
