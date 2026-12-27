extends Node

# Autoload "Juice": sounds and effects for what happens in the game.
# It only watches the current scene, so the level scripts stay as they are.
# All sounds are made in code, so there are no sound files to add.

const RATE := 22050

var sounds := {}
var voices: Array[AudioStreamPlayer] = []
var scene: Node
var players: Array = []
var watched := [] # [node, property, last value, action]
var frame_wait := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	make_sounds()
	for i in 10:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)

# ---------- making the sounds ----------

# length in seconds; f is called with the time and returns -1..1.
func synth(length: float, f: Callable, loop := false) -> AudioStreamWAV:
	var count := int(RATE * length)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in count:
		data.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE), -1.0, 1.0) * 28000))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.data = data
	if loop:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_end = count
	return stream

func tone(t: float, hz: float, decay: float) -> float:
	return sin(TAU * hz * t) * exp(-t * decay)

func make_sounds() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var low := [0.0] # soft noise: each value leans on the one before
	var soft := func(amount: float) -> float:
		low[0] = lerpf(low[0], rng.randf_range(-1.0, 1.0), amount)
		return low[0]
	sounds["jump"] = synth(0.18, func(t): return sin(TAU * (220.0 * t + 900.0 * t * t)) * exp(-t * 16.0) * 0.5)
	sounds["land"] = synth(0.22, func(t): return tone(t, 80.0, 22.0) * 0.8 + soft.call(0.15) * exp(-t * 30.0))
	sounds["grab"] = synth(0.14, func(t): return tone(t, 330.0, 30.0) * 0.6 + tone(t, 660.0, 40.0) * 0.4)
	sounds["drop"] = synth(0.25, func(t): return tone(t, 120.0, 18.0) * 0.8 + soft.call(0.3) * exp(-t * 35.0))
	sounds["plate"] = synth(0.45, func(t): return tone(t, 70.0, 9.0) * 0.7 + tone(t, 520.0, 14.0) * 0.3 + soft.call(0.4) * exp(-t * 25.0) * 0.6)
	sounds["door"] = synth(1.0, func(t): return soft.call(0.06) * sin(PI * t) * 2.2 + sin(TAU * 55.0 * t) * sin(PI * t) * 0.25)
	sounds["plant"] = synth(0.9, func(t): return tone(t, 392.0, 4.0) * 0.3 + (tone(t - 0.15, 523.0, 4.0) * 0.3 if t > 0.15 else 0.0) + (tone(t - 0.3, 784.0, 4.0) * 0.3 if t > 0.3 else 0.0))
	sounds["tick"] = synth(0.12, func(t): return tone(t, 1800.0, 70.0) * 0.5 + tone(t, 600.0, 50.0) * 0.4)
	sounds["page"] = synth(0.3, func(t): return (rng.randf_range(-1.0, 1.0) - soft.call(0.5)) * sin(PI * t / 0.3) * 0.25)
	sounds["sparkle"] = synth(1.0, func(t):
		var out := 0.0
		for i in 5:
			var d: float = t - i * 0.08
			if d > 0.0:
				out += tone(d, [1046.0, 1318.0, 1568.0, 2093.0, 2637.0][i], 7.0) * 0.18
		return out)
	sounds["win"] = synth(1.6, func(t):
		var out := 0.0
		for i in 4:
			var d: float = t - i * 0.18
			if d > 0.0:
				out += (tone(d, [523.0, 659.0, 784.0, 1046.0][i], 3.0) + tone(d, [262.0, 330.0, 392.0, 523.0][i], 3.0)) * 0.14
		return out)
	sounds["boom"] = synth(2.5, func(t): return soft.call(0.05) * exp(-t * 1.5) * 4.0 + tone(t, 40.0, 1.5) * 0.6)
func play(sound: String, pitch := 1.0, volume := -14.0) -> void:
	for voice in voices:
		if not voice.playing:
			voice.stream = sounds[sound]
			voice.pitch_scale = pitch * randf_range(0.95, 1.05)
			voice.volume_db = volume
			voice.play()
			return

# ---------- effects ----------

