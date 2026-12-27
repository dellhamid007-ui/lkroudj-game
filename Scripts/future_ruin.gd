extends Node2D
# Extra cracks and rubble for the broken (future) side. Drawing only, no collisions.

var floor_y := 600.0
var cracks: Array[Vector2] = [] # where each crack starts
var piles: Array[float] = []    # x of each rubble pile on the floor

static func add(world: Node2D, floor_at: float, crack_starts: Array[Vector2], rubble_at: Array[float]) -> Node2D:
	var ruin: Node2D = load("res://Scripts/future_ruin.gd").new()
	ruin.floor_y = floor_at
	ruin.cracks = crack_starts
	ruin.piles = rubble_at
	world.add_child(ruin)
	return ruin

func _draw() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 7 # the same ruins every time
	for start in cracks:
		var point := start
		for step in 7:
			var next := point + Vector2(random.randf_range(-26, 26), random.randf_range(14, 30))
			var width := 5.0 - step * 0.5
			draw_line(point, next, Color("0b0a12"), width)
			draw_line(point + Vector2(width, 0), next + Vector2(width, 0), Color(0.6, 0.65, 0.9, 0.25), 1.0)
			if step % 3 == 1: # a side branch
				draw_line(next, next + Vector2(random.randf_range(-34, 34), 12), Color("0b0a12"), 2.0)
			point = next
	for x in piles:
		for i in 9:
			var size := random.randf_range(8, 22)
			var at := Vector2(x + random.randf_range(-34, 34), floor_y)
			var stone := PackedVector2Array([at + Vector2(-size, 0), at + Vector2(-size * 0.5, -size * 0.8),
					at + Vector2(size * 0.4, -size * random.randf_range(0.6, 1.0)), at + Vector2(size, 0)])
			draw_colored_polygon(stone, Color("6b6482").darkened(random.randf_range(0.0, 0.45)))
			draw_line(stone[1], stone[2], Color("a49dc0"), 2.0)
