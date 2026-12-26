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

# An acorn with a small sprout and a faint glow.
func _draw() -> void:
	draw_circle(Vector2.ZERO, 20, Color(0.7, 1.0, 0.4, 0.18))
	draw_colored_polygon(PackedVector2Array([Vector2(-9, -4), Vector2(9, -4), Vector2(7, 6), Vector2(0, 12), Vector2(-7, 6)]), Color("a86b32"))
	draw_line(Vector2(-4, -1), Vector2(-3, 6), Color("d49a58"), 2.0)
	draw_rect(Rect2(-11, -9, 22, 6), Color("5a3a24"))
	draw_line(Vector2(0, -9), Vector2(2, -17), Color("4f7d32"), 3.0)
	draw_circle(Vector2(6, -17), 4, Color("7cc24a"))