# A burst of small squares that fly out and fade.
func burst(parent: Node, pos: Vector2, color: Color, amount: int, speed: float, gravity := 300.0) -> void:
	var cloud := CPUParticles2D.new()
	cloud.position = pos
	cloud.z_index = 70
	cloud.one_shot = true
	cloud.explosiveness = 0.95
	cloud.amount = amount
	cloud.lifetime = 0.7
	cloud.direction = Vector2.UP
	cloud.spread = 100.0
	cloud.gravity = Vector2(0, gravity)
	cloud.initial_velocity_min = speed * 0.4
	cloud.initial_velocity_max = speed
	cloud.scale_amount_min = 3.0
	cloud.scale_amount_max = 6.0
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	cloud.color_ramp = fade
	cloud.emitting = true
	cloud.finished.connect(cloud.queue_free)
	parent.add_child(cloud)

# ---------- watching the scene ----------

func _process(_delta: float) -> void:
	if get_tree().current_scene != scene:
		scene = get_tree().current_scene
		players.clear()
		watched.clear()
		frame_wait = 3 # let the level finish building itself
		return
	if scene == null:
		return
	if frame_wait > 0:
		frame_wait -= 1
		if frame_wait == 0:
			collect(scene)
		return
	for player in players:
		if is_instance_valid(player.node):
			follow(player)
	for entry in watched:
		if is_instance_valid(entry[0]):
			var now: Variant = entry[0].get(entry[1])
			if typeof(now) != typeof(entry[2]) or now != entry[2]:
				entry[3].call(entry[0], entry[2], now)
				entry[2] = now

func watch(node: Node, property: String, action: Callable) -> void:
	watched.append([node, property, node.get(property), action])

func collect(node: Node) -> void:
	for child in node.get_children():
		collect(child)
	var script: Script = node.get_script()
	var file := script.resource_path.get_file() if script else ""
	if file == "player.gd":
		players.append({"node": node, "floor": true, "held": null, "fall": 0.0})
	elif file == "stomp_button.gd":
		watch(node, "is_pressed", func(plate, _old, pressed):
			play("plate", 1.0 if pressed else 0.7)
			if pressed:
				burst(plate.get_parent(), plate.position, Color("6dffb0"), 8, 220.0))
	elif file == "door.gd" or file == "exit_zone.gd":
		if "opened" in node:
			watch(node, "opened", func(door, _old, open):
				play("door", 1.0 if open else 1.3)
				burst(door.get_parent(), door.position, Color(0.75, 0.68, 0.6), 20, 130.0))
	elif file == "soil.gd":
		watch(node, "is_planted", func(soil, _old, _new):
			play("plant")
			burst(soil.get_parent(), soil.position, Color("8ce05a"), 13, 260.0, 120.0))
	elif file == "clock.gd":
		watch(node, "hour", func(_clock, _old, _new): play("tick"))
	elif file == "hints.gd":
		watch(node.note, "visible", func(_note, _old, _new): play("page"))
	elif file == "tower.gd":
		watch(node, "carrier", func(tower, _old, who):
			if who:
				play("grab")
				burst(tower, who.position, Color("ffd27a"), 8, 200.0))
		watch(node, "state", func(tower, _old, now):
			if now == tower.State.SPINNING:
				play("sparkle"))
	elif file == "egg.gd":
		watch(node.sprite, "visible", func(gem, _old, shown):
			if not shown:
				play("sparkle")
				burst(gem.get_parent().get_parent(), gem.get_parent().position, Color("9ff6ff"), 13, 280.0, 100.0))
	if node.name == "WinScreen":
		watch(node, "visible", func(_screen, _old, shown):
			if shown:
				play("win"))

func follow(data: Dictionary) -> void:
	var player: CharacterBody2D = data.node
	if not player.is_physics_processing():
		return
	var parent := player.get_parent()
	var feet := player.position + Vector2(0, 46)
	var on_floor := player.is_on_floor()
	if data.floor and not on_floor and player.velocity.y < -200.0:
		play("jump", 1.0, -20.0)
	elif not data.floor and on_floor:
		var hard: float = clampf(data.fall / 900.0, 0.2, 1.0)
		play("land", 1.2 - hard * 0.4, -22.0 + hard * 6.0)
		if hard > 0.6: # dust only after a big fall
			burst(parent, feet, Color(0.8, 0.72, 0.62, 0.6), 6, 80.0)
	data.floor = on_floor
	data.fall = player.velocity.y

	if player.held_box != data.held:
		play("grab" if player.held_box else "drop")
		if data.held and is_instance_valid(data.held):
			burst(parent, data.held.position + Vector2(0, 20), Color(0.8, 0.72, 0.62), 14, 110.0)
		data.held = player.held_box
