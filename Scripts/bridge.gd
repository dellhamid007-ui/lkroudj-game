extends Node2D

# Seven planks. Its position is the middle of the bridge, at deck height.

signal braced(index: int)

@export var is_past := true

const COUNT := 7
const WIDTH := 80.0
const ROTTEN := [1, 4, 5]

var braces := 3
var fixed := []
var shapes := []

func _ready() -> void:
	for i in COUNT:
		var body := StaticBody2D.new()
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(WIDTH, 16)
		collision.shape = shape
		collision.disabled = not is_past and i in ROTTEN
		body.position = Vector2(plank_x(i), 8)
		body.add_child(collision)
		add_child(body)
		shapes.append(collision)

func plank_x(i: int) -> float:
	return (i - (COUNT - 1) / 2.0) * WIDTH

func _physics_process(_delta: float) -> void:
	if not is_past or braces == 0:
		return
	var player := get_parent().get_node("Player")
	if player.is_on_floor() and Input.is_action_just_pressed(player.input_prefix + "_crouch"):
		var i := floori((player.position.x - position.x) / WIDTH + COUNT / 2.0)
		if i >= 0 and i < COUNT and not i in fixed:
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
	# Posts and a sagging rope behind the players.
	for x in [-half, half]:
		draw_rect(Rect2(x - 6, -54, 12, 72), Color("3b271c"))
	var points := PackedVector2Array()
	for i in 29:
		var t := i / 28.0
		points.append(Vector2(lerpf(-half, half, t), -48 + 30 * sin(PI * t)))
	draw_polyline(points, rope, 3.0)
	for i in range(2, 27, 4):
		draw_line(points[i], Vector2(points[i].x, 0), rope, 2.0)
	for i in COUNT:
		var rect := Rect2(plank_x(i) - WIDTH / 2 + 2, 0, WIDTH - 4, 16)
		if not is_past and i in ROTTEN and not i in fixed:
			broken_plank(rect)
			continue
		draw_rect(rect, Color("7a5234"))
		draw_rect(Rect2(rect.position, Vector2(rect.size.x, 4)), Color("9a6c45"))
		draw_line(rect.position + Vector2(8, 10), rect.position + Vector2(rect.size.x - 14, 10), Color("5a3a24"), 2.0)
		for x in [6.0, rect.size.x - 6]:
			draw_circle(rect.position + Vector2(x, 8), 2.5, Color("23191a"))
		if i in fixed: # iron straps
			for x in [16.0, rect.size.x - 24]:
				draw_rect(Rect2(rect.position + Vector2(x, -2), Vector2(8, 22)), Color("8d949e"))

# Two splintered stubs hanging over the pit (future only).
func broken_plank(rect: Rect2) -> void:
	var wood := Color(0.27, 0.18, 0.13, 0.85)
	var left := rect.position
	var right := Vector2(rect.end.x, rect.position.y)
	draw_colored_polygon(PackedVector2Array([left, left + Vector2(24, 4), left + Vector2(14, 9),
		left + Vector2(20, 22), left + Vector2(0, 16)]), wood)
	draw_colored_polygon(PackedVector2Array([right, right + Vector2(-18, 7), right + Vector2(-10, 12),
		right + Vector2(-22, 26), right + Vector2(0, 16)]), wood)
