extends Node2D
# How a secret door looks: a stone arch with a turning violet clock inside.

const UI := preload("res://Scripts/ui.gd")
var time := 0.0

func _ready() -> void:
	modulate.a = 0.0 # secret until someone comes close

func _process(delta: float) -> void:
	time += delta
	var away := INF
	for player in get_parent().get_children():
		if "input_prefix" in player:
			away = minf(away, player.position.distance_to(position + Vector2(0, -32)))
	# Starts to show at 150 px, fully there at 80 px.
	modulate.a = clampf((150.0 - away) / 70.0, 0.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var top := Vector2(0, -90)
	draw_circle(top, 66, Color(0.6, 0.35, 1.0, 0.15 + 0.08 * sin(time * 3.0)))
	for layer in [[48.0, Color("6a6370")], [38.0, Color("2a1650")]]:
		draw_circle(top, layer[0], layer[1])
		draw_rect(Rect2(-layer[0], top.y, layer[0] * 2, 90), layer[1])
	for i in 3:
		var start := time * (1.5 - i * 0.4) + i * 2.0
		draw_arc(top, 30 - i * 8, start, start + 4.0, 24, Color("b58cff"), 3.0)
	draw_line(top, top + Vector2.from_angle(time * 2.0) * 26, UI.GOLD, 4.0)
	draw_line(top, top + Vector2.from_angle(time * 0.3) * 17, UI.GOLD, 4.0)
	draw_circle(top + Vector2(0, -50), 7, UI.GOLD)
