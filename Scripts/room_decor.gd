extends RefCounted

# Dresses a room like the clock tower (tower.gd). broken = the future version.
# Decoration only: no collisions are added or changed.

const ART := "res://Sprites/tower/"
static func apply(world: Node2D, broken: bool, floor_y := 584.0) -> void:
	# floor_y: 584 in level one, 400 in rooms 2 and 3 (the ones with a pit).
	var pit := floor_y < 500.0
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.get_node("Background").hide()

	# Paint the walls and ledges like old wood. The door keeps its own colour.
	for child in world.get_children():
		if child is StaticBody2D and child.name != "Door" and "color" in child:
			child.color = Color("2e2426") if broken else Color("5a3a28")

	var decor := Node2D.new()
	world.add_child(decor)
	world.move_child(decor, 0)

	var back := ColorRect.new()
	back.position = Vector2(-1400, -1200)
	back.size = Vector2(2800, 2400)
	back.color = Color("17141f")
	decor.add_child(back)

	# The same wall picture as the tower, stacked to fill the tall room.
	var tint := Color(0.5, 0.55, 0.75) if broken else Color.WHITE
	for row in [1, 2]:
		var wall := picture(decor, "wall", Vector2(-800, floor_y - 600.0 * row), Vector2(4, 4))
		wall.region_enabled = true
		wall.region_rect = Rect2(0, 0, 400, 150)
		wall.modulate = tint

	if broken:
		ruin(decor, floor_y, pit)
	else:
		for x in ([-650.0, -420.0, 370.0, 640.0] if pit else [-500.0, -140.0, 220.0, 580.0]):
			torch(decor, Vector2(x, floor_y - 308))
		picture(decor, "barrel", Vector2(-740 if pit else -260, floor_y - 123), Vector2(3, 3)).modulate = Color(1.35, 1.2, 1.1)
		picture(decor, "sack", Vector2(-690 if pit else -195, floor_y - 126), Vector2(3, 3)).modulate = Color(1.35, 1.2, 1.1)

	dust(decor, broken)
	if world.has_node("Bridge") and world.has_node("Ceiling"):
		stone_vault(world, broken)

# The block over the bridge must stay: without it players jump the rotten planks.
# It becomes stonework, placed just above head height.
static func stone_vault(world: Node2D, broken: bool) -> void:
	var ceiling: Node2D = world.get_node("Ceiling")
	var shape := world.get_node("Player").get_node("CollisionShape2D").shape as RectangleShape2D
	var half: Vector2 = ceiling.size / 2
	ceiling.position.y = 400.0 - shape.size.y - 8.0 - half.y
	ceiling.color = Color("2a2833") if broken else Color("5c5560")
	for row in int(ceiling.size.y / 40):
		var y := half.y - 40.0 * (row + 1)
		var x := -half.x + (40.0 if row % 2 else 0.0)
		while x < half.x:
			var brick := ColorRect.new()
			brick.position = Vector2(x + 2, y + 2)
			brick.size = Vector2(minf(76.0, half.x - x - 4), 36)
			brick.color = Color("3a3745") if broken else Color("77707a")
			# A few stones are missing in the future.
			if not (broken and (row * 7 + int(x / 80)) % 9 == 0):
				ceiling.add_child(brick)
			x += 80.0

static func picture(parent: Node, file: String, pos: Vector2, size: Vector2) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + file + ".png")
	sprite.centered = false
	sprite.position = pos
	sprite.scale = size
	parent.add_child(sprite)
	return sprite

static func torch(parent: Node, pos: Vector2) -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 0.55, 0.2, 0.35))
	gradient.set_color(1, Color(1.0, 0.55, 0.2, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var light := Sprite2D.new()
	light.texture = texture
	light.position = pos + Vector2(0, -20)
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = additive
	parent.add_child(light)
	picture(parent, "torch_lit", pos - Vector2(84, 87), Vector2(3.5, 3.5))

# Holes, cracks and fallen objects for the future.
static func ruin(parent: Node, floor_y: float, pit: bool) -> void:
	for center in [Vector2(-520, 160), Vector2(120, -120), Vector2(520, 440)]:
		var hole := Polygon2D.new()
		hole.position = center
		hole.color = Color("0b0a12")
		hole.polygon = PackedVector2Array([
			Vector2(-70, -20), Vector2(-30, -62), Vector2(8, -40), Vector2(52, -55),
			Vector2(72, 4), Vector2(38, 30), Vector2(46, 66), Vector2(-12, 48), Vector2(-58, 54)])
		parent.add_child(hole)
	for start in [Vector2(-700, -40), Vector2(-250, 120), Vector2(250, 60), Vector2(640, -200)]:
		var crack := Line2D.new()
		crack.width = 4.0
		crack.default_color = Color("120f1a")
		crack.points = PackedVector2Array([
			start, start + Vector2(26, 44), start + Vector2(6, 90),
			start + Vector2(40, 140), start + Vector2(30, 190)])
		parent.add_child(crack)
	var barrel := picture(parent, "barrel", Vector2(-700 if pit else -180, floor_y - 40), Vector2(3, 3))
	barrel.centered = true
	barrel.rotation = 1.6
	barrel.modulate = Color(0.7, 0.7, 0.9)
	var crate := picture(parent, "crate", Vector2(360 if pit else 160, floor_y - 30), Vector2(2.6, 2.6))
	crate.centered = true
	crate.rotation = 0.4
	crate.modulate = Color(0.8, 0.75, 0.9)

static func dust(parent: Node, broken: bool) -> void:
	var particles := CPUParticles2D.new()
	particles.position = Vector2(0, 250)
	particles.amount = 140 if broken else 60
	particles.lifetime = 8.0
	particles.preprocess = 8.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(800, 330)
	particles.gravity = Vector2(0, 6) if broken else Vector2(0, -3)
	particles.spread = 180.0
	particles.initial_velocity_min = 3.0
	particles.initial_velocity_max = 12.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 4.0
	particles.color = Color(0.7, 0.75, 0.9, 0.3) if broken else Color(1.0, 0.85, 0.6, 0.3)
	parent.add_child(particles)
