extends RefCounted
# Makes a change sent through time hard to miss: shake and thud.

const SOUND := preload("res://Sounds/footstep_wood.mp3")

static func hit(world: Node2D, _at: Vector2) -> void:
	if Countdown.running():
		return # revisits restore solved puzzles, so stay quiet
	var sound := AudioStreamPlayer.new()
	sound.stream = SOUND
	sound.volume_db = 6.0
	sound.pitch_scale = 0.6
	sound.finished.connect(sound.queue_free)
	world.add_child(sound)
	sound.play()

	var camera := world.get_viewport().get_camera_2d()
	if camera:
		var shake := camera.create_tween()
		for i in 6:
			shake.tween_property(camera, "offset", Vector2(randf_range(-9, 9), randf_range(-9, 9)), 0.05)
		shake.tween_property(camera, "offset", Vector2.ZERO, 0.05)
