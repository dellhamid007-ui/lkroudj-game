extends RefCounted
# One look for every scene: PBR-style lit textures, torch lights, planar
# reflections, procedural instancing, emissive bloom and volumetric light.
# Game calls dress() for each new scene. Visual only: no collisions change.

const POST := preload("res://shaders/post.gdshader")
const REFLECTION := preload("res://shaders/reflection.gdshader")
const MIRROR := preload("res://Scripts/reflection.gd")
const Atmosphere := preload("res://Scripts/atmosphere.gd")
# Pictures that get a normal and specular map, so torches shade their relief.
const SURFACES := ["main_lev_build", "other_and_decorative", "wall", "crate", "barrel", "sack", "tilesetgrass", "tower"]
# Scenes drawn outdoors or as menus: bloom and shafts only, no polished floor.
const FLOOR_Y := {"tower": 600.0, "gear_floor": 600.0, "room4": 600.0}

static var cache := {}

static func dress(scene: Node) -> void:
	if not is_instance_valid(scene) or scene.has_meta("dressed"):
		return
	scene.set_meta("dressed", true)
	var id := scene.scene_file_path.get_file().get_basename()

	# Split-screen rooms have two worlds; every other scene is its own world.
	var worlds := []
	for side in ["Left/SubViewport/Future", "Right/SubViewport/Past"]:
		var world := scene.get_node_or_null("HBoxContainer/" + side)
		if world:
			worlds.append(world)
	var split := not worlds.is_empty()
	if not split:
		worlds = [scene]

	for world in worlds:
		var torches: Array[Node2D] = []
		walk(world, torches)
		if not torches.is_empty():
			var ambient := CanvasModulate.new()
			ambient.color = Color(0.72, 0.72, 0.84)
			world.add_child(ambient)
			for torch in torches:
				light(world, torch)
				var sparks_at := torch.position
				if torch is Sprite2D and not torch.centered:
					sparks_at += Vector2(84, 70)
				Atmosphere.embers(torch.get_parent(), sparks_at)
		var side := ""
		if split:
			side = "future" if world.name == "Future" else "past"
		Atmosphere.dress_world(world, side)
		if split:
			for child in world.get_children():
				# Ground-like walls only: wide, and not the ceiling or bounds.
				if child is StaticBody2D and "size" in child and child.size.x >= 200.0 \
						and child.position.y > 0.0 and child.position.y < 590.0 and not child.get_script().resource_path.ends_with("door.gd"):
					mirror(world, Rect2(child.position - child.size / 2, Vector2(child.size.x, minf(child.size.y, 70.0))))
					scatter(world, child.position.x - child.size.x / 2, child.size.x, child.position.y - child.size.y / 2)
		elif FLOOR_Y.has(id):
			var width := 2200.0 if id == "tower" else 1280.0
			mirror(world, Rect2(0, FLOOR_Y[id], width, 90))
			scatter(world, 0, width, FLOOR_Y[id])

	post(scene, id)

# Finds torches and swaps flat pictures for lit ones.
static func walk(node: Node, torches: Array[Node2D]) -> void:
	for child in node.get_children():
		walk(child, torches)
	if node is AnimatedSprite2D:
		torches.append(node)
	elif node is Sprite2D and node.texture and not node.texture is CanvasTexture:
		var file: String = node.texture.resource_path.get_file().get_basename()
		if file == "torch_lit":
			torches.append(node)
		elif file in SURFACES:
			node.texture = lit(node.texture)

static func lit(texture: Texture2D) -> Texture2D:
	var key := texture.resource_path
	if not cache.has(key):
		var image := texture.get_image()
		if image.is_compressed():
			image.decompress()
		image.clear_mipmaps()
		var normal: Image = image.duplicate()
		normal.bump_map_to_normal_map(3.0)
		var surface := CanvasTexture.new()
		surface.diffuse_texture = texture
		surface.normal_texture = ImageTexture.create_from_image(normal)
		surface.specular_texture = ImageTexture.create_from_image(roughness(image))
		surface.specular_color = Color(0.5, 0.44, 0.38)
		surface.specular_shininess = 1.0
		surface.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cache[key] = surface
	return cache[key]

