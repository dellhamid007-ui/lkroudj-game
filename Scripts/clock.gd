extends Area2D

signal hour_changed(hour)

var hour := 0

func _process(_delta):
	var player = get_parent().get_node("Player")
	if Input.is_action_just_pressed("p2_grab") and overlaps_body(player):
		hour = (hour + 1) % 12
		$Hand.rotation_degrees = hour * 30
		hour_changed.emit(hour)
