extends Node2D

# Opening cutscene: the two chosen friends talk outside the clock tower, then walk in.
# Advance the dialogue with E or Enter. Escape skips the whole scene.

const NEXT_SCENE := "res://Scenes/tower.tscn"
const Dialogue := preload("res://Scripts/dialogue.gd")
const STEP_SOUND := preload("res://Sounds/footstep_grass.mp3")
const ART := "res://Sprites/cutscene/"

const GROUND_Y := 600.0
const TOWER_FRAME := 0       # 0 = facing the screen
const TOWER_SCALE := 5.0
const DOOR_X := 1080.0      # where the players vanish
const WALK_SPEED := 170.0
const STEP_EVERY := 0.32     # seconds between footstep sounds

# [speaker, line]. 0 = first player, 1 = second. {a} {b} are the missing friends.
const LINES := [
	[0, "This is the last place their phones showed up..."],
	[1, "The old clock tower? {a} and {b} never said they'd come here."],
	[0, "Look at the clock. It hasn't moved since we arrived."],
	[1, "You think they went inside?"],
	[0, "Only one way to find out."],
	[1, "Fine. But we stick together."],
]

var actors: Array[Sprite2D] = []
var clouds: Array[Sprite2D] = []
var names: Array[String] = []
var missing: Array[String] = []

var dialogue := Dialogue.new()
var steps := AudioStreamPlayer.new()
var step_wait := 0.0
var fade: ColorRect

var walking := false
var leaving := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for player in ["p1", "p2"]:
		names.append(Game.picks[player])
	for character in Game.CHARACTERS:
		if character not in names:
			missing.append(character.capitalize())

	build_background()
	build_actors()
	add_child(dialogue)
	dialogue.finished.connect(func(): walking = true)
	steps.stream = STEP_SOUND
	add_child(steps)
	fade = Dialogue.make_fade(self)
	fade_to(0.0, 1.2).finished.connect(start_dialogue)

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

func build_actors() -> void:
	for i in 2:
		var actor := Sprite2D.new()
		actor.texture = Game.texture(names[i], "idle")
		actor.scale = Vector2.ONE * 128.0 / actor.texture.get_height()
		actor.position = Vector2([150.0, 330.0][i], GROUND_Y - 64)
		actor.flip_h = i == 1 # they face each other
		add_child(actor)
		actors.append(actor)

# ---------- dialogue ----------

func start_dialogue() -> void:
	var lines := []
	for line in LINES:
		var words: String = line[1].format({"a": missing[0], "b": missing[1]})
		lines.append([names[line[0]], words, line[0] == 1])
	dialogue.play(lines)

# ---------- running ----------

func _process(delta: float) -> void:
	for i in clouds.size():
		clouds[i].position.x += (8.0 + i * 3.0) * delta
		if clouds[i].position.x > 1900:
			clouds[i].position.x = -500

	if walking:
		walk(delta)

func walk(delta: float) -> void:
	step_wait -= delta
	if step_wait <= 0.0:
		step_wait = STEP_EVERY
		steps.play()
	var step := "a" if Time.get_ticks_msec() / 150 % 2 == 0 else "b"
	var arrived := true
	for i in actors.size():
		var actor := actors[i]
		actor.flip_h = false
		if actor.position.x < DOOR_X:
			arrived = false
			actor.position.x = minf(actor.position.x + WALK_SPEED * delta, DOOR_X)
			actor.texture = Game.texture(names[i], "walk-" + step)
		else:
			actor.texture = Game.texture(names[i], "idle")
		# Fade out over the last steps, as if going through the door.
		actor.modulate.a = clampf((DOOR_X - actor.position.x) / 60.0, 0.0, 1.0)
	if arrived:
		walking = false
		leave()

func leave() -> void:
	if leaving:
		return
	leaving = true
	fade_to(1.0, 1.0).finished.connect(func(): get_tree().change_scene_to_file(NEXT_SCENE))

func fade_to(alpha: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(fade, "color:a", alpha, seconds)
	return tween

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		leave()
