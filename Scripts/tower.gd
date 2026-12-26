extends Node2D

# Inside the clock tower: a short cutscene, then the players fetch the missing
# clock hand from the high shelf and put it back in the clock.
# E / Enter: talk, take, place. R restarts. Escape skips the talking.

const NEXT_SCENE := "res://Scenes/main.tscn"
const PLAYER := preload("res://Scenes/player.tscn")
const Dialogue := preload("res://Scripts/dialogue.gd")
const STEP_SOUND := preload("res://Sounds/footstep_wood.mp3")
const FONT := preload("res://Fonts/PixelifySans.ttf")
const ART := "res://Sprites/tower/"

const ROOM_WIDTH := 2200.0
const FLOOR_Y := 600.0
const CLOCK := Vector2(940, 270)
const CLOCK_SCALE := 3.4
const SHELF_Y := 360.0
const HAND_START := Vector2(2100, 346)
const STEP_EVERY := 0.3

# [speaker, line]. 0 = first player, 1 = second.
const ARRIVAL := [
	[0, "We searched every floor of this tower. They're not here."],
	[1, "Look! The big clock back there. It's missing a hand."],
	[0, "Then let's find it and put it back."],
]
const AFTER := [
	[1, "The clock... it's moving again!"],
	[0, "Stay close to me."],
]

enum State { ARRIVING, TALKING, PLAYING, SPINNING, OUTRO, LEAVING }

var state := State.ARRIVING
var players: Array[CharacterBody2D] = []
var step_players: Array[AudioStreamPlayer] = []
var step_waits := [0.0, 0.0]
var carrier: CharacterBody2D = null

var camera := Camera2D.new()
var dialogue := Dialogue.new()
var fade: ColorRect
var minute_hand: Sprite2D
var loose_hand: Node2D
var prompt: Label
var objective: Label

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build_room()
	build_clock()
	build_hand()
	build_players()
	preload("res://Scripts/egg.gd").hide_in(self, "tower", Vector2(2160, FLOOR_Y))
	build_atmosphere()
	build_interface()
	camera.position = Vector2(640, 360)
	add_child(camera)
	add_child(dialogue)
	dialogue.finished.connect(_on_dialogue_finished)
	fade = Dialogue.make_fade(self)
	fade_to(0.0, 0.8)

# ---------- building the room ----------

func picture(file: String, pos: Vector2, size: Vector2, region := Rect2()) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + file + ".png")
	sprite.centered = false
	sprite.position = pos
	sprite.scale = size
	if region.has_area():
		sprite.region_enabled = true
		sprite.region_rect = region
	add_child(sprite)
	return sprite

func solid(rect: Rect2, one_way := false) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	body.add_child(collision)
	add_child(body)

func color_block(rect: Rect2, color: Color) -> void:
	var block := ColorRect.new()
	block.position = rect.position
	block.size = rect.size
	block.color = color
	add_child(block)

func build_room() -> void:
	color_block(Rect2(-400, -400, ROOM_WIDTH + 800, 1500), Color("17141f"))
	picture("wall", Vector2.ZERO, Vector2(4, 4))
	picture("door_closed", Vector2(40, FLOOR_Y - 180), Vector2(4, 4))
	# Torches on the pillars.
	for x in [300.0, 660.0, 1200.0, 1780.0]:
		add_torch(Vector2(x, 292))
	for place in [Vector2(1080, 123), Vector2(1145, 126)]:
		picture("barrel" if place.x < 1100 else "sack", Vector2(place.x, FLOOR_Y - place.y), Vector2(3, 3)).modulate = Color(1.35, 1.2, 1.1)

	solid(Rect2(-400, FLOOR_Y, ROOM_WIDTH + 800, 200))
	solid(Rect2(-40, -600, 40, 1200))
	solid(Rect2(ROOM_WIDTH, -600, 40, 1200))

	# Crates to climb: a low step, then a higher one, then the shelf.
	# Each step is 80 px (the players can jump about 100).
	var crates := [Vector2(1440, 1), Vector2(1536, 1), Vector2(1680, 1), Vector2(1776, 1), Vector2(1680, 2), Vector2(1776, 2)]
	for place in crates:
		var crate := picture("crate", Vector2(place.x, FLOOR_Y - 80 * place.y), Vector2(96.0 / 37, 80.0 / 29), Rect2(5, 9, 37, 29))
		crate.modulate = Color(2.3, 1.75, 1.3)
	solid(Rect2(1440, FLOOR_Y - 80, 192, 80), true)
	solid(Rect2(1680, FLOOR_Y - 160, 192, 160), true)
	solid(Rect2(1920, SHELF_Y, 280, 24), true) # the shelf is painted on the wall picture

