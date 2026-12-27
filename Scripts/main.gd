extends Control

@onready var past: Node2D = $HBoxContainer/Right/SubViewport/Past
@onready var future: Node2D = $HBoxContainer/Left/SubViewport/Future

@onready var win_screen: Control = $WinScreen
var won := false
const Decor = preload("res://Scripts/room_decor.gd")
const Hints = preload("res://Scripts/hints.gd")

func _ready() -> void:
	Game.style_win_screen(win_screen)
	preload("res://Scripts/egg.gd").hide_in.call_deferred(past, "room1", Vector2(-740, 584))
	Decor.apply(past, false)
	Decor.apply(future, true)
	var ruin := preload("res://Scripts/future_ruin.gd").add(future, 584.0,
			[Vector2(-620, 250), Vector2(-330, 180), Vector2(-60, 300), Vector2(190, 140), Vector2(480, 270), Vector2(720, 200)],
			[-640.0, -250.0, 60.0, 300.0, 640.0])
	future.move_child(ruin, 1) # in front of the back wall, behind everything else
	past.get_node("Box").landed.connect(_on_past_box_landed)
	past.get_node("Soil").planted.connect(future.get_node("Tree").grow)
	future.get_node("StompButton").pressed_changed.connect(past.get_node("Door").set_open)
	# Each page holds the other player's clue. P1 is the future, P2 the past.
	Hints.add(future, 420, 584, "The acorn sleeps high, far to the right of where you woke.\nYour crate waits far to the left. Give the acorn to the brown earth.")
	Hints.add(past, -200, 584, "Wait for the tree. Your crate is far to the left, bring it.\nClimb, then jump hard on the stone plate up high.")

func _on_past_box_landed() -> void:
	var future_box := future.get_node("Box")
	if not future_box.held:
		future_box.global_position = past.get_node("Box").global_position

func _physics_process(_delta: float) -> void:
	if not won and past.get_node("Exit").has_player() and future.get_node("Exit").has_player():
		won = true
		win_screen.show()

func _unhandled_input(event: InputEvent) -> void:
	if won and event is InputEventKey and event.pressed and event.physical_keycode == KEY_N:
		Game.go("res://Scenes/room2.tscn", "FLOOR 2", "The Bridge")
	if won and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene() # replay; during play R is held (extras.gd)
