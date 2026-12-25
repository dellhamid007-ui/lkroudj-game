@tool
extends "res://Scripts/box.gd"

# A seed is carried like a box, but it is smaller and can be planted.

func _ready() -> void:
	super()
	if not Engine.is_editor_hint():
		add_to_group("seeds")
		_ignore_players.call_deferred()

# Without this, a player standing next to the seed shoves it into the floor.
func _ignore_players() -> void:
	for node in get_parent().get_children():
		if "input_prefix" in node:
			add_collision_exception_with(node)

func _draw() -> void:
	draw_circle(Vector2.ZERO, 12, Color.GOLD)
	draw_circle(Vector2(0, -12), 5, Color.LIME_GREEN)
