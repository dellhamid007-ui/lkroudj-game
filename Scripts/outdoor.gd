extends Node2D

# The view outside the clock tower, shared by the main menu and the first cutscene.

const ART := "res://Sprites/cutscene/"
const GROUND_Y := 600.0
const TOWER_FRAME := 0       # 0 = facing the screen
const TOWER_SCALE := 5.0
const NIGHT := Color(0.38, 0.45, 0.72)

var clouds: Array[Sprite2D] = []

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build_background()

func _process(delta: float) -> void:
	for i in clouds.size():
		clouds[i].position.x += (8.0 + i * 3.0) * delta
		if clouds[i].position.x > 1900:
			clouds[i].position.x = -500

# ---------- scenery ----------

func sprite_at(texture: Texture2D, pos: Vector2, size: float, region := Rect2()) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.scale = Vector2.ONE * size
	sprite.position = pos
	if region.has_area():
		sprite.region_enabled = true
		sprite.region_rect = region
	add_child(sprite)
	return sprite

# Places a picture so that its lowest point touches the ground.
func stand(texture: Texture2D, x: float, size: float, region := Rect2(), bottom := -1.0) -> Sprite2D:
	var height := bottom
	if height < 0:
		height = region.size.y if region.has_area() else float(texture.get_height())
	return sprite_at(texture, Vector2(x, GROUND_Y - height * size), size, region)

func build_background() -> void:
	var gradient := Gradient.new()
	gradient.set_color(0, Color("070a1f"))
	gradient.set_color(1, Color("3a3470"))
	var sky_texture := GradientTexture2D.new()
	sky_texture.gradient = gradient
	sky_texture.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = sky_texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.position = Vector2(-700, -500)
	sky.size = Vector2(2680, 1100)
	var panorama := ShaderMaterial.new()
	panorama.shader = preload("res://shaders/sky.gdshader")
	sky.material = panorama
	add_child(sky)
	build_night_sky()

	var cloud_art: Texture2D = load(ART + "clouds.png")
	var shapes := [Rect2(32, 0, 48, 16), Rect2(0, 16, 48, 16), Rect2(18, 32, 62, 16), Rect2(0, 48, 48, 16)]
	var places := [Vector2(60, 200), Vector2(420, 90), Vector2(700, 250), Vector2(1100, 150)]
	for i in places.size():
		clouds.append(sprite_at(cloud_art, places[i], 3.0, shapes[i]))
		clouds[i].modulate = Color(0.35, 0.4, 0.65, 0.7)

	# Far trees, faded for depth.
	var trees: Texture2D = load(ART + "tree.png")
	for i in range(-4, 14):
		var far := stand(trees, i * 130.0, 2.0, Rect2(96 * (i & 1), 0, 96, 96))
		far.modulate = Color(0.16, 0.2, 0.42)

	stand(trees, -30, 3.5, Rect2(0, 0, 96, 96)).modulate = NIGHT
	stand(trees, 420, 2.8, Rect2(96, 0, 96, 96)).modulate = NIGHT

	var tower: Texture2D = load(ART + "tower.png")
	# The drawing ends a few pixels above the bottom of its 128px frame.
	glow(Vector2(1080, 280), 330.0, Color(1.0, 0.75, 0.4, 0.22))
	stand(tower, 760, TOWER_SCALE, Rect2(0, TOWER_FRAME * 128, 128, 128), 120.0).modulate = Color(0.7, 0.72, 0.95)
	glow(Vector2(1080, 560), 110.0, Color(1.0, 0.65, 0.3, 0.45)) # light at the door

	# Little kitty
	var kitty: Texture2D = load(ART + "kitty.png")
	stand(kitty, 800.0, 3.0, Rect2(0, 32, 32, 32), 22.0).modulate = NIGHT

	var bush: Texture2D = load(ART + "bush.png")
	for x in [250.0, 340.0, 670.0, 1180.0, 1250.0]:
		stand(bush, x, 3.0).modulate = NIGHT

	var ground: Texture2D = load(ART + "tilesetgrass.png")
	for i in range(-11, 31):
		sprite_at(ground, Vector2(i * 64, GROUND_Y - 4), 2.0, Rect2(32, 0, 32, 32)).modulate = NIGHT
		for row in range(1, 6):
			sprite_at(ground, Vector2(i * 64, GROUND_Y - 4 + row * 64), 2.0, Rect2(32, 32, 32, 32)).modulate = NIGHT

	var grass: Texture2D = load(ART + "grass.png")
	for x in [40.0, 200.0, 520.0, 610.0, 1130.0]:
		stand(grass, x, 2.0).modulate = NIGHT
	puddles()
	fireflies()

# Planar reflection in the puddles left on the ground.
func puddles() -> void:
	var water := ColorRect.new()
	water.set_script(preload("res://Scripts/reflection.gd"))
	water.position = Vector2(-700, GROUND_Y + 2)
	water.size = Vector2(2680, 70)
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://shaders/reflection.gdshader")
	shine.set_shader_parameter("puddles", 1.0)
	shine.set_shader_parameter("strength", 0.55)
	water.material = shine
	add_child(water)

func glow(pos: Vector2, radius: float, color: Color) -> void:
	var light := Sprite2D.new()
	light.texture = preload("res://Scripts/fx.gd").radial()
	light.position = pos
	light.scale = Vector2.ONE * radius / 128.0
	light.modulate = color
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = additive
	add_child(light)

# Twinkling stars and a moon.
func build_night_sky() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 170:
		var star := ColorRect.new()
		star.size = Vector2.ONE * rng.randf_range(2.0, 4.0)
		star.position = Vector2(rng.randf_range(-700, 1980), rng.randf_range(-300, 430))
		star.color = Color("fff6d8")
		add_child(star)
		var twinkle := create_tween().set_loops()
		twinkle.tween_property(star, "modulate:a", rng.randf_range(0.15, 0.5), rng.randf_range(0.6, 1.8))
		twinkle.tween_property(star, "modulate:a", 1.0, rng.randf_range(0.6, 1.8))
	glow(Vector2(900, 90), 170.0, Color(0.6, 0.7, 1.0, 0.35))
	var moon := Polygon2D.new()
	for i in 32:
		moon.polygon += PackedVector2Array([Vector2.from_angle(TAU * i / 32.0) * 42.0])
	moon.color = Color("f4f0d8")
	moon.position = Vector2(900, 90)
	add_child(moon)

func fireflies() -> void:
	var flies := CPUParticles2D.new()
	flies.position = Vector2(640, 540)
	flies.amount = 14
	flies.lifetime = 5.0
	flies.preprocess = 5.0
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.emission_rect_extents = Vector2(800, 110)
	flies.spread = 180.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 6.0
	flies.initial_velocity_max = 20.0
	flies.scale_amount_min = 2.0
	flies.scale_amount_max = 4.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	flies.color_ramp = fade
	flies.color = Color("e9ff8a")
	add_child(flies)
