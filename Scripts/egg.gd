extends Node2D
# A hidden gem. It only shows when a player is close; crouch on it to take it.
# Find all of them and the missing friends come home (ending 2).

var id := ""
var sprite := Sprite2D.new()
var frames: Array[Texture2D] = []

static func hide_in(world: Node2D, egg_id: String, floor_point: Vector2) -> void:
	if Game.eggs.has(egg_id):
		return # already found, for example before pressing R
	var egg = load("res://Scripts/egg.gd").new()
	egg.id = egg_id
	egg.position = floor_point + Vector2(0, -22)
	world.add_child(egg)

func _ready() -> void:
	for i in range(1, 6):
		frames.append(load("res://Sprites/castle/diamond-0%d.png" % i))
	sprite.texture = frames[0]
	sprite.scale = Vector2.ONE * 3
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.modulate.a = 0.0
	add_child(sprite)

func _physics_process(_delta: float) -> void:
	# Works with any player in this level, one or two.
	var player: CharacterBody2D = null
	var away := INF
	for node in get_parent().get_children():
		if "input_prefix" in node and node.global_position.distance_to(global_position) < away:
			player = node
			away = node.global_position.distance_to(global_position)
	if player == null:
		return
	queue_redraw()
	sprite.texture = frames[Time.get_ticks_msec() / 120 % frames.size()]
	sprite.modulate.a = clampf((90.0 - away) / 40.0, 0.0, 0.7) # invisible until you are on it
	if away < 56.0 and Input.is_action_pressed(player.input_prefix + "_crouch"):
		collect()

# A small twinkle now and then, visible from further away than the gem.
func _draw() -> void:
	if not is_physics_processing():
		return
	var glint := pow(maxf(sin(Time.get_ticks_msec() / 450.0), 0.0), 6.0)
	var colour := Color(0.85, 0.95, 1.0, 0.7 * glint)
	draw_line(Vector2(-9, 0), Vector2(9, 0), colour, 2.0)
	draw_line(Vector2(0, -9), Vector2(0, 9), colour, 2.0)
	draw_circle(Vector2.ZERO, 3.0, colour)

func collect() -> void:
	set_physics_process(false)
	queue_redraw()
	Game.eggs[id] = true
	Game.autosave(get_tree().current_scene.scene_file_path)
	sprite.hide()
	var words := preload("res://Scripts/ui.gd").label("Secret found  %d / %d" % [Game.eggs.size(), Game.EGG_COUNT], 26)
	words.position = Vector2(-150, -130)
	words.size.x = 300
	words.z_index = 10
	add_child(words)
	words.visible = not Countdown.running()
	var tween := create_tween()
	tween.tween_property(words, "position:y", -180.0, 2.0)
	tween.tween_callback(queue_free)
