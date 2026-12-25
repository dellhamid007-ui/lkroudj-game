extends AnimatableBody2D

@onready var start_y := position.y

func set_hour(hour):
	var tween := create_tween()
	tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tween.tween_property(self, "position:y", start_y - hour * 40, 0.4)
