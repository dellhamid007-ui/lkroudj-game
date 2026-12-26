extends Area2D

# A torn page lying on the floor. Each player's page holds the OTHER player's
# clue, so they have to read it to each other.
# Stand on it and press grab (E or Enter) to open or close it.
# This script also makes the lantern light and the short opening message.

const UI := preload("res://Scripts/ui.gd")
const SELF := "res://Scripts/hints.gd"

# How far a player sees, in pixels. Raise these if the game feels too dark.
const LIGHT := 190.0 # fully visible up to here
const DARK := 400.0 # fully dark from here
const DARKNESS := 0.95

var words := ""
var note: CanvasLayer
var prompt: Label

# x, floor_y: where the page lies. text: the clue for the other player.
static func add(world: Node2D, x: float, floor_y: float, text: String) -> void:
	lantern(world.get_node("Player"))
	var page: Area2D = load(SELF).new()
	page.name = "Page"
	page.words = text
	page.position = Vector2(x, floor_y)
	world.add_child(page)
	world.move_child(page, world.get_node("Player").get_index()) # behind the player
	opening(world)

static func lantern(player: Node2D) -> void:
	var size := 4000.0 # big enough to cover the whole screen from any spot
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([LIGHT * 2 / size, DARK * 2 / size])
	gradient.colors = PackedColorArray([Color(0.03, 0.02, 0.06, 0.0), Color(0.03, 0.02, 0.06, DARKNESS)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 1024
	texture.height = 1024
	var shade := Sprite2D.new()
	shade.texture = texture
	shade.scale = Vector2.ONE * size / 1024.0
	shade.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	shade.z_index = 50
	player.add_child(shade)

# One line at the top that fades away.
static func opening(world: Node2D) -> void:
	var layer := CanvasLayer.new()
	world.add_child(layer)
	var text := UI.label("Find the torn page.\nIt holds your friend's clue.", 24, UI.GOLD)
	text.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	text.offset_top = 24
	layer.add_child(text)
	var tween := text.create_tween()
	tween.tween_interval(5.0)
	tween.tween_property(text, "modulate:a", 0.0, 1.5)

func _ready() -> void:
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(48, 40)
	collision.shape = shape
	collision.position.y = -20
	add_child(collision)

	prompt = UI.label("", 18, UI.GOLD)
	prompt.position = Vector2(-70, -150) # above the player's head
	prompt.size = Vector2(140, 24)
	prompt.z_index = 60
	prompt.visible = false
	add_child(prompt)

	note = CanvasLayer.new()
	note.layer = 2
	note.visible = false
	add_child(note)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.panel())
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 24
	panel.offset_right = -24
	panel.offset_bottom = -24
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	note.add_child(panel)
	var label := UI.label("YOUR FRIEND'S CLUE\n\n" + words, 22)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)

func _physics_process(_delta: float) -> void:
	var player := get_parent().get_node("Player")
	var near := overlaps_body(player)
	var key := "E" if player.input_prefix == "p1" else "Enter"
	prompt.text = "%s: %s" % [key, "close" if note.visible else "read"]
	prompt.visible = near
	if not near:
		note.visible = false # walking away closes the page
	# While carrying something, the key only drops it.
	elif not player.held_box and Input.is_action_just_pressed(player.input_prefix + "_grab"):
		note.visible = not note.visible

# A small glowing page.
func _draw() -> void:
	draw_circle(Vector2(0, -10), 22, Color(1.0, 0.9, 0.55, 0.22))
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -2), Vector2(-11, -19), Vector2(-3, -16),
		Vector2(3, -21), Vector2(15, -17), Vector2(12, -1)]), Color("f1e8d2"))
	for y in [-13.0, -9.0, -5.0]:
		draw_line(Vector2(-8, y), Vector2(8, y), Color("7a5234"), 1.5)
