extends Node2D
# A small chest: stand by it and press grab (E / Enter) to open it.
# It may hold the acorn, or nothing at all.

const UI := preload("res://Scripts/ui.gd")
const SOUND := preload("res://Sounds/footstep_wood.mp3")

var item: Node2D = null # hidden until the door opens
var opened := false
var prompt: Label
var sound: AudioStreamPlayer

# Stands a chest on floor_point, behind the player, with the item inside.
static func add(world: Node2D, floor_point: Vector2, inside: Node2D = null) -> void:
	var cabinet = load("res://Scripts/cabinet.gd").new()
	cabinet.position = floor_point
	cabinet.item = inside
	world.add_child(cabinet)
	world.move_child(cabinet, world.get_node("Player").get_index())
	if inside:
		world.move_child(inside, cabinet.get_index() + 1) # drawn in front of it
		inside.visible = false
		inside.process_mode = Node.PROCESS_MODE_DISABLED
		if inside.has_method("set_held"):
			inside.set_held(true) # cannot be picked up through the lid
			inside.position = floor_point + Vector2(0, -16)
		else:
			inside.position = floor_point

func _ready() -> void:
	prompt = UI.label("", 18, UI.GOLD)
	prompt.position = Vector2(-70, -150)
	prompt.size = Vector2(140, 24)
	prompt.z_index = 60
	add_child(prompt)
	sound = UI.sound(self, SOUND)

func _physics_process(_delta: float) -> void:
	var player := get_parent().get_node("Player")
	var feet: float = player.position.y + 46.0
	var near: bool = absf(player.position.x - position.x) < 45.0 and absf(feet - position.y) < 30.0
	prompt.visible = near and not opened
	prompt.text = "%s: open" % ("E" if player.input_prefix == "p1" else "Enter")
	if near and not opened and not player.held_box \
			and Input.is_action_just_pressed(player.input_prefix + "_grab"):
		opened = true
		sound.play()
		queue_redraw()
		reveal.call_deferred() # next, so this press does not also take it

func reveal() -> void:
	if item == null:
		var words := UI.label("Empty...", 20)
		words.position = Vector2(-70, -150)
		words.size.x = 140
		words.z_index = 60
		add_child(words)
		var tween := words.create_tween()
		tween.tween_interval(1.5)
		tween.tween_callback(words.queue_free)
		return
	item.visible = true
	item.process_mode = Node.PROCESS_MODE_INHERIT
	if item.has_method("set_held"):
		item.set_held(false)

# A low wooden chest with iron bands, in 3x pixels and the pack's browns.
func px(x: int, y: int, w: int, h: int, color: String) -> void:
	draw_rect(Rect2(x * 3, y * 3, w * 3, h * 3), Color(color))

func _draw() -> void:
	px(-10, -1, 20, 1, "00000066") # shadow
	px(-9, -8, 18, 8, "1a1212")
	px(-8, -7, 16, 6, "4a362f")
	px(-8, -4, 16, 1, "2e2022")
	for x in [-6, 4]:
		px(x, -8, 2, 8, "2b2a30")
		px(x, -7, 1, 1, "8b8894")
	if opened:
		px(-8, -8, 16, 3, "0f0a0a") # inside
		px(-9, -17, 18, 8, "1a1212") # lid tipped back
		px(-8, -16, 16, 6, "3a2a26")
		for x in [-6, 4]:
			px(x, -17, 2, 8, "2b2a30")
		return
	px(-9, -12, 18, 4, "1a1212") # lid
	px(-8, -13, 16, 1, "1a1212")
	px(-8, -12, 16, 3, "5a453c")
	px(-8, -12, 16, 1, "6e574a")
	for x in [-6, 4]:
		px(x, -13, 2, 5, "2b2a30")
	px(-1, -9, 3, 3, "c9a04a") # lock
	px(0, -8, 1, 1, "1a1212")
