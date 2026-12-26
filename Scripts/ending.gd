extends Control

# The ending: the two players walk home from the clock tower at night. The two
# missing friends appear as ghosts, say goodbye and drift away.

const UI := preload("res://Scripts/ui.gd")
const ART := "res://Sprites/cutscene/"

const TOWER_X := 1000.0
const TOWER_BASE := 500.0
const CLOCK := Vector2(TOWER_X, 302) # centre of the clock face
# Wide browser windows show more than 1280x720, so the scenery goes further.
const WIDE := 2560.0
const TALL := 1440.0

var world := Node2D.new() # everything the camera zooms
var time := 0.0
var hand: Line2D
var walkers: Array[Dictionary] = []
var blades: Array[Line2D] = []
var stars: Array[Polygon2D] = []
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rng.seed = 7 # the same forest every time
	add_child(world)
	build_sky()
	build_tower_and_forest()
	build_ground()
	build_people()
	fireflies()
	start_camera()
	play_story()

# ---------- helpers ----------

func polygon(points: PackedVector2Array, color: Color, parent: Node = world) -> Polygon2D:
	var shape := Polygon2D.new()
	shape.polygon = points
	shape.color = color
	parent.add_child(shape)
	return shape

func circle(center: Vector2, radius: float, color: Color) -> Polygon2D:
	var points := PackedVector2Array()
	for i in 32:
		points.append(Vector2.from_angle(TAU * i / 32.0) * radius)
	var shape := polygon(points, color)
	shape.position = center
	return shape

func sprite(texture: Texture2D, parent: Node = world) -> Sprite2D:
	var picture := Sprite2D.new()
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	parent.add_child(picture)
	return picture

# A picture whose bottom middle sits on "feet".
func stand(file: String, feet: Vector2, size: float, region: Rect2, tint := Color.WHITE) -> Sprite2D:
	var picture := sprite(load(ART + file + ".png"))
	picture.region_enabled = true
	picture.region_rect = region
	picture.scale = Vector2.ONE * size
	picture.position = feet - Vector2(0, region.size.y * size / 2)
	picture.modulate = tint
	return picture

# ---------- scenery ----------

func build_sky() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.75])
	gradient.colors = PackedColorArray([Color("0d1030"), Color("3b2d6b"), Color("e8896a")])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	var sky := TextureRect.new()
	sky.texture = texture
	sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	sky.size = Vector2(WIDE, 720)
	world.add_child(sky)

	for i in 180:
		var star := circle(Vector2(rng.randf_range(0, WIDE), rng.randf_range(0, 330)),
			rng.randf_range(0.8, 2.2), Color("fff6d8"))
		stars.append(star)

	for ring in [[95.0, 0.05], [70.0, 0.1], [46.0, 1.0]]:
		circle(Vector2(190, 210), ring[0], Color(1.0, 0.95, 0.8, ring[1]))
	for crater in [Vector2(-14, -10), Vector2(16, 6), Vector2(-4, 20)]:
		circle(Vector2(190, 210) + crater, 7, Color("e3d6b8"))

# A row of pine trees, one shape each.
func forest(base: float, low: float, high: float, color: Color, gap := Vector2.ZERO) -> void:
	var x := -30.0
	while x < WIDE + 40.0:
		var h := rng.randf_range(low, high)
		var w := h * 0.42
		var points := PackedVector2Array([Vector2(x, base - h)])
		for step in [1, 2, 3]:
			points.append(Vector2(x + w * step / 6.0 + 4, base - h + h * step / 3.0))
			if step < 3:
				points.append(Vector2(x + w * step / 12.0, base - h + h * step / 3.0 - 4))
		for step in [3, 2, 1]:
			points.append(Vector2(x - w * step / 6.0 - 4, base - h + h * step / 3.0))
			if step > 1:
				points.append(Vector2(x - w * (step - 1) / 12.0, base - h + h * (step - 1) / 3.0 - 4))
		if x + w / 2 < gap.x or x - w / 2 > gap.y:
			polygon(points, color)
		x += rng.randf_range(w * 0.45, w * 0.8)
	polygon(PackedVector2Array([Vector2(0, base - 8), Vector2(WIDE, base - 8),
		Vector2(WIDE, TALL), Vector2(0, TALL)]), color)

# A box centred on the tower, so both sides are always the same.
func block(top: float, bottom: float, width: float, color: Color) -> void:
	polygon(PackedVector2Array([Vector2(TOWER_X - width / 2, top), Vector2(TOWER_X + width / 2, top),
		Vector2(TOWER_X + width / 2, bottom), Vector2(TOWER_X - width / 2, bottom)]), color)

