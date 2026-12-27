extends Control

# Main menu. Up/Down (or W/S) to move, Enter or E to choose, or use the mouse.

const UI := preload("res://Scripts/ui.gd")
const Outdoor := preload("res://Scripts/outdoor.gd")
const MOVE_SOUND := preload("res://Sounds/footstep_wood.mp3")
const PICK_SOUND := preload("res://Sounds/footstep_grass.mp3")

var column: VBoxContainer
var buttons: Array[Button] = []
var popup: PanelContainer
var popup_text: Label
var move_sound: AudioStreamPlayer
var pick_sound: AudioStreamPlayer

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(Outdoor.new())
	move_sound = UI.sound(self, MOVE_SOUND)
	pick_sound = UI.sound(self, PICK_SOUND)

	column = VBoxContainer.new()
	column.position = Vector2(150, 70)
	column.custom_minimum_size.x = 560
	column.add_theme_constant_override("separation", 16)
	add_child(column)
	column.add_child(UI.label("MEANWHILE", 96, UI.GOLD))
	column.add_child(UI.label("Four Friends and One Tower", 30))
	var gap := Control.new()
	gap.custom_minimum_size.y = 24
	column.add_child(gap)

	if Game.has_save():
		add_button("Continue", Game.continue_game)
	add_button("Play", func(): get_tree().change_scene_to_file("res://Scenes/select.tscn"))
	add_button("How to play", func(): show_popup(
		"GOAL: find your two missing friends.\nYou are split in time, so talk to each other!\n\nPLAYER 1 (future)\nA / D move (Q / D on AZERTY)\nW jump (Z on AZERTY), S crouch, E grab\n\nPLAYER 2 (past)\nArrows move, jump, crouch, Enter grab\n\nEsc: pause     Hold R: restart\nGamepad: D-pad / stick, A jump, X grab,\nStart pause, hold Back restart"))
	add_button("Credits", func(): show_popup(
		"A game by a team of four\n\nAnes - lead programmer\nAdnane - puzzles and levels\nAbdelhamid - art\nMaram - story, UI and sound\n\nFont: Pixelify Sans (OFL)"))
	add_button("Exit", quit_game)
	build_popup()
	buttons[0].grab_focus()

func add_button(words: String, action: Callable) -> void:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size = Vector2(320, 62)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_override("font", UI.FONT)
	button.add_theme_font_size_override("font_size", 32)
	button.add_theme_color_override("font_color", UI.CREAM)
	for state in ["font_focus_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, Color("1e1b2e"))
	var normal := UI.panel()
	var chosen := UI.panel(UI.GOLD, UI.CREAM)
	for state in ["normal", "disabled"]:
		button.add_theme_stylebox_override(state, normal)
	for state in ["hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, chosen)
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# The chosen button is the one with focus, so paint it gold.
	button.focus_entered.connect(func():
		button.add_theme_stylebox_override("normal", chosen)
		move_sound.play())
	button.focus_exited.connect(func(): button.add_theme_stylebox_override("normal", normal))
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func():
		pick_sound.play()
		action.call())
	column.add_child(button)
	buttons.append(button)

func build_popup() -> void:
	popup = PanelContainer.new()
	popup.add_theme_stylebox_override("panel", UI.panel())
	popup.position = Vector2(150, 242)
	popup.custom_minimum_size = Vector2(560, 456)
	popup.hide()
	add_child(popup)
	var inside := VBoxContainer.new()
	inside.alignment = BoxContainer.ALIGNMENT_CENTER
	popup.add_child(inside)
	popup_text = UI.label("", 21)
	popup_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	popup_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	inside.add_child(popup_text)
	inside.add_child(UI.label("Enter / E / Esc to go back", 18, UI.GOLD))

func show_popup(words: String) -> void:
	popup_text.text = words
	popup.show()
	for button in buttons:
		button.hide()
	get_viewport().gui_release_focus()

func close_popup() -> void:
	popup.hide()
	for button in buttons:
		button.show()
	buttons[0].grab_focus()

func quit_game() -> void:
	if OS.has_feature("web"):
		# A web page is not allowed to close a tab the player opened.
		show_popup("Thanks for playing!\n\nYou can close this tab now.")
	else:
		get_tree().quit()

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if popup.visible:
		if event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_E]:
			get_viewport().set_input_as_handled()
			close_popup()
		return
	var current := buttons.find(get_viewport().gui_get_focus_owner())
	match event.physical_keycode:
		KEY_W:
			buttons[posmod(current - 1, buttons.size())].grab_focus()
		KEY_S:
			buttons[posmod(current + 1, buttons.size())].grab_focus()
		KEY_E:
			if current >= 0:
				buttons[current].pressed.emit()