# A soft round light that adds its colour to whatever is behind it.
func glow(pos: Vector2, radius: float, color: Color) -> Sprite2D:
	var gradient := Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color, 0.0))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 256
	texture.height = 256
	var light := Sprite2D.new()
	light.texture = texture
	light.position = pos
	light.scale = Vector2.ONE * radius / 128.0
	var material_add := CanvasItemMaterial.new()
	material_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = material_add
	add_child(light)
	return light

func add_torch(pos: Vector2) -> void:
	var light := glow(pos + Vector2(0, -20), 130.0, Color(1.0, 0.55, 0.2, 0.35))
	picture("torch_lit", pos - Vector2(84, 87), Vector2(3.5, 3.5))
	var flicker := create_tween().set_loops()
	flicker.tween_property(light, "modulate:a", 0.65, randf_range(0.15, 0.3))
	flicker.tween_property(light, "modulate:a", 1.0, randf_range(0.2, 0.35))

# Slowly floating dust, and darker edges around the screen.
func build_atmosphere() -> void:
	var dust := CPUParticles2D.new()
	dust.position = Vector2(ROOM_WIDTH / 2, 350)
	dust.amount = 90
	dust.lifetime = 8.0
	dust.preprocess = 8.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(ROOM_WIDTH / 2, 250)
	dust.gravity = Vector2(0, -3)
	dust.direction = Vector2(1, 0)
	dust.spread = 180.0
	dust.initial_velocity_min = 3.0
	dust.initial_velocity_max = 12.0
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = Color(1.0, 0.85, 0.6, 0.3)
	add_child(dust)

	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.55, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0.03, 0.01, 0.08, 0.5)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.05, 0.5)
	var layer := CanvasLayer.new()
	layer.layer = 0
	add_child(layer)
	var edges := TextureRect.new()
	edges.texture = texture
	edges.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	edges.set_anchors_preset(Control.PRESET_FULL_RECT)
	edges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(edges)

func build_clock() -> void:
	glow(CLOCK, 230.0, Color(0.3, 0.7, 1.0, 0.18))
	picture("clock_empty", CLOCK - Vector2(192, 192), Vector2(8, 8))
	minute_hand = Sprite2D.new()
	minute_hand.texture = load(ART + "minute_hand.png")
	minute_hand.position = CLOCK
	minute_hand.scale = Vector2.ONE * CLOCK_SCALE
	minute_hand.hide() # this is the missing one
	add_child(minute_hand)
	color_block(Rect2(CLOCK - Vector2(8, 8), Vector2(16, 16)), Color("17141f")) # centre pin
	get_child(-1).z_index = 1

func build_hand() -> void:
	loose_hand = Node2D.new()
	loose_hand.position = HAND_START
	add_child(loose_hand)
	var halo := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 24:
		points.append(Vector2.from_angle(TAU * i / 24) * Vector2(80, 22))
	halo.polygon = points
	halo.color = Color(1.0, 0.85, 0.4, 0.3)
	loose_hand.add_child(halo)
	var sprite := Sprite2D.new()
	sprite.texture = load(ART + "minute_hand.png")
	sprite.region_enabled = true
	sprite.region_rect = Rect2(48, 14, 4, 38)
	sprite.scale = Vector2.ONE * CLOCK_SCALE
	sprite.rotation_degrees = 90 # lying flat
	loose_hand.add_child(sprite)
	var pulse := create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.3, 0.6)
	pulse.tween_property(halo, "modulate:a", 1.0, 0.6)

func build_players() -> void:
	for i in 2:
		var player := PLAYER.instantiate()
		player.input_prefix = "p%d" % (i + 1)
		player.get_node("Camera2D").enabled = false
		player.position = Vector2(60, FLOOR_Y - 32)
		add_child(player)
		player.set_physics_process(false) # no control during the cutscene
		players.append(player)
		var sound := AudioStreamPlayer.new()
		sound.stream = STEP_SOUND
		add_child(sound)
		step_players.append(sound)

func make_text(parent: Node, font_size: int) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", Color("f6efe2"))
	label.add_theme_color_override("font_outline_color", Color("17141f"))
	label.add_theme_constant_override("outline_size", 8)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label

func build_interface() -> void:
	prompt = make_text(self, 22)
	prompt.size = Vector2(300, 30)
	prompt.z_index = 10
	prompt.hide()
	var layer := CanvasLayer.new()
	add_child(layer)
	objective = make_text(layer, 26)
	objective.position = Vector2(0, 20)
	objective.size = Vector2(1280, 40)

# ---------- running ----------

func _process(delta: float) -> void:
	if state == State.ARRIVING:
		arrive(delta)
	if state == State.PLAYING:
		keep_together()
		update_prompt()
		if carrier:
			loose_hand.position = carrier.position + Vector2(0, -118)
	play_footsteps(delta)

