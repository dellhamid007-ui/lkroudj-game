@tool
extends StaticBody2D

@export var size := Vector2(200, 32):
	set(value):
		size = value
		queue_redraw()

@export var color := Color.SLATE_GRAY:
	set(value):
		color = value
		queue_redraw()

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)

func _draw() -> void:
	draw_rect(Rect2(-size / 2, size), color)
