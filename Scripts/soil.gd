@tool
extends Area2D

# Drop a seed here to plant it.

signal planted

var is_planted := false

func _physics_process(_delta: float) -> void:
	if Engine.is_editor_hint() or is_planted:
		return
	for body in get_overlapping_bodies():
		if body.is_in_group("seeds") and not body.held and body.is_on_floor():
			is_planted = true
			body.queue_free()
			queue_redraw()
			planted.emit()
			return

func _draw() -> void:
	draw_rect(Rect2(-40, -8, 80, 8), Color.SADDLE_BROWN)
	if is_planted:
		draw_line(Vector2(0, -8), Vector2(0, -28), Color.LIME_GREEN, 4)
		draw_circle(Vector2(8, -28), 7, Color.LIME_GREEN)
