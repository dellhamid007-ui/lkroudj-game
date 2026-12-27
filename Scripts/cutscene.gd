extends Node2D

# Opening cutscene: the two chosen friends talk outside the clock tower, then walk in.
# Advance the dialogue with E or Enter. Escape skips the whole scene.

const NEXT_SCENE := "res://Scenes/tower.tscn"
const Dialogue := preload("res://Scripts/dialogue.gd")
const Outdoor := preload("res://Scripts/outdoor.gd")
const STEP_SOUND := preload("res://Sounds/footstep_grass.mp3")
const ART := "res://Sprites/cutscene/"

const GROUND_Y := 600.0
const DOOR_X := 1080.0      # where the players vanish
const WALK_SPEED := 170.0
const STEP_EVERY := 0.32     # seconds between footstep sounds

# [speaker, line]. 0 = first player, 1 = second. {a} {b} are the missing friends.
const LINES := [
	[0, "{a} and {b} are missing. This is the last place their phones showed up..."],
	[1, "The old clock tower? They never said they'd come here."],
	[0, "Everyone says this tower broke years ago. Why would they come here?"],
	[0, "Look at the clock. It hasn't moved since we arrived."],
	[1, "You think they went inside?"],
	[0, "Only one way to find out."],
	[1, "Fine. But we stick together."],
]

var actors: Array[Sprite2D] = []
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

	add_child(Outdoor.new())
	build_actors()
	add_child(dialogue)
	dialogue.finished.connect(func(): walking = true)
	steps.stream = STEP_SOUND
	add_child(steps)
	fade = Dialogue.make_fade(self)
	fade_to(0.0, 1.2).finished.connect(start_dialogue)

func build_actors() -> void:
	for i in 2:
		var actor := Sprite2D.new()
		actor.texture = Game.texture(names[i], "idle")
		actor.scale = Vector2.ONE * 128.0 / actor.texture.get_height()
		actor.position = Vector2([150.0, 330.0][i], GROUND_Y - 64)
		actor.flip_h = i == 1 # they face each other
		actor.self_modulate = Color(0.8, 0.84, 1.05) # moonlight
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
