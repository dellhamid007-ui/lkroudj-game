extends CanvasLayer

# Autoload "Extras": the pause menu and controller buttons.

const UI := preload("res://Scripts/ui.gd")
const LEVELS := ["tower", "main", "room2", "room3", "gear_floor", "room4"]

var scene: Node
var level := ""
var menu: Control
var menu_box: VBoxContainer

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_controllers()

func _process(_delta: float) -> void:
	var now := get_tree().current_scene
	if now != scene:
		scene = now
		close_menu()
		level = scene.scene_file_path.get_file().get_basename() if scene else ""

# ---------- pause menu ----------

func can_pause() -> bool:
	if not level in LEVELS or get_tree().paused:
		return false
	if level == "tower":
		return scene.state == scene.State.PLAYING
	if level == "room4":
		return scene.state != scene.State.TALKING
	return true

func _input(event: InputEvent) -> void:
	if event is InputEventJoypadButton and event.pressed:
		press_key_for(event.button_index)
		return
	if not (event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE):
		return
	if menu:
		close_menu()
	elif can_pause():
		open_menu()
	else:
		return
	get_viewport().set_input_as_handled()

func open_menu() -> void:
	get_tree().paused = true
	menu = ColorRect.new()
	menu.color = Color(0.05, 0.03, 0.1, 0.85)
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	menu_box = VBoxContainer.new()
	menu_box.custom_minimum_size.x = 520
	menu_box.add_theme_constant_override("separation", 14)
	center.add_child(menu_box)
	fill_main()

func fill_main() -> void:
	clear_menu("PAUSED", "Secrets found: %d / %d" % [Game.eggs.size(), Game.EGG_COUNT])
	add_button("Resume", close_menu)
	add_button("Restart room", func():
		close_menu()
		get_tree().reload_current_scene())
	add_button("Main menu", fill_confirm)

func fill_confirm() -> void:
	clear_menu("LEAVE THE GAME?", "This run will be lost.")
	add_button("No, stay", fill_main)
	add_button("Yes, main menu", func():
		close_menu()
		get_tree().change_scene_to_file("res://Scenes/menu.tscn"))

func clear_menu(title: String, subtitle: String) -> void:
	for child in menu_box.get_children():
		menu_box.remove_child(child)
		child.queue_free()
	menu_box.add_child(UI.label(title, 56, UI.GOLD))
	menu_box.add_child(UI.label(subtitle, 26))

func add_button(words: String, action: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size.y = 58
	button.add_theme_font_override("font", UI.FONT)
	button.add_theme_font_size_override("font_size", 30)
	button.pressed.connect(action)
	menu_box.add_child(button)
	if menu_box.get_child_count() == 3: # the first button
		button.grab_focus.call_deferred()

func close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
		get_tree().paused = false

# ---------- controllers ----------

# First pad is player 1, second pad is player 2.
func add_controllers() -> void:
	for i in 2:
		var buttons := {"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT,
			"crouch": JOY_BUTTON_DPAD_DOWN, "jump": JOY_BUTTON_A, "grab": JOY_BUTTON_X}
		for action in buttons:
			var event := InputEventJoypadButton.new()
			event.device = i
			event.button_index = buttons[action]
			InputMap.action_add_event("p%d_%s" % [i + 1, action], event)
		for side in [["left", -1.0], ["right", 1.0]]:
			var stick := InputEventJoypadMotion.new()
			stick.device = i
			stick.axis = JOY_AXIS_LEFT_X
			stick.axis_value = side[1]
			InputMap.action_add_event("p%d_%s" % [i + 1, side[0]], stick)

# Start = pause, Y = next floor, Back = replay.
func press_key_for(button: int) -> void:
	var keys := {JOY_BUTTON_START: KEY_ESCAPE, JOY_BUTTON_Y: KEY_N, JOY_BUTTON_BACK: KEY_R}
	if not button in keys:
		return
	var key := InputEventKey.new()
	key.physical_keycode = keys[button]
	key.keycode = keys[button]
	key.pressed = true
	Input.parse_input_event(key)
