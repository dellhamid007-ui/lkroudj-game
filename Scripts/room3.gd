extends Control

@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future
@onready var win_screen: Control = $WinScreen

var won := false

func _ready() -> void:
	past.get_node("Clock").hour_changed.connect(future.get_node("ClockPlatform").set_hour)
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)

func _physics_process(_delta: float) -> void:
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
