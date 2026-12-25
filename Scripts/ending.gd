extends Control

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var background := ColorRect.new()
	background.color = Color.BLACK
	add_child(background)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var colors := [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW]
	for i in 4:
		var friend := ColorRect.new()
		friend.color = colors[i]
		friend.position = Vector2(280 + i * 190, 220)
		friend.size = Vector2(150, 220)
		add_child(friend)
		if i == 0 or i == 3:
			create_tween().tween_property(friend, "modulate:a", 0.0, 4.0).set_delay(2.0)

	var label := Label.new()
	label.text = "You made it home. But not all of you.\nPress R to play again"
	label.position = Vector2(280, 500)
	label.size = Vector2(720, 100)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_R:
		get_tree().change_scene_to_file("res://Scenes/main.tscn")
