extends RefCounted
# The extra effects, added to each world by fx.gd: ambient occlusion, soft
# shadows, mist, embers, noise on the walls, characters and the colour grade.
# Visual only: no collisions change.

const SURFACE := preload("res://shaders/surface.gdshader")
const CHARACTER := preload("res://shaders/character.gdshader")
const FOG := preload("res://shaders/fog.gdshader")
const Motion := preload("res://Scripts/motion.gd")

const COLD := Color(0.90, 0.97, 1.12) # the future
const WARM := Color(1.10, 1.00, 0.90) # the past
const NIGHT := Color(0.95, 0.98, 1.08)

static func dress_world(world: Node, side: String) -> void:
	walls(world, side)
	characters(world)
	surfaces(world)

# side is "future", "past" or "" (both times in one picture).
static func walls(world: Node, side: String) -> void:
	for body in world.get_children():
		if not body is StaticBody2D or body.is_queued_for_deletion() or body.rotation != 0.0:
			continue
		var script: Script = body.get_script()
		if script and script.resource_path.ends_with("door.gd"):
			continue
		for shape in body.get_children():
			if not (shape is CollisionShape2D and shape.shape is RectangleShape2D):
				continue
			var size: Vector2 = shape.shape.size
			var area := Rect2(shape.position - size / 2.0, size)
			var top: float = body.position.y + area.position.y
			if size.x < 100.0 or top <= 0.0 or top > 640.0:
				continue
			shade(body, area.position.x, size.x, area.position.y, -34.0, 0.42) # in the corner above
			if size.y <= 40.0: # a ledge: darker underneath, and it casts a shadow
				shade(body, area.position.x, size.x, area.end.y, 46.0, 0.5)
				occluder(body, PackedVector2Array([Vector2(area.position.x, area.end.y), area.end]))
			if size.x >= 400.0:
				mist(body, area, side)

static func shade(body: Node, left: float, width: float, edge: float, reach: float, strength: float) -> void:
	var strip := Polygon2D.new()
	strip.polygon = PackedVector2Array([Vector2(left, edge), Vector2(left + width, edge),
			Vector2(left + width, edge + reach), Vector2(left, edge + reach)])
	var dark := Color(0.02, 0.01, 0.05, strength)
	strip.vertex_colors = PackedColorArray([dark, dark, Color(dark, 0.0), Color(dark, 0.0)])
	body.add_child(strip)

static func mist(body: Node, area: Rect2, side: String) -> void:
	var fog := ColorRect.new()
	fog.position = Vector2(area.position.x, area.position.y - 100.0)
	fog.size = Vector2(area.size.x, 104.0)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = FOG
	material.set_shader_parameter("tint", Color(0.85, 0.66, 0.5) if side == "past" else Color(0.55, 0.66, 0.95))
	material.set_shader_parameter("density", 0.16 if side == "past" else 0.34)
	fog.material = material
	body.add_child(fog)

static func occluder(parent: Node, points: PackedVector2Array, closed := false) -> void:
	var shape := OccluderPolygon2D.new()
	shape.polygon = points
	shape.closed = closed
	var node := LightOccluder2D.new()
	node.occluder = shape
	parent.add_child(node)

# Characters get normal and roughness maps, scattering, blur and a shadow.
static func characters(world: Node) -> void:
	var lit := load("res://Scripts/fx.gd")
	for player in world.get_children():
		if not ("input_prefix" in player and "frames" in player):
			continue
		for pose in player.frames:
			if not player.frames[pose] is CanvasTexture:
				player.frames[pose] = lit.lit(player.frames[pose])
		var material := ShaderMaterial.new()
		material.shader = CHARACTER
		player.sprite.material = material
		var motion := Motion.new()
		player.add_child(motion)
		player.move_child(motion, 0)
		# A narrow shape in the middle of the body throws the soft shadow.
		occluder(player, PackedVector2Array([Vector2(-7, -30), Vector2(7, -30), Vector2(9, 40), Vector2(-9, 40)]), true)

# Procedural noise on the tower walls and brickwork.
static func surfaces(node: Node) -> void:
	for child in node.get_children():
		surfaces(child)
	if node is Sprite2D and node.texture is CanvasTexture and not node.material:
		var file: String = node.texture.diffuse_texture.resource_path.get_file().get_basename()
		if file in ["wall", "main_lev_build", "tilesetgrass"]:
			var material := ShaderMaterial.new()
			material.shader = SURFACE
			node.material = material

# Sparks rising from a torch.
static func embers(parent: Node, pos: Vector2) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = pos + Vector2(0, -26)
	sparks.amount = 9
	sparks.lifetime = 1.8
	sparks.preprocess = 1.8
	sparks.direction = Vector2.UP
	sparks.spread = 28.0
	sparks.gravity = Vector2(0, -28)
	sparks.initial_velocity_min = 12.0
	sparks.initial_velocity_max = 40.0
	sparks.scale_amount_min = 2.0
	sparks.scale_amount_max = 4.0
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.45, 1.0))
	fade.set_color(1, Color(1.0, 0.25, 0.05, 0.0))
	sparks.color_ramp = fade
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.material = glow
	parent.add_child(sparks)

# Cold future on the left, warm past on the right, one night tone outside.
static func grade(material: ShaderMaterial, id: String) -> void:
	if id in ["main", "room2", "room3", "gear_floor", "room4", "split"]:
		material.set_shader_parameter("split", 1.0)
		material.set_shader_parameter("left_tint", COLD)
		material.set_shader_parameter("right_tint", WARM)
	elif id == "tower":
		material.set_shader_parameter("left_tint", WARM)
	else:
		material.set_shader_parameter("left_tint", NIGHT)