# A flat clock tower seen straight from the front.
func build_tower() -> void:
	var stone := Color("6f6e94")
	var trim := Color("a3a1c4")
	var dark := Color("2a2745")
	block(250, TOWER_BASE, 90, stone)
	for y in range(366, int(TOWER_BASE), 18): # brick lines
		block(y, y + 2, 90, Color("5b5a7e"))
	block(TOWER_BASE - 8, TOWER_BASE + 6, 114, trim)
	block(350, 360, 104, trim)
	block(244, 254, 108, trim)
	# Roof and golden spike.
	polygon(PackedVector2Array([Vector2(TOWER_X - 58, 246), Vector2(TOWER_X, 172),
		Vector2(TOWER_X + 58, 246)]), dark)
	block(154, 176, 4, Color("e8b86d"))
	circle(Vector2(TOWER_X, 154), 5, Color("e8b86d"))
	# Clock face.
	circle(CLOCK, 36, Color("e8b86d"))
	circle(CLOCK, 30, Color("f6efe2"))
	for i in 12:
		circle(CLOCK + Vector2.from_angle(TAU * i / 12.0) * 24, 2, dark)
	for length in [22.0, 15.0]:
		var line_node := Line2D.new()
		line_node.position = CLOCK
		line_node.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -length)])
		line_node.width = 4.0
		line_node.default_color = dark
		world.add_child(line_node)
		if length > 20:
			hand = line_node
		else:
			line_node.rotation = TAU / 4
	# Lit windows and the door.
	for x in [-18.0, 18.0]:
		circle(Vector2(TOWER_X + x, 388), 9, Color("ffd27a"))
		polygon(PackedVector2Array([Vector2(TOWER_X + x - 9, 388), Vector2(TOWER_X + x + 9, 388),
			Vector2(TOWER_X + x + 9, 412), Vector2(TOWER_X + x - 9, 412)]), Color("ffd27a"))
	circle(Vector2(TOWER_X, 458), 18, Color("5a3a24"))
	block(458, TOWER_BASE - 8, 36, Color("5a3a24"))

func build_tower_and_forest() -> void:
	forest(465, 70, 140, Color("4a3a6e"))
	forest(520, 60, 120, Color("2c3553"))

	# The far clock tower on its own little hill, with a glow around the clock.
	for ring in [[120.0, 0.05], [80.0, 0.08], [50.0, 0.12]]:
		circle(CLOCK, ring[0], Color(1.0, 0.8, 0.4, ring[1]))
	polygon(PackedVector2Array([Vector2(790, 590), Vector2(920, 504), Vector2(1080, 504),
		Vector2(1220, 590)]), Color("35406a"))
	build_tower()

	forest(590, 40, 75, Color("1b2b3a"))

func build_ground() -> void:
	var night := Color(0.55, 0.62, 0.85)
	var tiles: Texture2D = load(ART + "tilesetgrass.png")
	for i in int(WIDE / 64) + 1:
		for row in 14:
			var tile := sprite(tiles)
			tile.centered = false
			tile.region_enabled = true
			tile.region_rect = Rect2(32, 32 * mini(row, 1), 32, 32)
			tile.scale = Vector2.ONE * 2
			tile.position = Vector2(i * 64, 596 + row * 64)
			tile.modulate = night

	# Big trees frame the picture.
	stand("tree", Vector2(60, 615), 4.0, Rect2(0, 0, 96, 96), night)
	stand("tree", Vector2(1235, 620), 3.5, Rect2(96, 0, 96, 96), night)
	for x in [170.0, 450.0, 1130.0]:
		stand("bush", Vector2(x, 608), 3.0, Rect2(Vector2.ZERO, load(ART + "bush.png").get_size()), night)
	stand("kitty", Vector2(850, 640), 3.0, Rect2(0, 32, 32, 22))

	for i in 520:
		var blade := Line2D.new()
		blade.position = Vector2(rng.randf_range(0, WIDE), rng.randf_range(604, 725))
		blade.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -rng.randf_range(8, 20))])
		blade.width = 3.0
		blade.default_color = Color("2f6b4f").lerp(Color("67a86a"), rng.randf())
		world.add_child(blade)
		blades.append(blade)
	for i in 90: # flowers
		circle(Vector2(rng.randf_range(0, WIDE), rng.randf_range(615, 715)), 3.0,
			[Color("ffd6e8"), Color("fff0a8"), Color("b9d8ff")][i % 3])

