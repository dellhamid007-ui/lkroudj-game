extends Control

@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future
@onready var win_screen: Control = $WinScreen

var won := false
const Decor = preload("res://Scripts/room_decor.gd")

func _ready() -> void:
	Decor.apply(past, false)
	Decor.apply(future, true)
	past.get_node("Box").landed.connect(_on_past_box_landed)
	past.get_node("Soil").planted.connect(future.get_node("Tree").grow)
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)
	add_hint("FUTURE\nWait for your friend to plant the seed.\nUse the box to climb the tree.\nJump on the button. E grabs, R restarts.", 20)
	add_hint("PAST\nStand on the box to reach the seed.\nPlant it in the brown soil.\nArrows move, Enter grabs.", 660)

func add_hint(text: String, x: float) -> void:
	var label := Label.new()
	label.text = text
	label.position = Vector2(x, 20)
	label.add_theme_font_size_override("font_size", 20)
	add_child(label)
	move_child(label, win_screen.get_index())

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
