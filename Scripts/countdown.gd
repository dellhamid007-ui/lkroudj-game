extends CanvasLayer
# Autoload "Countdown": the time left before the clock tower explodes.

const SEARCH_TIME := 180.0
const UI := preload("res://Scripts/ui.gd")

var time_left := -1.0 # -1 means not running
var clock: Label
var door = preload("res://Scripts/secret_door.gd").new()
var collapse = preload("res://Scripts/collapse.gd").new()
var done = preload("res://Scripts/level_done.gd").new()

func _ready() -> void:
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	clock = UI.label("", 34)
	clock.position = Vector2(0, 12)
	clock.size.x = 1280
	add_child(clock)
	for part in [door, collapse, done]:
		add_child(part)

func start() -> void:
	if time_left < 0:
		time_left = SEARCH_TIME

func stop() -> void:
	time_left = -1.0

func running() -> bool:
	return time_left > 0

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene:
		var level := scene.scene_file_path.get_file().get_basename()
		if level in ["menu", "select"]:
			time_left = -1.0
			Game.reunited = false
			Game.eggs.clear()
		elif level == "ending":
			time_left = -1.0 # they got out in time
	clock.visible = running()
	if not running() or get_tree().paused:
		return
	time_left = maxf(time_left - delta, 0.0)
	var seconds := ceili(time_left)
	clock.text = "The tower explodes in %d:%02d" % [seconds / 60, seconds % 60]
	clock.modulate = Color("ff5a4a") if seconds <= 30 else Color.WHITE
	if time_left == 0:
		time_left = -1.0
		clock.hide()
		door.close()
		collapse.explode()