func arrive(delta: float) -> void:
	var targets := [480.0, 300.0]
	var step := "a" if Time.get_ticks_msec() / 150 % 2 == 0 else "b"
	var done := true
	for i in 2:
		var player := players[i]
		var moving: bool = player.position.x < targets[i]
		if moving:
			done = false
			player.position.x = minf(player.position.x + 170.0 * delta, targets[i])
		player.sprite.texture = Game.texture(player.character, "walk-" + step if moving else "idle")
	if done:
		state = State.TALKING
		talk(ARRIVAL)

func talk(script: Array) -> void:
	var lines := []
	for line in script:
		lines.append([players[line[0]].character, line[1], line[0] == 1])
	players[1].sprite.flip_h = true # face each other
	dialogue.play(lines)

func _on_dialogue_finished() -> void:
	if state == State.TALKING:
		start_playing()
	elif state == State.OUTRO:
		leave()

func start_playing() -> void:
	state = State.PLAYING
	objective.text = "Find the missing clock hand"
	for player in players:
		player.sprite.flip_h = false
		player.set_physics_process(true)

# One shared screen: the camera follows both, and nobody can walk off it.
func keep_together() -> void:
	var middle := (players[0].position.x + players[1].position.x) / 2.0
	camera.position.x = clampf(middle, 640.0, ROOM_WIDTH - 640.0)
	for player in players:
		player.position.x = clampf(player.position.x, camera.position.x - 610.0, camera.position.x + 610.0)

func can_take(player: CharacterBody2D) -> bool:
	return carrier == null and player.position.distance_to(HAND_START) < 90.0

func can_place(player: CharacterBody2D) -> bool:
	return carrier == player and player.is_on_floor() and absf(player.position.x - CLOCK.x) < 110.0

func update_prompt() -> void:
	prompt.hide()
	for player in players:
		var key := "E" if player.input_prefix == "p1" else "Enter"
		if can_take(player):
			show_prompt(key + ": take the hand", HAND_START + Vector2(-20, -200))
		elif can_place(player):
			show_prompt(key + ": put it in the clock", Vector2(CLOCK.x, 455))

func show_prompt(words: String, pos: Vector2) -> void:
	prompt.text = words
	prompt.position = pos - Vector2(150, 0)
	prompt.show()

func play_footsteps(delta: float) -> void:
	for i in 2:
		var player := players[i]
		var walking := false
		if state == State.ARRIVING:
			walking = player.position.x < [480.0, 300.0][i]
		elif state == State.PLAYING:
			walking = player.is_on_floor() and absf(player.velocity.x) > 1.0
		step_waits[i] -= delta
		if walking and step_waits[i] <= 0.0:
			step_waits[i] = STEP_EVERY
			step_players[i].play()

func place_hand() -> void:
	state = State.SPINNING
	prompt.hide()
	objective.text = ""
	for player in players:
		player.set_physics_process(false)
		player.sprite.texture = Game.texture(player.character, "idle")

	# Fly the hand up to the middle of the clock, then start the clock.
	var fly := create_tween()
	fly.tween_property(loose_hand, "position", CLOCK, 0.7).set_trans(Tween.TRANS_SINE)
	fly.tween_callback(func():
		loose_hand.hide()
		minute_hand.show())
	fly.tween_property(minute_hand, "rotation", TAU * 4, 2.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fly.tween_callback(func():
		state = State.OUTRO
		talk(AFTER))

func leave() -> void:
	if state == State.LEAVING:
		return
	state = State.LEAVING
	fade_to(1.0, 1.2).finished.connect(func(): Game.go(NEXT_SCENE, "FLOOR 1", "The Seed"))

func fade_to(alpha: float, seconds: float) -> Tween:
	var tween := create_tween()
	tween.tween_property(fade, "color:a", alpha, seconds)
	return tween

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_ESCAPE:
			if state == State.ARRIVING or state == State.TALKING:
				dialogue.stop()
				for i in 2:
					players[i].position.x = [480.0, 300.0][i]
					players[i].sprite.texture = Game.texture(players[i].character, "idle")
				start_playing()
			elif state == State.OUTRO:
				dialogue.stop()
				leave()
		elif event.physical_keycode == KEY_R and state == State.PLAYING:
			get_tree().reload_current_scene()
	if state != State.PLAYING:
		return
	for player in players:
		if event.is_action_pressed(player.input_prefix + "_grab"):
			if can_take(player):
				carrier = player
				loose_hand.get_child(0).hide() # the glow
				objective.text = "Bring the hand back to the clock"
			elif can_place(player):
				place_hand()
