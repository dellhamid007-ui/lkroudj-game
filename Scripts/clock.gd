extends Area2D

# A pocket watch lying on a table. Stand next to it and press Enter.

signal hour_changed(hour)

var hour := 0
var near := false

func _ready() -> void:
	$ColorRect.hide()
	$Hand.position = Vector2(0, -8)
	$Hand.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -12)])
	$Hand.width = 3.0

func _process(_delta: float) -> void:
	var player = get_parent().get_node("Player")
	var now_near := overlaps_body(player)
	if now_near != near:
		near = now_near
		queue_redraw()
	if near and Input.is_action_just_pressed("p2_grab"):
		hour = (hour + 1) % 5
		$Hand.rotation_degrees = hour * 30
		hour_changed.emit(hour)

func _draw() -> void:
	var wood := Color("6b4530")
	# Table: the floor is 32 px below this node.
	draw_rect(Rect2(-36, 8, 72, 8), wood)
	for x in [-30.0, 23.0]:
		draw_rect(Rect2(x, 16, 7, 16), Color("4a2f22"))
	# Watch.
	var center := Vector2(0, -8)
	if near:
		draw_circle(center, 25, Color(1.0, 0.85, 0.4, 0.3))
	draw_circle(center, 18, Color("d9a93f"))
	draw_circle(center, 15, Color("f1e8d2"))
	draw_circle(center + Vector2(0, -20), 4, Color("d9a93f"))
	for i in 5:
		var mark := Vector2.UP.rotated(deg_to_rad(i * 30.0))
		draw_line(center + mark * 11, center + mark * 14, Color("2b2731"), 2.0)
