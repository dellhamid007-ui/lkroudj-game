extends Node2D
# Follows one character: motion blur on jumps and falls, a soft contact shadow
# under the feet, and dust kicked up while walking. Drawing only.

const BLUR_FROM := 180.0 # vertical speed where the blur starts

var player: CharacterBody2D
var trail: Array[Vector2] = []
var step_time := 0.0

func _ready() -> void:
	player = get_parent()
	show_behind_parent = true

func _physics_process(delta: float) -> void:
	if not player.is_physics_processing():
		trail.clear()
		queue_redraw()
		return
	if absf(player.velocity.y) > BLUR_FROM:
		trail.push_front(player.global_position)
	elif not trail.is_empty():
		trail.pop_back()
	if trail.size() > 5:
		trail.resize(5)
	if player.is_on_floor() and absf(player.velocity.x) > 150.0:
		step_time += delta
		if step_time > 0.28:
			step_time = 0.0
			Juice.burst(player.get_parent(), player.position + Vector2(-player.facing * 10.0, 44.0),
					Color(0.75, 0.68, 0.6, 0.45), 3, 45.0, 60.0)
	queue_redraw()

func _draw() -> void:
	if player.is_on_floor(): # ambient occlusion where the feet meet the floor
		for ring in 4:
			draw_set_transform(Vector2(0, 45), 0.0, Vector2(1.0, 0.22))
			draw_circle(Vector2.ZERO, 34.0 - ring * 6.0, Color(0, 0, 0, 0.14))
	var sprite: Sprite2D = player.sprite
	for i in range(trail.size() - 1, 0, -1):
		draw_set_transform(to_local(trail[i]) + sprite.position, 0.0,
				sprite.scale * Vector2(-1.0 if sprite.flip_h else 1.0, 1.0))
		draw_texture(sprite.texture, -sprite.texture.get_size() / 2.0, Color(0.8, 0.85, 1.0, 0.38 * (1.0 - i / 5.0)))
	draw_set_transform(Vector2.ZERO)
