extends Control
const Decor = preload("res://Scripts/room_decor.gd")
const Hints = preload("res://Scripts/hints.gd")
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
	# Each page holds the other player's clue. P1 is the future, P2 the past.
	Hints.add(future, -720, 400, "Press Down on a plank to brace it.\nYou only have 3 braces, so ask which planks are broken.")
	Hints.add(past, -720, 400, "Tell your friend which planks are broken.\nOnce across, find the stone plate past the exit and jump on it. The doors won't stay open long.")
	past_hint = Label.new()
	past_hint.position = Vector2(660, 90)
	past_hint.add_theme_font_size_override("font_size", 20)
	add_child(past_hint)
	move_child(past_hint, win_screen.get_index())

func _physics_process(_delta: float) -> void:
	past_hint.text = "Braces left: %d" % past.get_node("Bridge").braces
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	if won and event is InputEventKey and event.pressed and event.physical_keycode == KEY_N:
		get_tree().change_scene_to_file("res://Scenes/room3.tscn")
