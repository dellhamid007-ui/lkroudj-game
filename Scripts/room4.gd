extends Node2D

# The top of the tower. The past (right) and the future (left) are still split.
# Both jump onto their plates at the same moment and the split closes, then both
# leave by the door. The two chosen friends leave alone (ending 1), unless every
# secret was found: then the missing friends come back too (ending 2).
const PLAYER := preload("res://Scenes/player.tscn")
const Dialogue := preload("res://Scripts/dialogue.gd")
const UI := preload("res://Scripts/ui.gd")
const Decor := preload("res://Scripts/room_decor.gd")
const Ruin := preload("res://Scripts/future_ruin.gd")
const EXIT := preload("res://Scenes/exit_zone.tscn")
const BUTTON := preload("res://Scenes/stomp_button.tscn")

const FLOOR_Y := 600.0
const STEP_Y := 520.0
const STAND_HEIGHT := 46.0 # from a player's centre down to their feet
const PLATES := [260.0, 1020.0]   # x of the plate for player 1, player 2
const DOOR_X := 640.0
const SPAWNS := [480.0, 800.0]
const SYNC_MS := 400              # how close the two landings must be

enum State { PLAYING, REUNITING, TALKING, LEAVING, DONE }

var state := State.PLAYING
var players: Array[CharacterBody2D] = []
var halves: Array[Sprite2D] = []
var rift: ColorRect
var rift_shape: CollisionShape2D
var objective: Label
var dialogue := Dialogue.new()
var friends: Array[Sprite2D] = []
var exit_door: Node
var landed := [-100000, -100000] # when each player last landed on their plate
var marks: Array[Label] = []
var split: Array[Node] = [] # the two plate steps, gone once the room is whole

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	block(Rect2(-400, -400, 2080, 1500), Color("17141f"))
	# The tower wall on both sides: broken and cold in the future, warm in the past.
	for i in 2:
		var wall := Decor.picture(self, "wall", Vector2(640 * i, 0), Vector2(4, 4))
		wall.region_enabled = true
		wall.region_rect = Rect2(0, 0, 160, 150)
		wall.modulate = [Color(0.5, 0.55, 0.75), Color.WHITE][i]
		halves.append(wall)
	Decor.torch(self, Vector2(140, 330))
	Decor.torch(self, Vector2(1140, 330))

	brick(Rect2(0, FLOOR_Y, 1280, 144))
	solid(Rect2(-400, FLOOR_Y, 2080, 200))
	solid(Rect2(-40, -600, 40, 1200))
	solid(Rect2(1280, -600, 40, 1200))

	for i in 2:
		var before := get_child_count()
		brick(Rect2(PLATES[i] - 80, STEP_Y, 160, FLOOR_Y - STEP_Y))
		solid(Rect2(PLATES[i] - 80, STEP_Y, 160, FLOOR_Y - STEP_Y), true)
		var button := BUTTON.instantiate()
		button.position = Vector2(PLATES[i], STEP_Y)
		button.hold_time = 0.6
		add_child(button)
		split.append_array(get_children().slice(before))

	var before_ruin := get_child_count()
	Ruin.add(self, FLOOR_Y, [Vector2(60, 60), Vector2(240, 220), Vector2(560, 40), Vector2(420, 260), Vector2(110, 400)], [110.0, 400.0, 590.0])
	for i in 2:
		marks.append(text("", 24, Vector2(PLATES[i] - 150, STEP_Y - 170), 300.0))
		marks[i].add_theme_color_override("font_color", [UI.P1, UI.P2][i])
	split.append_array(get_children().slice(before_ruin)) # gone once the room is whole

	rift = block(Rect2(637, -400, 6, 1500), Color.WHITE)
	rift_shape = solid(Rect2(637, -600, 6, 1200))

	objective = text("Jump onto your plates at the same moment.", 26, Vector2(0, 150), 1280.0)

	for i in 2:
		var player := PLAYER.instantiate()
		player.input_prefix = "p%d" % (i + 1)
		player.position = Vector2(SPAWNS[i], FLOOR_Y - 32)
		add_child(player)
		player.get_node("Camera2D").enabled = false
		players.append(player)

	preload("res://Scripts/egg.gd").hide_in(self, "room4", Vector2(36, FLOOR_Y))

	var camera := Camera2D.new()
	camera.position = Vector2(640, 360)
	add_child(camera)
	add_child(dialogue)
	dialogue.finished.connect(finish)
	if Game.reunited: # back from searching: the split stays closed
		come_back.call_deferred()