# Roughness from the picture itself plus procedural noise. Alpha is shininess
# (1 - roughness): bright, smooth pixels glint and dark, grainy ones stay matte.
# Half size is plenty, and keeps loading quick on the web.
static func roughness(source: Image) -> Image:
	var small: Image = source.duplicate()
	small.convert(Image.FORMAT_RGBA8)
	var width := maxi(small.get_width() / 2, 1)
	var height := maxi(small.get_height() / 2, 1)
	small.resize(width, height, Image.INTERPOLATE_NEAREST)
	var grain := FastNoiseLite.new()
	grain.seed = 3
	grain.frequency = 0.11
	var noise := grain.get_image(width, height).get_data()
	var data := small.get_data()
	for i in width * height:
		var at := i * 4
		var bright := (data[at] * 3 + data[at + 1] * 6 + data[at + 2]) / 10
		var smooth := clampi(bright * 2 / 3 + noise[i] / 3 - 40, 8, 220)
		data[at] = smooth
		data[at + 1] = smooth
		data[at + 2] = smooth
		data[at + 3] = smooth
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, data)

static func radial() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.set_color(0, Color.WHITE)
	gradient.set_color(1, Color(1, 1, 1, 0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	return texture

static func light(world: Node, torch: Node2D) -> void:
	var lamp := PointLight2D.new()
	lamp.texture = radial()
	lamp.texture_scale = 2.8
	lamp.color = Color(1.0, 0.68, 0.38)
	lamp.energy = 0.9
	lamp.height = 40.0 # raised, so normal maps catch it
	lamp.shadow_enabled = true
	lamp.shadow_filter = PointLight2D.SHADOW_FILTER_PCF13
	lamp.shadow_filter_smooth = 5.0
	lamp.shadow_color = Color(0.02, 0.01, 0.06, 0.6)
	lamp.position = torch.position
	if torch is Sprite2D and not torch.centered:
		lamp.position += Vector2(84, 70)
	torch.get_parent().add_child(lamp)
	var flicker := lamp.create_tween().set_loops()
	flicker.tween_property(lamp, "energy", 0.7, randf_range(0.12, 0.25))
	flicker.tween_property(lamp, "energy", 0.95, randf_range(0.15, 0.3))

static func mirror(world: Node, area: Rect2) -> void:
	var strip := ColorRect.new()
	strip.set_script(MIRROR)
	strip.position = area.position
	strip.size = area.size
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shine := ShaderMaterial.new()
	shine.shader = REFLECTION
	strip.material = shine
	world.add_child(strip)

# Procedural instancing: many small stones drawn in one call.
static func scatter(world: Node, left: float, width: float, floor_y: float) -> void:
	var stones := MultiMesh.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	stones.mesh = quad
	stones.use_colors = true
	stones.instance_count = int(width / 28.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(left + floor_y * 31.0) # same layout after a restart
	for i in stones.instance_count:
		var size := Vector2(rng.randf_range(4, 12), rng.randf_range(3, 6))
		var pos := Vector2(left + rng.randf_range(6, width - 6), floor_y - size.y / 2)
		stones.set_instance_transform_2d(i, Transform2D(0.0, size, 0.0, pos))
		stones.set_instance_color(i, Color("4a4450").lerp(Color("8a8090"), rng.randf()))
	var field := MultiMeshInstance2D.new()
	field.multimesh = stones
	world.add_child(field)

static func post(scene: Node, id := "") -> void:
	var layer := CanvasLayer.new()
	layer.layer = 1 # above the world, below dialogue and fades
	scene.add_child(layer)
	var copy := BackBufferCopy.new()
	copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	layer.add_child(copy)
	var screen := ColorRect.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := ShaderMaterial.new()
	shader.shader = POST
	Atmosphere.grade(shader, id)
	scene.set_meta("grade", shader)
	screen.material = shader
	layer.add_child(screen)
