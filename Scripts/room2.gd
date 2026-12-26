extends Control
const Decor = preload("res://Scripts/room_decor.gd")
@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future
@onready var win_screen: Control = $WinScreen

var won := false
var past_hint: Label

func _ready() -> void:
	Decor.apply(past, false, 400.0)
	Decor.apply(future, true, 400.0)
	past.get_node("Bridge").braced.connect(future.get_node("Bridge").reinforce)
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)
	add_hint("FUTURE\nZQSD or WASD to move\nWhich planks are rotten? Tell your friend.\nJump on the button. R restarts.", 20)
	past_hint = add_hint("", 660)

func add_hint(text: String, x: float) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(x, 20)
	label.add_theme_font_size_override("font_size", 20)
	add_child(label)
	move_child(label, win_screen.get_index())
	return label

func _physics_process(_delta: float) -> void:
	past_hint.text = "PAST\nArrows to move\nPress Down on a plank to fix it.\nBraces left: %d. R restarts." % past.get_node("Bridge").braces
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	if won and event is InputEventKey and event.pressed and event.physical_keycode == KEY_N:
		get_tree().change_scene_to_file("res://Scenes/room3.tscn")
