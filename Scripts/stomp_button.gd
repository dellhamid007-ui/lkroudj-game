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

func _draw() -> void:
	var height := 4.0 if is_pressed else 12.0
	var color := Color.GREEN if is_pressed else Color.RED
	draw_rect(Rect2(-32, -height, 64, height), color)
