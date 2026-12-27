extends CanvasLayer

# Autoload "ClockVoice".
# 1. In the middle of each room a clock named "?" talks to the two players.
# This file is only for the speech.
# 3. After the talk in the last level the tower starts to fall. A hidden door
#    leads back to older levels. If the time runs out, nobody gets out.

const FONT := preload("res://Fonts/PixelifySans.ttf")
const GOLD := Color("e8b86d")
const CREAM := Color("f6efe2")
const ROOM4_DELAY := 15.0 # seconds before he talks in the last level

# The talks, by scene file name. Change the words as you like.
# 0 = first player, 1 = second player, 2 = the clock.
# {a} and {b} become the names of the two missing friends.
const LINES := {
	"main": [
		[2, "Do not go."],
		[0, "Did you hear that?"],
		[1, "Probably just the old clock. Come on."],
	],
	"room2": [
		[2, "Stay... please."],
		[0, "That sound again."],
		[1, "Ignore it. Keep moving."],
	],
	"room3": [
		[2, "Don't walk away from here."],
		[1, "...Did you hear it?"],
		[0, "I heard nothing. Let's go."],
	],
	"room4": [
		[2, "Are you leaving us alone?"],
		[0, "Wait. I know that voice."],
		[1, "It's {a} and {b}!"],
		[0, "They're still here. We can't just leave them."],
		[1, "Let's close this split first. Then we find them."],
	],
}

const CAST := ["abdelhamid", "adnane", "anes", "maram"]

# The same dialogue box as the cutscenes, with a clock face for "?".
class ClockDialogue extends "res://Scripts/dialogue.gd":
	func face(character: String) -> Texture2D:
		if character != "?":
			blip.pitch_scale = 1.0
			return super(character)
		blip.pitch_scale = 0.55 # a deeper voice for the clock
		var image: Image = load("res://Sprites/tower/clock_empty.png").get_image()
		if image.is_compressed():
			image.decompress()
		var middle := Vector2(image.get_size()) / 2.0
		for hand in [Vector2(-0.18, -0.12), Vector2(0.02, -0.32)]:
			for step in 40:
				var point := Vector2i(middle + hand * image.get_width() * step / 39.0)
				image.set_pixelv(point, Color("17141f"))
		return ImageTexture.create_from_image(image)

var scene: Node
var level := ""
var heard := {} # each level's speech plays once, not again after R
var waited := 0.0

var talking := false

var dialogue: ClockDialogue
var shade: ColorRect

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS # keeps working while the game is paused
	build_dialogue()

# ---------- watching the levels ----------

func _process(delta: float) -> void:
	if get_tree().current_scene != scene:
		enter(get_tree().current_scene)
	if level == "room4" and not talking and not Game.reunited:
		waited += delta
		if waited >= ROOM4_DELAY:
			speak()

func enter(new_scene: Node) -> void:
	scene = new_scene
	level = ""
	waited = 0.0
	talking = false
	dialogue.stop()
	shade.color.a = 0.0
	if scene == null:
		return
	level = scene.scene_file_path.get_file().get_basename()
	if level == "menu" or level == "select":
		heard.clear()
	# The middle of each room: the moment its first puzzle is solved.
	if level == "main":
		listen("HBoxContainer/Right/SubViewport/Past/Soil", "planted", 0)
	elif level == "room2":
		listen("HBoxContainer/Right/SubViewport/Past/Bridge", "braced", 1)
	elif level == "room3":
		listen("HBoxContainer/Right/SubViewport/Past/Clock", "hour_changed", 1)

func listen(path: String, signal_name: String, argument_count: int) -> void:
	var node := scene.get_node_or_null(path)
	if node and node.has_signal(signal_name):
		var action := speak.unbind(argument_count) if argument_count > 0 else speak
		node.connect(signal_name, action, CONNECT_DEFERRED)
	else:
		push_warning("ClockVoice: could not find %s in %s" % [signal_name, level])

# ---------- the talking clock ----------

func speak() -> void:
	if talking or heard.has(level) or not LINES.has(level):
		return
	heard[level] = true
	talking = true
	var speaking_in := scene
	get_tree().paused = true
	show_objective(false)
	# The room goes dark for a moment before the voice.
	var tween := create_tween()
	tween.tween_property(shade, "color:a", 0.45, 0.8)
	await tween.finished
	if scene != speaking_in:
		return
	var players := [Game.picks["p1"], Game.picks["p2"], "?"]
	var friends := CAST.filter(func(who): return not who in players)
	var names := {"a": friends[0].capitalize(), "b": friends[1].capitalize()}
	var script := []
	for entry in LINES[level]:
		script.append([players[entry[0]], entry[1].format(names), entry[0] == 1])
	dialogue.play(script)

func stop_talking() -> void:
	dialogue.stop()
	create_tween().tween_property(shade, "color:a", 0.0, 0.4)
	# Wait two frames so the same key press does not also act in the game.
	await get_tree().process_frame
	await get_tree().process_frame
	talking = false
	get_tree().paused = false
	show_objective(true)

# Only the last level has an instruction line under the dialogue box.
func show_objective(shown: bool) -> void:
	if scene and "objective" in scene:
		scene.objective.visible = shown

func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if talking and dialogue.active() and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		stop_talking()

# ---------- building the screens ----------

func make_label(words: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func panel_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = GOLD
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	return style

func build_dialogue() -> void:
	var under := CanvasLayer.new()
	under.layer = 1
	add_child(under)
	shade = ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.1, 0.0)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(shade)
	dialogue = ClockDialogue.new()
	add_child(dialogue)
	dialogue.finished.connect(stop_talking)
