extends Node2D

# The view outside the clock tower, shared by the main menu and the first cutscene.

const ART := "res://Sprites/cutscene/"
const GROUND_Y := 600.0
const TOWER_FRAME := 0       # 0 = facing the screen
const TOWER_SCALE := 5.0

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
	gradient.set_color(0, Color("4a6fb5"))
	gradient.set_color(1, Color("f3d2b3"))
	var sky_texture := GradientTexture2D.new()
	sky_texture.gradient = gradient
	sky_texture.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = sky_texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.position = Vector2(-700, -500)
	sky.size = Vector2(2680, 1100)
	add_child(sky)

	var cloud_art: Texture2D = load(ART + "clouds.png")
	var shapes := [Rect2(32, 0, 48, 16), Rect2(0, 16, 48, 16), Rect2(18, 32, 62, 16), Rect2(0, 48, 48, 16)]
	var places := [Vector2(60, 200), Vector2(420, 90), Vector2(700, 250), Vector2(1100, 150)]
	for i in places.size():
		clouds.append(sprite_at(cloud_art, places[i], 3.0, shapes[i]))

	# Far trees, faded for depth.
	var trees: Texture2D = load(ART + "tree.png")
	for i in range(-4, 14):
		var far := stand(trees, i * 130.0, 2.0, Rect2(96 * (i & 1), 0, 96, 96))
		far.modulate = Color(0.6, 0.72, 0.95, 0.65)

	stand(trees, -30, 3.5, Rect2(0, 0, 96, 96))
	stand(trees, 420, 2.8, Rect2(96, 0, 96, 96))

	var tower: Texture2D = load(ART + "tower.png")
	# The drawing ends a few pixels above the bottom of its 128px frame.
	stand(tower, 760, TOWER_SCALE, Rect2(0, TOWER_FRAME * 128, 128, 128), 120.0)

	# Little kitty
	var kitty: Texture2D = load(ART + "kitty.png")
	stand(kitty, 800.0, 3.0, Rect2(0, 32, 32, 32), 22.0)

	var bush: Texture2D = load(ART + "bush.png")
	for x in [250.0, 340.0, 670.0, 1180.0, 1250.0]:
		stand(bush, x, 3.0)

	var ground: Texture2D = load(ART + "tilesetgrass.png")
	for i in range(-11, 31):
		sprite_at(ground, Vector2(i * 64, GROUND_Y - 4), 2.0, Rect2(32, 0, 32, 32))
		for row in range(1, 6):
			sprite_at(ground, Vector2(i * 64, GROUND_Y - 4 + row * 64), 2.0, Rect2(32, 32, 32, 32))

	var grass: Texture2D = load(ART + "grass.png")
	for x in [40.0, 200.0, 520.0, 610.0, 1130.0]:
		stand(grass, x, 2.0)
