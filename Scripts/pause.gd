extends CanvasLayer
# Autoload "Pause": Esc opens a pause menu during a level.

const UI := preload("res://Scripts/ui.gd")
const LEVELS := ["tower", "main", "room2", "room3", "gears", "room4"]

var screen := ColorRect.new()
var column := VBoxContainer.new()
var restart_button: Button
var sound_button: Button
var screen_button: Button
var controls := PanelContainer.new()
var center := CenterContainer.new()

func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	screen.color = Color(0.05, 0.03, 0.1, 0.85)
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	column.add_child(UI.label("PAUSED", 72, UI.GOLD))
	add_button("Resume", close)
	restart_button = add_button("Restart room", restart)
	add_button("Controls", show_controls)
	sound_button = add_button("Sound: On", toggle_sound)
	screen_button = add_button("Fullscreen: Off", toggle_fullscreen)
	add_button("Main menu", main_menu)
	build_controls()
	screen.hide()

func add_button(words: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(360, 62)
	button.add_theme_font_override("font", UI.FONT)
	button.add_theme_font_size_override("font_size", 32)
	button.add_theme_color_override("font_color", UI.CREAM)
	for state in ["font_focus_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(state, Color("1e1b2e"))
	var chosen := UI.panel(UI.GOLD, UI.CREAM)
	button.add_theme_stylebox_override("normal", UI.panel())
	button.add_theme_stylebox_override("hover", chosen)
	button.add_theme_stylebox_override("pressed", chosen)
	button.add_theme_stylebox_override("focus", chosen)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	column.add_child(button)
	return button

func build_controls() -> void:
	controls.add_theme_stylebox_override("panel", UI.panel())
	controls.custom_minimum_size = Vector2(640, 420)
	var inside := VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	inside.add_theme_constant_override("separation", 24)
	controls.add_child(inside)
	inside.add_child(UI.label("PLAYER 1", 32, UI.P1))
	inside.add_child(UI.label("A / D move (Q / D on AZERTY)\nW jump (Z on AZERTY), S crouch\nE grab and confirm", 24))
	inside.add_child(UI.label("PLAYER 2", 32, UI.P2))
	inside.add_child(UI.label("Arrows move, jump and crouch\nEnter grab and confirm", 24))
	inside.add_child(UI.label("Enter / E / Esc to go back", 18, UI.GOLD))
	controls.hide()
	center.add_child(controls)

func show_controls() -> void:
	column.hide()
	controls.show()
	get_viewport().gui_release_focus()

func hide_controls() -> void:
	controls.hide()
	column.show()
	column.get_child(1).grab_focus()

# Mutes the Master bus, so it covers every sound and stays off between rooms.
func toggle_sound() -> void:
	var muted := not AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, muted)
	sound_button.text = "Sound: Off" if muted else "Sound: On"

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,
			DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func toggle_fullscreen() -> void:
	var wanted := not is_fullscreen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if wanted else DisplayServer.WINDOW_MODE_WINDOWED)
	screen_button.text = "Fullscreen: On" if wanted else "Fullscreen: Off"

func level_name() -> String:
	var scene := get_tree().current_scene
	return scene.scene_file_path.get_file().get_basename() if scene else ""

func can_open() -> bool:
	var level := level_name()
	# Already paused means a story screen, secret menu or transition is up.
	if get_tree().paused or level not in LEVELS:
		return false
	var scene := get_tree().current_scene
	# In these two, Esc skips dialogue.
	if level == "tower":
		return scene.state == scene.State.PLAYING
	if level == "room4":
		return scene.state != scene.State.TALKING
	return true

func open() -> void:
	var scene := get_tree().current_scene
	restart_button.visible = level_name() not in ["tower", "room4"] or scene.state == scene.State.PLAYING
	get_tree().paused = true
	screen_button.text = "Fullscreen: On" if is_fullscreen() else "Fullscreen: Off"
	screen.show()
	column.get_child(1).grab_focus()

func close() -> void:
	controls.hide()
	column.show()
	screen.hide()
	get_tree().paused = false

func restart() -> void:
	close()
	get_tree().reload_current_scene()

func main_menu() -> void:
	close()
	get_tree().change_scene_to_file("res://Scenes/menu.tscn")

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if controls.visible:
		if event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_E]:
			hide_controls()
		get_viewport().set_input_as_handled()
		return
	if event.physical_keycode == KEY_ESCAPE:
		if screen.visible:
			close()
		elif can_open():
			open()
		else:
			return
		get_viewport().set_input_as_handled()
	elif screen.visible:
		# W / S / E, like the main menu. Arrows and Enter already work.
		var focus := get_viewport().gui_get_focus_owner() as Button
		if focus and event.physical_keycode == KEY_W:
			focus.find_prev_valid_focus().grab_focus()
		elif focus and event.physical_keycode == KEY_S:
			focus.find_next_valid_focus().grab_focus()
		elif focus and event.physical_keycode == KEY_E:
			focus.pressed.emit()
		get_viewport().set_input_as_handled()
