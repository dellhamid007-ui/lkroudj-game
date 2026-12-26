extends Node2D

# Five planks. Its position is the middle of the bridge, at deck height.

signal braced(index: int)

@export var is_past := true

const COUNT := 5
const WIDTH := 112.0
const ROTTEN := [1, 3]

var braces := 2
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
	for i in COUNT:
		var rect := Rect2(plank_x(i) - WIDTH / 2 + 3, 0, WIDTH - 6, 16)
		if i in fixed:
			draw_rect(rect, Color.GOLD)
		elif is_past or not i in ROTTEN:
			draw_rect(rect, Color.PERU)
		else:
			draw_rect(rect, Color(0.3, 0.2, 0.1, 0.5), false, 2.0)
