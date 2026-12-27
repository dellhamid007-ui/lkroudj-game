extends Node2D

# The clock breaks and splits the two friends in time.
# Left = P1, future (broken tower). Right = P2, past (the old tower, still whole).
# E / Enter: next line. Escape: skip.

const NEXT_SCENE := "res://Scenes/main.tscn"
const Dialogue := preload("res://Scripts/dialogue.gd")
const UI := preload("res://Scripts/ui.gd")
const ART := "res://Sprites/tower/"
const FLOOR_Y := 600.0

# [speaker, line]. 0 = first player, 1 = second.
const LINES := [
	[0, "The walls... they're cracking! Everything is falling apart!"],
	[1, "What are you talking about? It's beautiful. It looks brand new."],
	[0, "Brand new? This place is a ruin. And where are you?"],
	[1, "Right by the clock. Where are YOU?"],
	[0, "Right by the clock. But I can't see you, I can only hear you."],
	[1, "The clock broke... and split us in time."],
	[0, "So you're in the old tower, and I'm in what's left of it."],
	[1, "Then whatever I do here might change things for you."],
	[0, "Keep talking to me. We find them, and we get out together."],
]

var halves: Array[Node2D] = []
var dialogue := Dialogue.new()
var fade: ColorRect
var shake := 0.0
var leaving := false

func _ready() -> void:
	if Countdown.running(): # a visit through a secret door: no story again
		get_tree().change_scene_to_file.call_deferred(NEXT_SCENE)
		set_process(false)
		return
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build_half(0, true)
	build_half(1, false)
	build_divider()
	add_child(dialogue)
	dialogue.finished.connect(leave)
	fade = Dialogue.make_fade(self)
	fade.color = Color.WHITE # the flash of the clock breaking
	shake = 18.0
	var tween := create_tween()
	tween.tween_property(fade, "color:a", 0.0, 1.4)
	tween.tween_callback(start_dialogue)

func build_half(side: int, broken: bool) -> void:
	var window := Control.new()
	window.position = Vector2(640 * side, 0)
	window.size = Vector2(640, 720)
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(window)
	var world := Node2D.new()
	window.add_child(world)
	halves.append(world)

	var tint := Color(0.55, 0.55, 0.7) if broken else Color(1.15, 1.08, 0.95)
	picture(world, ART + "wall.png", Vector2(-600, 0), 4.0, tint)
	var clock := picture(world, ART + "clock_empty.png", Vector2(222, 150), 5.0, tint)
	var hand := picture(world, ART + "minute_hand.png", Vector2.ZERO, 2.1, tint)
	hand.centered = true
	hand.position = clock.position + Vector2(120, 120)
	if broken:
		hand.rotation = 2.3 # stopped, hanging crooked
		add_damage(world)
	else:
		var spin := create_tween().set_loops()
		spin.tween_property(hand, "rotation", TAU, 6.0).from(0.0)

	var character: String = Game.picks["p%d" % (side + 1)]
	var actor := Sprite2D.new()
	actor.texture = Game.texture(character, "idle")
	actor.scale = Vector2.ONE * 128.0 / actor.texture.get_height()
	actor.position = Vector2(320, FLOOR_Y - 64)
	world.add_child(actor)

	var title := UI.label("FUTURE" if broken else "PAST", 30, UI.P1 if broken else UI.P2)
	title.position = Vector2(0, 650)
	title.size = Vector2(640, 40)
	window.add_child(title)

func picture(parent: Node, path: String, pos: Vector2, size: float, tint: Color) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(path)
	sprite.centered = false
	sprite.position = pos
	sprite.scale = Vector2.ONE * size
	sprite.modulate = tint
	parent.add_child(sprite)
	return sprite

# Cracks in the wall and fallen stones on the floor.
func add_damage(world: Node2D) -> void:
	var cracks := [
		[Vector2(90, 0), Vector2(120, 90), Vector2(95, 160), Vector2(140, 250), Vector2(125, 320)],
		[Vector2(560, 0), Vector2(520, 70), Vector2(545, 150), Vector2(490, 230)],
		[Vector2(330, 130), Vector2(300, 190), Vector2(345, 250), Vector2(320, 330), Vector2(355, 390)],
	]
	for points in cracks:
		var line := Line2D.new()
		line.points = PackedVector2Array(points)
		line.width = 6.0
		line.default_color = Color("0d0b12")
		world.add_child(line)
	for stone in [Vector3(70, 34, 0.3), Vector3(150, 20, -0.5), Vector3(470, 28, 0.8), Vector3(560, 42, -0.2)]:
		var rock := Polygon2D.new()
		var r: float = stone.y
		rock.polygon = PackedVector2Array([Vector2(-r, 0), Vector2(-r * 0.6, -r * 0.8), Vector2(r * 0.4, -r), Vector2(r, -r * 0.3), Vector2(r * 0.8, 0)])
		rock.position = Vector2(stone.x, FLOOR_Y)
		rock.skew = stone.z * 0.4
		rock.color = Color("4a4458")
		world.add_child(rock)

func build_divider() -> void:
	var line := ColorRect.new()
	line.position = Vector2(636, 0)
	line.size = Vector2(8, 720)
	line.color = UI.GOLD
	add_child(line)

func start_dialogue() -> void:
	var lines := []
	for entry in LINES:
		lines.append([Game.picks["p%d" % (entry[0] + 1)], entry[1], entry[0] == 1])
	dialogue.play(lines)

func _process(delta: float) -> void:
	shake = move_toward(shake, 0.0, 12.0 * delta)
	for half in halves:
		half.position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake))

func leave() -> void:
	if leaving:
		return
	leaving = true
	dialogue.stop()
	Game.go(NEXT_SCENE, "FLOOR 1", "The Seed")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		leave()
