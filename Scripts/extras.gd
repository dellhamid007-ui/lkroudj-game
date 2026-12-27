extends CanvasLayer

# Autoload "Extras": the pause menu and controller buttons.

const UI := preload("res://Scripts/ui.gd")
const LEVELS := ["tower", "main", "room2", "room3", "gear_floor", "room4"]

var scene: Node
var level := ""
var menu: Control
var menu_box: VBoxContainer

const HOLD_TIME := 1.0 # seconds R must be held to restart
var held := 0.0
var released := true
var bar := ProgressBar.new()
var bar_text: Label

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_controllers()
	build_restart_bar()

func _process(delta: float) -> void:
	var now := get_tree().current_scene
	if now != scene:
		scene = now
		close_menu()
		level = scene.scene_file_path.get_file().get_basename() if scene else ""
		released = false
	hold_to_restart(delta)

# ---------- restart ----------

func build_restart_bar() -> void:
	bar.position = Vector2(490, 660)
	bar.size = Vector2(300, 12)
	bar.max_value = HOLD_TIME
	bar.step = 0.01
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI.GOLD
	bar.add_theme_stylebox_override("fill", fill)
	bar_text = UI.label("Hold to restart", 22, UI.CREAM)
	bar_text.position = Vector2(0, -34)
	bar_text.size.x = 300
	bar.add_child(bar_text)
	bar.hide()
	add_child(bar)

# Only while playing: the win screens keep their own single press of R.
func can_restart() -> bool:
	if not can_pause():
		return false
	if level == "tower" or level == "room4":
		return scene.state == scene.State.PLAYING
	return not scene.won

func hold_to_restart(delta: float) -> void:
	var down := Input.is_physical_key_pressed(KEY_R)
	if not down:
		released = true
	held = held + delta if down and released and can_restart() else 0.0
	bar.value = held
	bar.visible = held > 0.0
	if held >= HOLD_TIME:
		held = 0.0
		released = false
		bar.hide()
		get_tree().reload_current_scene()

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
	if event is InputEventJoypadButton:
		press_key_for(event.button_index, event.pressed)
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
	menu_box.custom_minimum_size.x = 360
	menu_box.add_theme_constant_override("separation", 18)
	center.add_child(menu_box)
	fill_main()

func fill_main() -> void:
	clear_menu("PAUSED", "")
	add_button("Resume", close_menu)
	add_button("Restart room", func():
		close_menu()
		get_tree().reload_current_scene())
	add_button("Controls", fill_controls)
	add_button("Sound: Off" if AudioServer.is_bus_mute(0) else "Sound: On", toggle_sound)
	add_button("Fullscreen: On" if is_fullscreen() else "Fullscreen: Off", toggle_fullscreen)
	add_button("Main menu", fill_confirm)

func fill_controls() -> void:
	clear_menu("CONTROLS", "PLAYER 1: A / D move, W jump, S crouch, E grab\n(AZERTY: Q / D move, Z jump)\n\nPLAYER 2: arrows move, jump, crouch, Enter grab\n\nHold R: restart    Esc: pause\n\nGamepad: D-pad / stick, A jump, X grab,\nStart pause, hold Back to restart")
	add_button("Back", fill_main)

func toggle_sound() -> void:
	AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
	fill_main()

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN,
			DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func toggle_fullscreen() -> void:
	var wanted := not is_fullscreen()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if wanted else DisplayServer.WINDOW_MODE_WINDOWED)
	fill_main.call_deferred()

func fill_confirm() -> void:
	clear_menu("LEAVE THE GAME?", "You can continue from this floor later.")
	add_button("No, stay", fill_main)
	add_button("Yes, main menu", func():
		close_menu()
		get_tree().change_scene_to_file("res://Scenes/menu.tscn"))

func clear_menu(title: String, subtitle: String) -> void:
	for child in menu_box.get_children():
		menu_box.remove_child(child)
		child.queue_free()
	menu_box.add_child(UI.label(title, 72 if title == "PAUSED" else 52, UI.GOLD))
	if subtitle != "":
		var words := UI.label(subtitle, 24)
		var back := PanelContainer.new()
		back.add_theme_stylebox_override("panel", UI.panel())
		back.add_child(words)
		menu_box.add_child(back)

func add_button(words: String, action: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(360, 62)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", UI.FONT)
	button.add_theme_font_size_override("font_size", 32)
	button.add_theme_color_override("font_color", UI.CREAM)
	for state in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("1e1b2e"))
	var chosen := UI.panel(UI.GOLD, UI.CREAM)
	button.add_theme_stylebox_override("normal", UI.panel())
	for state in ["hover", "pressed", "hover_pressed", "focus"]:
		button.add_theme_stylebox_override(state, chosen)
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(action)
	var first := menu_box.get_children().all(func(child): return not child is Button)
	menu_box.add_child(button)
	if first:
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

# Start = pause, Y = next floor, Back = replay (hold to restart).
func press_key_for(button: int, pressed: bool) -> void:
	var keys := {JOY_BUTTON_START: KEY_ESCAPE, JOY_BUTTON_Y: KEY_N, JOY_BUTTON_BACK: KEY_R}
	if not button in keys:
		return
	var key := InputEventKey.new()
	key.physical_keycode = keys[button]
	key.keycode = keys[button]
	key.pressed = pressed
	Input.parse_input_event(key)