# ---------- people ----------

# Makes one character. Its node is at the feet, so scaling keeps it standing.
func person(character: String, feet: Vector2, height: float) -> Dictionary:
	var node := Node2D.new()
	node.position = feet
	world.add_child(node)
	var idle := Game.texture(character, "idle")
	var picture := sprite(idle, node)
	var drawn := idle.get_image().get_used_rect().size.y
	picture.scale = Vector2.ONE * height / drawn
	picture.position.y = -idle.get_height() * picture.scale.y / 2
	return {"node": node, "picture": picture, "name": character, "walking": false}

func build_people() -> void:
	# The two players start small, at the tower door.
	for i in 2:
		var who := person(Game.picks[["p1", "p2"][i]], Vector2(TOWER_X - 20 + i * 40, TOWER_BASE), 170)
		who.node.scale = Vector2.ONE * 0.2
		walkers.append(who)

func walk_home() -> void:
	for i in 2:
		var who := walkers[i]
		who.walking = true
		who.picture.flip_h = true # they walk towards the left
		var tween := create_tween().set_parallel()
		tween.tween_property(who.node, "position", Vector2(560 + i * 160, 650), 5.0).set_delay(i * 0.3)
		tween.tween_property(who.node, "scale", Vector2.ONE, 5.0).set_delay(i * 0.3)
		tween.chain().tween_callback(func():
			who.walking = false
			who.picture.flip_h = i == 1) # turn towards each other

func hop(node: Node2D, height: float, times: int) -> void:
	var tween := create_tween()
	var ground := node.position.y
	for i in times:
		tween.tween_property(node, "position:y", ground - height, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(node, "position:y", ground, 0.22).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

# The two friends nobody picked are the ones who stayed behind.
func ghosts() -> void:
	var picked: Array = Game.picks.values()
	var missing: Array = Game.CHARACTERS.filter(func(c): return not c in picked)
	for i in mini(2, missing.size()):
		var side := -1.0 if i == 0 else 1.0
		var ghost := person(missing[i], Vector2(640 + side * 370, 630), 160)
		var node: Node2D = ghost.node
		node.modulate = Color(0.55, 0.85, 1.7, 0.0)
		var tween := create_tween()
		tween.tween_property(node, "modulate:a", 0.75, 1.5)
		tween.tween_interval(2.0)
		tween.tween_callback(hop.bind(node, 14.0, 2)) # goodbye
		tween.tween_interval(1.6)
		tween.tween_callback(sparks.bind(node.position))
		# They drift up and away, one to the left and one to the right.
		tween.tween_property(node, "position", node.position + Vector2(side * 160, -240), 4.0)
		tween.parallel().tween_property(node, "modulate:a", 0.0, 4.0)

# Ending 2: the missing friends come back, solid, and stay.
func friends() -> void:
	var picked: Array = Game.picks.values()
	var missing: Array = Game.CHARACTERS.filter(func(c): return not c in picked)
	for i in missing.size():
		var friend := person(missing[i], Vector2(400 + i * 480, 650), 170)
		var node: Node2D = friend.node
		friend.picture.flip_h = i == 0
		node.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(node, "modulate:a", 1.0, 1.5)
		tween.tween_callback(sparks.bind(node.position))
		tween.tween_callback(hop.bind(node, 40.0, 2))

# ---------- effects ----------

func particles(pos: Vector2, color: Color, amount: int, area: Vector2) -> CPUParticles2D:
	var cloud := CPUParticles2D.new()
	cloud.position = pos
	cloud.amount = amount
	cloud.color = color
	cloud.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	cloud.emission_rect_extents = area
	cloud.spread = 180.0
	cloud.scale_amount_min = 2.0
	cloud.scale_amount_max = 4.0
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
	fade.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color(1, 1, 1, 0)])
	cloud.color_ramp = fade
	world.add_child(cloud)
	return cloud

func fireflies() -> void:
	var flies := particles(Vector2(640, 570), Color("e9ff8a"), 55, Vector2(640, 120))
	flies.lifetime = 5.0
	flies.preprocess = 5.0
	flies.gravity = Vector2.ZERO
	flies.initial_velocity_min = 6.0
	flies.initial_velocity_max = 22.0

