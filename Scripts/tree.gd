extends Node2D

# Grows in the future once the seed is planted in the past.
# Its origin is at floor level; branches can be jumped through from below.

# Each branch: x = offset from the trunk, y = height of its top above the floor.
const BRANCHES := [Vector2(-60, 128), Vector2(60, 208)]
const BRANCH_SIZE := Vector2(84, 16)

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
	var bark := Color("4a2f22")
	var light := Color("6b4530")
	# Tapered trunk with roots.
	draw_colored_polygon(PackedVector2Array([Vector2(-34, 0), Vector2(-14, -22), Vector2(-12, -140),
		Vector2(-7, -255), Vector2(7, -255), Vector2(13, -140), Vector2(16, -22), Vector2(36, 0)]), bark)
	for line in [[Vector2(-6, -12), Vector2(-4, -110)], [Vector2(5, -60), Vector2(3, -180)], [Vector2(-3, -150), Vector2(0, -230)]]:
		draw_line(line[0], line[1], light, 3.0)
	for branch in BRANCHES:
		var side := signf(branch.x)
		var end: float = branch.x + side * BRANCH_SIZE.x / 2
		var top: float = -branch.y
		# A limb with a flat top, so players can see where to stand.
		draw_colored_polygon(PackedVector2Array([Vector2(0, top), Vector2(end, top),
			Vector2(end - side * 8, top + 10), Vector2(0, top + 34)]), bark)
		draw_line(Vector2(0, top + 3), Vector2(end, top + 3), light, 4.0)
		leaves(Vector2(end + side * 6, top + 14), 14.0)
	leaves(Vector2(0, -282), 34.0)

func leaves(center: Vector2, radius: float) -> void:
	var offsets := [Vector2(-1, 0.3), Vector2(1, 0.2), Vector2(-0.5, -0.6), Vector2(0.55, -0.55), Vector2(0, 0.1)]
	var greens := [Color("1f4d2b"), Color("26592f"), Color("2f6b36"), Color("3b7d3f"), Color("47904a")]
	for i in offsets.size():
		draw_circle(center + offsets[i] * radius, radius, greens[i])
