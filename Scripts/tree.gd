extends Node2D

# Grows in the future once the seed is planted in the past.
# Its origin is at floor level; branches can be jumped through from below.

# Each branch: x = offset from the trunk, y = height of its top above the floor.
const BRANCHES := [Vector2(-60, 128), Vector2(60, 208)]
const BRANCH_SIZE := Vector2(110, 16)

var grown := false

func grow() -> void:
	if grown:
		return
	grown = true
	for branch in BRANCHES:
		var body := StaticBody2D.new()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = BRANCH_SIZE
		collision.shape = shape
		collision.one_way_collision = true
		body.position = Vector2(branch.x, -branch.y + BRANCH_SIZE.y / 2)
		body.add_child(collision)
		add_child(body)
	queue_redraw()

func _draw() -> void:
	if not grown:
		return
	draw_rect(Rect2(-12, -250, 24, 250), Color.SADDLE_BROWN)
	for branch in BRANCHES:
		draw_rect(Rect2(Vector2(branch.x - BRANCH_SIZE.x / 2, -branch.y), BRANCH_SIZE), Color.PERU)
	draw_circle(Vector2(0, -270), 46, Color.FOREST_GREEN)