func sparks(feet: Vector2) -> void:
	var rising := particles(feet + Vector2(0, -70), Color("aee4ff"), 70, Vector2(30, 70))
	rising.lifetime = 2.5
	rising.one_shot = true
	rising.explosiveness = 0.3
	rising.gravity = Vector2(0, -70)
	rising.initial_velocity_max = 30.0

func shooting_star() -> void:
	var trail := Line2D.new()
	trail.points = PackedVector2Array([Vector2.ZERO, Vector2(-70, -26)])
	trail.width = 3.0
	trail.default_color = Color("fff6d8")
	trail.position = Vector2(330, 190)
	world.add_child(trail)
	var tween := create_tween()
	tween.tween_property(trail, "position", Vector2(760, 350), 0.9)
	tween.parallel().tween_property(trail, "modulate:a", 0.0, 0.9)
	tween.tween_callback(trail.queue_free)

# The tower bell, made in code, so no sound file is needed.
func bell() -> void:
	var rate := 22050
	var data := PackedByteArray()
	data.resize(rate * 3 * 2)
	for i in rate * 3:
		var t := float(i) / rate
		var wave := 0.0
		for part in [[220.0, 0.5, 1.2], [440.0, 0.25, 1.8], [523.0, 0.15, 2.2], [880.0, 0.1, 3.0]]:
			wave += sin(TAU * part[0] * t) * part[1] * exp(-t * part[2])
		data.encode_s16(i * 2, int(wave * 14000 * minf(1.0, t * 200)))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	UI.sound(self, stream).play()

	# A ring of light spreads from the clock with each strike.
	var ring := Line2D.new()
	for i in 49:
		ring.add_point(Vector2.from_angle(TAU * i / 48.0) * 30.0)
	ring.position = CLOCK
	ring.width = 2.0
	ring.default_color = Color(1.0, 0.85, 0.5, 0.8)
	world.add_child(ring)
	var tween := create_tween()
	tween.tween_property(ring, "scale", Vector2.ONE * 9, 2.0)
	tween.parallel().tween_property(ring, "modulate:a", 0.0, 2.0)
	tween.tween_callback(ring.queue_free)

# ---------- camera and story ----------

# Starts close on the tower, then pulls back to show the forest.
func start_camera() -> void:
	var zoom := 2.0
	world.scale = Vector2.ONE * zoom
	world.position = Vector2(-1280, -200) # keeps the right side of the screen on the tower
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(world, "scale", Vector2.ONE, 5.0).set_delay(1.0)
	tween.tween_property(world, "position", Vector2.ZERO, 5.0).set_delay(1.0)

func line(words: String, y: float, size: int, color: Color) -> void:
	var text := UI.label(words, size, color)
	text.position = Vector2(0, y)
	text.size = Vector2(1280, 60)
	text.visible_ratio = 0.0
	add_child(text)
	create_tween().tween_property(text, "visible_ratio", 1.0, words.length() * 0.06)

func play_story() -> void:
	var story := create_tween()
	story.tween_callback(bell)
	story.tween_interval(1.2)
	story.tween_callback(walk_home)
	story.tween_callback(bell)
	story.tween_interval(3.0)
	story.tween_callback(shooting_star)
	story.tween_interval(2.8)
	story.tween_callback(func():
		for who in walkers:
			hop(who.node, 40.0, 2))
	story.tween_callback(line.bind("You made it home.", 40.0, 44, UI.CREAM))
	story.tween_callback(friends if Game.ending == 2 else ghosts)
	story.tween_interval(3.0)
	story.tween_callback(line.bind("All four of you." if Game.ending == 2 else "But not all of you.", 100.0, 44, UI.GOLD))
	story.tween_interval(5.0)
	story.tween_callback(bell)
	story.tween_callback(shooting_star)
	story.tween_callback(line.bind("THE END  -  Press R to play again", 165.0, 24, UI.CREAM))

func _process(delta: float) -> void:
	time += delta
	hand.rotation = time * 0.8 # the clock is running again
	for i in blades.size():
		blades[i].skew = sin(time * 2.0 + blades[i].position.x * 0.02) * 0.25
	for i in stars.size():
		stars[i].modulate.a = 0.6 + 0.4 * sin(time * 2.5 + i * 1.7)
	for who in walkers:
		var pose := "idle"
		if who.walking:
			pose = "walk-a" if int(time * 7) % 2 == 0 else "walk-b"
		who.picture.texture = Game.texture(who.name, pose)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		Game.go("res://Scenes/select.tscn", "MEANWHILE") # a new run, from the start
