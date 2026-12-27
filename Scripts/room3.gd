extends Control
const Decor = preload("res://Scripts/room_decor.gd")
const Hints = preload("res://Scripts/hints.gd")
@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future

@onready var win_screen: Control = $WinScreen
var won := false

func _ready() -> void:
	Game.style_win_screen(win_screen)
	preload("res://Scripts/egg.gd").hide_in.call_deferred(past, "room3", Vector2(-740, 400))
	Decor.apply(past, false, 400.0)
	Decor.apply(future, true, 400.0)
	past.get_node("Clock").hour_changed.connect(future.get_node("ClockPlatform").set_hour)
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)
	# Each page holds the other player's clue. P1 is the future, P2 the past.
	Hints.add(future, -720, 400, "A watch near the locked door moves your friend's floor.\nStand by it and press Enter.")
	Hints.add(past, -720, 400, "Tell your friend when to stop turning time.\nThen jump on the stone plate hidden past the exit.")

func _physics_process(_delta: float) -> void:
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if won and event is InputEventKey and event.pressed and event.physical_keycode == KEY_N:
		Game.go("res://Scenes/gear_floor.tscn", "FLOOR 4", "The Gears")
	if won and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene() # replay; during play R is held (extras.gd)
