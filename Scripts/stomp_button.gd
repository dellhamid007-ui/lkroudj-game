@tool
extends Area2D

signal pressed_changed(is_pressed: bool)

@export var hold_time := 3.0 # seconds, set per button

var is_pressed := false
var time_left := 0.0

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var occupied := false
	var stomped := false
	for body in get_overlapping_bodies():
		if "landed_at" in body:
			occupied = true
			if Time.get_ticks_msec() - body.landed_at < 150:
				stomped = true

	if occupied and (stomped or is_pressed):
		time_left = hold_time
		set_state(true)
	elif is_pressed:
		time_left -= delta
		if time_left <= 0.0:
			set_state(false)

func set_state(value: bool) -> void:
	if is_pressed == value:
		return
	is_pressed = value
	queue_redraw()
	pressed_changed.emit(value)
	if value:
		get_tree().call_group("exits", "open") # both exit doors, past and future

# A stone pressure plate with a light in the middle.
func _draw() -> void:
	var height := 5.0 if is_pressed else 13.0
	var light := Color("6dffb0") if is_pressed else Color("ff7a45")
	draw_colored_polygon(PackedVector2Array([Vector2(-46, 0), Vector2(-38, -6), Vector2(38, -6), Vector2(46, 0)]), Color("2b2731"))
	draw_rect(Rect2(-32, -height, 64, height), Color("77707a"))
	draw_rect(Rect2(-32, -height, 64, 3), Color("a39ba6"))
	for x in [-26.0, 26.0]:
		draw_circle(Vector2(x, -height / 2), 2.0, Color("2b2731"))
	draw_rect(Rect2(-12, -height - 2, 24, 4), light)
	draw_circle(Vector2(0, -height), 14.0, Color(light, 0.2))
