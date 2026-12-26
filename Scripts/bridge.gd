extends Node2D

# Seven planks climbing from the ground (left) to the balcony (right). Its position is the middle of the bridge, at deck height.

signal braced(index: int)

@export var is_past := true

const COUNT := 7
const WIDTH := 80.0
const RISE := 40.0 # how much each plank climbs
const ROTTEN := [2, 3, 4] # three in a row: too far and too high to jump

var braces := 3
var fixed := []
var shapes := []

func _ready() -> void:
	for i in COUNT:
		var body := StaticBody2D.new()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(Vector2(WIDTH, RISE).length(), 16)
		collision.shape = shape
		collision.one_way_collision = true
		collision.disabled = not is_past and i in ROTTEN
		body.position = Vector2(plank_x(i), surface(plank_x(i)) + 9)
		body.rotation = -atan(RISE / WIDTH)
		body.add_child(collision)
		add_child(body)
		shapes.append(collision)

func plank_x(i: int) -> float:
	return (i - (COUNT - 1) / 2.0) * WIDTH

# Height of the ramp at x, relative to the bridge node (the ground).
func surface(x: float) -> float:
	return -(x + COUNT * WIDTH / 2) * RISE / WIDTH

func _physics_process(_delta: float) -> void:
	if not is_past or braces == 0:
		return
	var player := get_parent().get_node("Player")
	if player.is_on_floor() and Input.is_action_just_pressed(player.input_prefix + "_crouch"):
		var i := floori((player.position.x - position.x) / WIDTH + COUNT / 2.0)
		var body: CollisionShape2D = player.get_node("CollisionShape2D")
		var feet: float = player.position.y + body.position.y + (body.shape as RectangleShape2D).size.y / 2 - position.y
		var on_ramp := absf(feet - surface(player.position.x - position.x)) < 34.0
		if on_ramp and i >= 0 and i < COUNT and not i in fixed:
			braces -= 1
			reinforce(i)
			braced.emit(i)

func reinforce(i: int) -> void:
	fixed.append(i)
	shapes[i].set_deferred("disabled", false)
	queue_redraw()

func _draw() -> void:
	var half := COUNT * WIDTH / 2
	var rope := Color("b89a6a")
	var angle := -atan(RISE / WIDTH)
	var length := Vector2(WIDTH, RISE).length()
	# Support posts down to the ground, then the hand rope.
	for i in COUNT + 1:
		var x := -half + i * WIDTH
		draw_rect(Rect2(x - 5, surface(x) - 56, 10, 56 - surface(x)), Color("3b271c"))
	draw_line(Vector2(-half, -52), Vector2(half, surface(half) - 52), rope, 4.0)
	for i in COUNT:
		var x := plank_x(i)
		draw_set_transform(Vector2(x, surface(x)), angle)
		var left := -length / 2 + 2
		if not is_past and i in ROTTEN and not i in fixed:
			# Splintered ends of a broken plank.
			for side in [-1.0, 1.0]:
				var end: float = side * length / 2
				draw_colored_polygon(PackedVector2Array([Vector2(end, 0), Vector2(end - side * 24, 4),
					Vector2(end - side * 12, 10), Vector2(end - side * 20, 24), Vector2(end, 16)]), Color(0.27, 0.18, 0.13))
		else:
			draw_rect(Rect2(left, 0, length - 4, 16), Color("7a5234"))
			draw_rect(Rect2(left, 0, length - 4, 4), Color("9a6c45"))
			for nail in [left + 7, -left - 7]:
				draw_circle(Vector2(nail, 9), 2.5, Color("23191a"))
			if i in fixed: # iron straps
				for strap in [left + 14, -left - 22]:
					draw_rect(Rect2(strap, -2, 8, 22), Color("8d949e"))
		draw_set_transform(Vector2.ZERO)
