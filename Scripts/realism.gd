extends RefCounted
# Shared drawing helpers so props look solid and supported.

const WOOD := Color("4a2f20")
const WOOD_LIGHT := Color("6e4a30")
const IRON := Color("2e2c33")
const IRON_LIGHT := Color("6b6872")

# A new node that draws itself with the given function.
static func drawing(parent: Node, at: Vector2, paint: Callable) -> Node2D:
	var node := Node2D.new()
	node.position = at
	node.draw.connect(paint.bind(node))
	parent.add_child(node)
	return node

# Timber brackets under a ledge, or posts to the ground if floor_y is given.
static func supports(wall: Node2D, size: Vector2, floor_y := INF) -> void:
	var node := drawing(wall, Vector2.ZERO, func(n: Node2D):
		var under := size.y / 2
		n.draw_rect(Rect2(-size.x / 2, under, size.x, 6), WOOD)
		var posts := maxi(2, int(size.x / 180.0) + 1)
		for i in posts:
			var x: float = lerpf(-size.x / 2 + 12, size.x / 2 - 12, i / float(posts - 1))
			var side := 1.0 if x < 0 else -1.0
			var drop: float = 44.0 if floor_y == INF else floor_y - wall.position.y - under
			n.draw_rect(Rect2(x - 6, under, 12, drop), WOOD)
			n.draw_rect(Rect2(x - 6, under, 4, drop), WOOD_LIGHT)
			n.draw_line(Vector2(x, under + 40), Vector2(x + side * 36, under + 4), WOOD, 9.0)
			for y in [under + 8, under + 34]:
				n.draw_circle(Vector2(x, y), 2.5, IRON_LIGHT)
			if floor_y != INF:
				n.draw_rect(Rect2(x - 12, under + drop - 8, 24, 8), IRON))
	node.show_behind_parent = true

# An iron wall bracket that holds a torch.
static func sconce(parent: Node, at: Vector2) -> void:
	drawing(parent, at, func(n: Node2D):
		n.draw_rect(Rect2(-9, 14, 18, 44), IRON)
		for y in [20.0, 52.0]:
			n.draw_circle(Vector2(0, y), 3.0, IRON_LIGHT)
		n.draw_line(Vector2(0, 46), Vector2(0, 22), IRON_LIGHT, 4.0)
		n.draw_rect(Rect2(-14, 18, 28, 7), IRON_LIGHT))

# A fallen stone with an uneven shape, a lit top and a shadow.
static func rock(parent: Node, floor_point: Vector2, width: float, tone := Color("5a5468")) -> void:
	drawing(parent, floor_point, func(n: Node2D):
		var w := width / 2
		var h := width * 0.62
		n.draw_colored_polygon(PackedVector2Array([Vector2(-w * 1.3, 0), Vector2(0, -4), Vector2(w * 1.3, 0)]), Color(0, 0, 0, 0.45))
		n.draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.8, -h * 0.7), Vector2(-w * 0.2, -h),
				Vector2(w * 0.55, -h * 0.85), Vector2(w, -h * 0.3), Vector2(w * 0.8, 0)]), tone.darkened(0.25))
		n.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.8, -h * 0.7), Vector2(-w * 0.2, -h),
				Vector2(w * 0.55, -h * 0.85), Vector2(w * 0.1, -h * 0.55)]), tone.lightened(0.12)))

# A hole where bricks fell out: dark inside, broken bricks around the edge.
static func breach(parent: Node, at: Vector2, radius: float) -> void:
	drawing(parent, at, func(n: Node2D):
		var rng := RandomNumberGenerator.new()
		rng.seed = int(at.x * 13 + at.y)
		var edge := PackedVector2Array()
		for i in 14:
			edge.append(Vector2.from_angle(TAU * i / 14.0) * radius * rng.randf_range(0.65, 1.0) * Vector2(1.0, 0.75))
		n.draw_colored_polygon(edge, Color("0b0a12"))
		for point in edge:
			var brick := Rect2(point + Vector2(-11, -6), Vector2(rng.randf_range(16, 26), 11))
			n.draw_rect(brick, Color("2a2638"))
			n.draw_rect(Rect2(brick.position, Vector2(brick.size.x, 3)), Color("5a5470")))
