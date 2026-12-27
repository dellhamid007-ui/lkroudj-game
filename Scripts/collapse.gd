extends CanvasLayer
# Ending 3: time ran out and the clock tower explodes.

const UI := preload("res://Scripts/ui.gd")
var screen := ColorRect.new()

func _ready() -> void:
	layer = 13
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	screen.hide()

func explode() -> void:
	ClockVoice.dialogue.stop()
	Juice.play("boom", 1.0, 0.0)
	get_tree().paused = true
	for child in screen.get_children():
		child.queue_free()
	screen.color = Color.WHITE
	screen.show()
	create_tween().tween_property(screen, "color", Color("140d18"), 1.5)
	for i in 60: # stones thrown from the middle
		var stone := ColorRect.new()
		stone.size = Vector2.ONE * randf_range(12, 60)
		stone.position = Vector2(640, 360)
		stone.color = Color("6b5a72").darkened(randf() * 0.5)
		screen.add_child(stone)
		var away := Vector2.from_angle(randf() * TAU) * randf_range(500, 900)
		create_tween().tween_property(stone, "position", stone.position + away, randf_range(0.8, 2.0))
	var shake := create_tween()
	for i in 20:
		shake.tween_property(self, "offset", Vector2(randf_range(-14, 14), randf_range(-14, 14)), 0.06)
	shake.tween_property(self, "offset", Vector2.ZERO, 0.06)
	shake.tween_interval(1.0)
	shake.tween_callback(words)

func words() -> void:
	var text := UI.label("Midnight.\n\nThe clock struck one last time,\nand no one walked out.\n\nSecrets found: %d / %d\nR: turn back time     N: main menu" % [Game.eggs.size(), Game.EGG_COUNT], 36)
	text.set_anchors_preset(Control.PRESET_FULL_RECT)
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	screen.add_child(text)

func _input(event: InputEvent) -> void:
	if screen.visible and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		if event.physical_keycode == KEY_R:
			# Back to the top floor, secrets kept, with a new countdown.
			leave("res://Scenes/room4.tscn")
		elif event.physical_keycode == KEY_N:
			leave("res://Scenes/menu.tscn")

func leave(path: String) -> void:
	screen.hide()
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
