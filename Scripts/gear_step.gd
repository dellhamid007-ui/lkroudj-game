extends Node2D
# A stone ledge carried by a turning brass gear. Drawing only; tower.gd adds the collision.

var height := 80.0
var time := 0.0

func _process(delta: float) -> void:
	time += delta
	queue_redraw()

func _draw() -> void:
	var radius := minf(height * 0.4, 48.0)
	var centre := Vector2(96, height - radius)
	var brass := Color("b8893f")
	draw_rect(Rect2(86, 20, 20, height - 20), Color("3a3342")) # pillar
	for i in 10:
		var tooth := Vector2.from_angle(time * 0.6 + TAU * i / 10.0)
		draw_line(centre + tooth * radius * 0.7, centre + tooth * radius, brass, 10.0)
	draw_circle(centre, radius * 0.78, brass)
	draw_circle(centre, radius * 0.5, Color("6e5128"))
	draw_circle(centre, radius * 0.18, Color("e8b86d"))
	draw_rect(Rect2(0, 0, 192, 22), Color("6a6370"))
	draw_rect(Rect2(0, 0, 192, 6), Color("9b93a5"))
	for x in [48.0, 96.0, 144.0]:
		draw_line(Vector2(x, 6), Vector2(x, 22), Color("2b2731"), 2.0)
