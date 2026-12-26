extends RefCounted

# Dresses a room like the clock tower (tower.gd). broken = the future version.
# Decoration only: no collisions are added or changed.

const ART := "res://Sprites/tower/"
const MAIN := preload("res://Sprites/castle/main_lev_build.png")
const DECOR := preload("res://Sprites/castle/other_and_decorative.png")
static func apply(world: Node2D, broken: bool, floor_y := 584.0) -> void:
	# floor_y: 584 in level one, 400 in rooms 2 and 3 (the ones with a pit).
	var pit := floor_y < 500.0
	world.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	world.get_node("Background").hide()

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

	furnish(decor, broken, floor_y, pit)
	if broken:
		ruin(decor, floor_y, pit)
	dust(decor, broken)
	# One door per level: the exit itself stays locked until the button is pressed.
	for extra in ["Door", "Ceiling"]:
		if world.has_node(extra):
			world.get_node(extra).queue_free()
	if world.has_node("Bridge"):
		build_climb(world)
	stonework(world, broken)
	if world.has_node("ClockPlatform"):
		var lift: ColorRect = world.get_node("ClockPlatform/ColorRect")
		tiled(world.get_node("ClockPlatform"), MAIN, Rect2(1152, 48, 112, 16), lift.get_rect(), Color(2.6, 2.3, 2.4))

# Castle brick on every wall and floor, with a wooden beam along the top.
static func stonework(world: Node2D, broken: bool) -> void:
	for child in world.get_children():
		if not (child is StaticBody2D and "color" in child) or child.is_queued_for_deletion():
			continue
		var area := Rect2(-child.size / 2, child.size)
		child.color = Color("1a1620")
		tiled(child, MAIN, Rect2(1152, 80, 144, 112), area, Color(1.5, 1.7, 2.3) if broken else Color(2.6, 2.1, 1.9))
		tiled(child, MAIN, Rect2(1152, 48, 112, 16), Rect2(area.position, Vector2(area.size.x, minf(16.0, area.size.y))),
			Color(1.8, 2.0, 2.6) if broken else Color(3.2, 2.5, 2.0))

# Level 2: no pit and no tunnel. The ramp climbs from the ground to a high balcony.
static func build_climb(world: Node2D) -> void:
	add_wall(world, Vector2(0, 492), Vector2(560, 184)) # solid ground under the ramp
	add_wall(world, Vector2(532, 135), Vector2(504, 24)) # balcony, a hair below the bridge end so nobody catches on its edge
	world.get_node("Exit").position.y = 120.0
	if world.has_node("StompButton"):
		world.get_node("StompButton").position.y = 120.0

static func add_wall(world: Node2D, pos: Vector2, size: Vector2) -> void:
	var wall = preload("res://Scenes/wall.tscn").instantiate()
	wall.position = pos
	wall.size = size
	world.add_child(wall)
	# Keep it behind the players and objects.
	world.move_child(wall, world.get_node("Bridge").get_index())

# Repeats one piece of a sprite sheet (at 3x) to fill an area.
static func tiled(parent: Node, sheet: Texture2D, region: Rect2, area: Rect2, tint: Color) -> void:
	var y := area.position.y
	while y < area.end.y - 0.5:
		var x := area.position.x
		while x < area.end.x - 0.5:
			var cut := Vector2(minf(region.size.x, (area.end.x - x) / 3.0), minf(region.size.y, (area.end.y - y) / 3.0))
			piece(parent, sheet, Rect2(region.position, cut), Vector2(x, y), tint)
			x += region.size.x * 3.0
		y += region.size.y * 3.0

static func piece(parent: Node, sheet: Texture2D, region: Rect2, pos: Vector2, tint := Color.WHITE) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = sheet
	sprite.region_enabled = true
	sprite.region_rect = region
	sprite.centered = false
	sprite.scale = Vector2(3, 3)
	sprite.position = pos
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite

# Background furniture: tidy with torches in the past, abandoned in the future.
static func furnish(parent: Node, broken: bool, floor_y: float, pit: bool) -> void:
	var tint := Color(0.6, 0.65, 0.95) if broken else Color(1.15, 1.05, 1.0)
	for x in ([-650.0, -400.0, 400.0, 660.0] if pit else [-520.0, -160.0, 220.0, 580.0]):
		var banner := piece(parent, DECOR, Rect2(339, 16, 42, 80), Vector2(x - 63, floor_y - 500),
			Color(0.35, 0.55, 0.8) if broken else Color(1.3, 0.9, 0.9))
		if broken and x > 0:
			banner.rotation = 0.14
	var bookcase := piece(parent, DECOR, Rect2(16, 240, 48, 64), Vector2(-780, floor_y - 192), tint)
	var shelf := piece(parent, DECOR, Rect2(16, 64, 32, 64), Vector2(330 if pit else -300, floor_y - 192), tint)
	piece(parent, DECOR, Rect2(64, 112, 48, 16), Vector2(-440 if pit else 130, floor_y - 48), tint)
	if broken:
		bookcase.rotation = -0.09
		shelf.rotation = 0.12
		for x in ([-784.0, 280.0, 690.0] if pit else [-784.0, -90.0, 690.0]):
			piece(parent, DECOR, Rect2(16, 16, 31, 26), Vector2(x, floor_y - 580), Color(1, 1, 1, 0.6))
		piece(parent, DECOR, Rect2(96, 240, 32, 48), Vector2(560, floor_y - 144), tint)
	else:
		for x in ([-520.0, 540.0] if pit else [-340.0, 30.0, 400.0]):
			torch(parent, Vector2(x, floor_y - 260))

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
	var frames := SpriteFrames.new()
	for i in range(1, 5):
		frames.add_frame("default", load("res://Sprites/castle/torch-A-0%d.png" % i))
	frames.set_animation_speed("default", 8.0)
	var flame := AnimatedSprite2D.new()
	flame.sprite_frames = frames
	flame.scale = Vector2(4, 4)
	flame.position = pos
	flame.autoplay = "default"
	parent.add_child(flame)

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