func come_back() -> void:
	if Game.eggs.size() >= Game.EGG_COUNT:
		reunite() # the friends appear
		return
	rift.hide()
	merge_room(0.0)
	rift_shape.set_deferred("disabled", true)
	for half in halves:
		half.modulate = Color(1.2, 1.05, 0.85)
	finish()

# ---------- building ----------

func block(rect: Rect2, color: Color) -> ColorRect:
	var node := ColorRect.new()
	node.position = rect.position
	node.size = rect.size
	node.color = color
	add_child(node)
	return node

func brick(area: Rect2) -> void:
	Decor.tiled(self, Decor.MAIN, Rect2(1152, 80, 144, 112), area, Color(2.6, 2.1, 1.9))
	Decor.tiled(self, Decor.MAIN, Rect2(1152, 48, 112, 16), Rect2(area.position, Vector2(area.size.x, 16)), Color(3.2, 2.5, 2.0))

func solid(rect: Rect2, one_way := false) -> CollisionShape2D:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	body.add_child(collision)
	add_child(body)
	return collision

func text(words: String, size: int, pos: Vector2, width: float) -> Label:
	var label := UI.label(words, size)
	label.position = pos
	label.size.x = width
	add_child(label)
	return label

# One single room: one wall with the great clock in the middle, no steps.
func merge_room(seconds: float) -> void:
	if has_meta("grade"):
		get_meta("grade").set_shader_parameter.call_deferred("split", 0.0)
		get_meta("grade").set_shader_parameter.call_deferred("left_tint", Color(1.08, 1.0, 0.93))
	for node in split:
		if node is StaticBody2D:
			node.get_child(0).set_deferred("disabled", true)
		node.queue_free()
	split.clear()
	# The steps are gone, so bring both players down to the ground.
	for player in players:
		create_tween().tween_property(player, "position:y", FLOOR_Y - STAND_HEIGHT, 0.35) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var whole := Node2D.new()
	add_child(whole)
	move_child(whole, halves[1].get_index() + 1) # behind the torches and players
	var wall := Decor.picture(whole, "wall", Vector2.ZERO, Vector2(4, 4))
	wall.region_enabled = true
	wall.region_rect = Rect2(75, 0, 320, 180)
	Decor.picture(whole, "clock_empty", Vector2(448, 78), Vector2(8, 8))
	var hand := Sprite2D.new()
	hand.texture = load("res://Sprites/tower/minute_hand.png")
	hand.position = Vector2(640, 270)
	hand.scale = Vector2.ONE * 3.4
	whole.add_child(hand)
	hand.create_tween().set_loops().tween_property(hand, "rotation", TAU, 8.0).from(0.0)
	if seconds > 0:
		whole.modulate.a = 0.0
		create_tween().tween_property(whole, "modulate:a", 1.0, seconds)

# ---------- running ----------

func on_plate(i: int) -> bool:
	var player := players[i]
	return player.is_on_floor() and absf(player.position.x - PLATES[i]) < 60.0 \
			and player.position.y < STEP_Y

func _physics_process(_delta: float) -> void:
	if state == State.LEAVING:
		if friends.is_empty() and Game.eggs.size() >= Game.EGG_COUNT:
			reunite() # the last secret was up here
			return
		if at_door(0) and at_door(1):
			state = State.DONE
			Game.ending = 2 if Game.eggs.size() >= Game.EGG_COUNT else 1
			Game.go("res://Scenes/ending.tscn", "TOGETHER" if Game.ending == 2 else "OUTSIDE")
		return
	if state != State.PLAYING:
		return
	for i in 2:
		if on_plate(i) and players[i].landed_at != landed[i]:
			landed[i] = players[i].landed_at
			show_landing(i)
	if on_plate(0) and on_plate(1):
		var first: int = players[0].landed_at
		var second: int = players[1].landed_at
		var recent := Time.get_ticks_msec() - maxi(first, second) < 200
		if recent and absi(first - second) <= SYNC_MS:
			reunite()
		elif not recent:
			objective.text = "Out of sync... Count to three and jump together."

