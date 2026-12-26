extends CanvasLayer
# "Level completed" after the first visit to the tower.

const UI := preload("res://Scripts/ui.gd")
var screen := ColorRect.new()

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.name = "Label"
	screen.add_child(label)
	add_child(screen)
	Game.style_win_screen(screen) # the same screen as after every floor
	screen.hide()

func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if screen.visible or scene == null or not scene.scene_file_path.ends_with("/tower.tscn"):
		return
	if scene.state == scene.State.LEAVING:
		screen.show()
		get_tree().paused = true

func _input(event: InputEvent) -> void:
	if not (screen.visible and event is InputEventKey and event.pressed and not event.echo):
		return
	get_viewport().set_input_as_handled()
	if event.physical_keycode in [KEY_N, KEY_R]:
		var scene := get_tree().current_scene
		var path: String = scene.NEXT_SCENE if event.physical_keycode == KEY_N else scene.scene_file_path
		screen.hide()
		get_tree().paused = false
		get_tree().change_scene_to_file(path)
