extends Node

# Autoload "Game": remembers who each player picked, across all rooms.

const CHARACTERS := ["abdelhamid", "adnane", "anes", "maram"]

var picks := {"p1": "abdelhamid", "p2": "adnane"}
var ending := 1 # 1 = not all of you, 2 = reunited

const UI := preload("res://Scripts/ui.gd")

var changing := false

const EGG_COUNT := 5
var eggs := {} # ids of the secrets found in this run
var reunited := false # the last level was already solved

const SAVE_PATH := "user://save.cfg"
const SAVED_LEVELS := ["tower", "split", "main", "room2", "room3", "gear_floor", "room4"]

func _ready() -> void:
	# Give every scene the same visual style as soon as it has been built.
	get_tree().node_added.connect(func(node: Node):
		if node.get_parent() == get_tree().root and not node.scene_file_path.is_empty():
			load("res://Scripts/fx.gd").dress.call_deferred(node)
			autosave.call_deferred(node.scene_file_path))

# ---------- progress ----------

# Called whenever a level opens, and when a secret is found.
func autosave(scene_path: String) -> void:
	var level := scene_path.get_file().get_basename()
	if level == "ending":
		DirAccess.remove_absolute(SAVE_PATH) # the story is over
		return
	if not level in SAVED_LEVELS:
		return
	var file := ConfigFile.new()
	# Searching old floors at the end still counts as being at the top.
	file.set_value("run", "level", "room4" if reunited else level)
	file.set_value("run", "picks", picks)
	file.set_value("run", "eggs", eggs.keys())
	file.set_value("run", "reunited", reunited)
	file.save(SAVE_PATH)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func continue_game() -> void:
	var file := ConfigFile.new()
	if file.load(SAVE_PATH) != OK:
		return
	picks = file.get_value("run", "picks", picks)
	eggs.clear()
	for id in file.get_value("run", "eggs", []):
		eggs[id] = true
	reunited = file.get_value("run", "reunited", false)
	var level: String = file.get_value("run", "level", "tower")
	get_tree().change_scene_to_file("res://Scenes/%s.tscn" % level)

# The "next floor" screen, in the same pixel style as the menus.
func style_win_screen(screen: ColorRect) -> void:
	screen.color = Color(0.05, 0.03, 0.1, 0.85)
	screen.get_node("Label").hide()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	screen.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.panel())
	panel.custom_minimum_size = Vector2(760, 260)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 18)
	panel.add_child(column)
	column.add_child(UI.label("FLOOR CLEARED", 64, UI.GOLD))
	column.add_child(UI.label("You both reached the next floor!", 30))
	column.add_child(UI.label("N: continue     R: replay", 24, UI.GOLD))

# Fade to black, show a title card, switch scene, fade back in.
func go(scene_path: String, title: String, subtitle := "") -> void:
	if changing:
		return
	changing = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true # nobody moves behind the card

	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.modulate.a = 0.0
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.add_child(column)
	column.add_child(UI.label(title, 72, UI.GOLD))
	column.add_child(UI.label(subtitle, 30))

	var tween := create_tween()
	tween.tween_property(black, "modulate:a", 1.0, 0.5)
	tween.tween_callback(get_tree().change_scene_to_file.bind(scene_path))
	tween.tween_interval(1.4)
	tween.tween_property(black, "modulate:a", 0.0, 0.5)
	tween.tween_callback(func():
		layer.queue_free()
		get_tree().paused = false
		changing = false)

func texture(character: String, pose: String) -> Texture2D:
	return load("res://Sprites/%s-%s.png" % [character, pose])