# A mark over each plate says who landed first and by how much.
func show_landing(i: int) -> void:
	var other := 1 - i
	var gap: int = landed[i] - landed[other]
	if gap >= 0 and gap < 3000:
		flash(other, "FIRST" if gap > SYNC_MS else "TOGETHER")
		flash(i, "+%.1f s" % (gap / 1000.0))
	else:
		flash(i, "LANDED")

func flash(i: int, words: String) -> void:
	marks[i].text = words
	marks[i].modulate.a = 1.0
	var tween := marks[i].create_tween()
	tween.tween_interval(1.5)
	tween.tween_property(marks[i], "modulate:a", 0.0, 0.8)

func at_door(i: int) -> bool:
	return players[i].is_on_floor() and absf(players[i].position.x - DOOR_X) < 40.0

func reunite() -> void:
	state = State.REUNITING
	Game.reunited = true
	if Game.eggs.size() >= Game.EGG_COUNT:
		Countdown.stop() # found them all in time
	objective.text = ""
	for player in players:
		player.set_physics_process(false)
		player.sprite.texture = Game.texture(player.character, "idle")
	rift_shape.set_deferred("disabled", true)

	Game.ending = 2 if Game.eggs.size() >= Game.EGG_COUNT else 1
	var missing := []
	for character in Game.CHARACTERS:
		if character not in Game.picks.values():
			missing.append(character)

	# The split closes, both times take the same colour, the friends return.
	var tween := create_tween().set_parallel()
	tween.tween_property(rift, "modulate:a", 0.0, 0.3)
	merge_room(1.5)
	for half in halves:
		tween.tween_property(half, "modulate", Color(1.2, 1.05, 0.85), 1.5)
	if Game.ending == 2:
		for i in 2:
			var friend := Sprite2D.new()
			friend.texture = Game.texture(missing[i], "idle")
			friend.scale = Vector2.ONE * 128.0 / friend.texture.get_height()
			friend.position = Vector2([500.0, 780.0][i], FLOOR_Y - 64)
			friend.flip_h = i == 1
			friend.modulate.a = 0.0
			add_child(friend)
			friends.append(friend)
			tween.tween_property(friend, "modulate:a", 1.0, 1.0).set_delay(1.2)

	await tween.finished
	state = State.TALKING
	players[0].sprite.flip_h = false
	players[1].sprite.flip_h = true
	if Game.ending == 2:
		dialogue.play([
			[missing[0], "You found every secret we left behind!", false],
			[Game.picks["p1"], "They led us to you.", false],
			[missing[1], "The clock is ticking the same for all of us now.", true],
			[Game.picks["p2"], "Then let's go home. All four of us.", true],
		])
	else:
		dialogue.play([
			[Game.picks["p1"], "We're back in the same time... but they're not here.", false],
			[Game.picks["p2"], "Maybe we missed something on the way up.", true],
			[Game.picks["p1"], "The tower is about to explode! Search through the secret doors, or leave now.", false],
		])

# After the talk the door opens and the players walk out themselves.
func finish() -> void:
	state = State.LEAVING
	if exit_door == null:
		exit_door = EXIT.instantiate()
		exit_door.position = Vector2(DOOR_X, FLOOR_Y)
		add_child(exit_door)
		move_child(exit_door, players[0].get_index()) # behind the players
		exit_door.open()
	for player in players:
		player.set_physics_process(true)
	objective.text = "Walk through the door together."
	objective.show()
	if Game.eggs.size() < Game.EGG_COUNT:
		Countdown.start() # does nothing if it is already running
		objective.text = "Leave together, or search through a secret door."

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.physical_keycode == KEY_ESCAPE and state == State.TALKING:
		dialogue.stop()
		finish()
