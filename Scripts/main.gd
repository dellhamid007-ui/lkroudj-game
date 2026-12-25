extends Control

# Links the past (right screen) with the future (left screen) and ends the room.

@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future
@onready var win_screen: Control = $WinScreen

var won := false

func _ready() -> void:
	# Box: wherever the past player leaves it, the future player finds it.
	past.get_node("Box").landed.connect(_on_past_box_landed)
	# Seed: planted in the past, a tree in the future.
	past.get_node("Soil").planted.connect(future.get_node("Tree").grow)
	# Button in the future opens the door in the past.
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)

func _on_past_box_landed() -> void:
	var future_box := future.get_node("Box")
	if not future_box.held:
		future_box.global_position = past.get_node("Box").global_position

func _physics_process(_delta: float) -> void:
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
	if won and event is InputEventKey and event.pressed and event.physical_keycode == KEY_N:
		get_tree().change_scene_to_file("res://Scenes/room2.tscn")
