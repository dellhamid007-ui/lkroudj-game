extends RefCounted
# Puts an old level back the way the players left it: solved.

const VIEWS := ["HBoxContainer/Right/SubViewport/Past", "HBoxContainer/Left/SubViewport/Future"]

static func restore(scene: Node, level: String) -> void:
	# On a visit the countdown is the only writing on the screen.
	for label in scene.find_children("*", "Label", true, false):
		label.hide()
	for path in VIEWS:
		var page := scene.get_node_or_null(path + "/Page")
		if page:
			page.queue_free()
	if level == "tower":
		scene.dialogue.stop()
		scene.fade.color.a = 0.0
		scene.loose_hand.hide()
		scene.minute_hand.show()
		scene.start_playing()
		for i in 2: # side by side: standing inside each other they cannot walk
			scene.players[i].position = Vector2(170 + i * 90, 554)
		return
	scene.won = true # no "floor cleared" screen on a visit
	var past: Node = scene.get_node(VIEWS[0])
	var future: Node = scene.get_node(VIEWS[1])
	for view in [past, future]:
		var button: Node = view.get_node_or_null("StompButton")
		if button:
			button.time_left = INF # stays pressed
			button.set_state(true)
	if level == "main":
		past.get_node("Soil").is_planted = true
		past.get_node("Soil").queue_redraw()
		past.get_node("Seed").queue_free()
		future.get_node("Tree").grow()
		for view in [past, future]:
			view.get_node("Box").position.x = -130.0
	elif level == "room2":
		past.get_node("Bridge").braces = 0
		for view in [past, future]:
			for i in [2, 3, 4]:
				view.get_node("Bridge").reinforce(i)
	elif level == "room3":
		var watch := past.get_node("Clock")
		watch.hour = 4
		watch.get_node("Hand").rotation_degrees = 120
		future.get_node("ClockPlatform").set_hour(4)

