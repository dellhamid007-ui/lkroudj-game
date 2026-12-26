extends "res://Scripts/menu.gd"
# The secret door menu, in the same style as the main menu.

const Decor := preload("res://Scripts/room_decor.gd")

signal chosen(place: String)

var back := false # true while visiting an old level

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_tower_wall()
	move_sound = UI.sound(self, MOVE_SOUND)
	pick_sound = UI.sound(self, PICK_SOUND)
	column = VBoxContainer.new()
	column.position = Vector2(150, 24)
	column.custom_minimum_size.x = 560
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	column.add_child(UI.label("SECRET DOOR", 72, UI.GOLD))
	column.add_child(UI.label("Where will you search?", 28))
	var places := [["The shared level", "tower"], ["Level 1", "main"], ["Level 2", "room2"], ["Level 3", "room3"]]
	if back:
		places.append(["Back to the last door", "room4"])
	for entry in places:
		add_button(entry[0], func(): chosen.emit(entry[1]))
	build_popup()
	if not back:
		column.add_child(UI.label("Esc to stay here", 20, UI.GOLD))
	buttons[0].grab_focus()

# Inside the clock tower: its stone wall, two torches and the great clock.
func build_tower_wall() -> void:
	Decor.picture(self, "wall", Vector2.ZERO, Vector2(4, 4)).modulate = Color(0.55, 0.5, 0.7)
	Decor.torch(self, Vector2(90, 330))
	Decor.torch(self, Vector2(720, 330))
	Decor.picture(self, "clock_empty", Vector2(800, 170), Vector2(8, 8))
	var hand := Sprite2D.new()
	hand.texture = load("res://Sprites/tower/minute_hand.png")
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hand.position = Vector2(992, 362)
	hand.scale = Vector2.ONE * 3.4
	add_child(hand)
	hand.create_tween().set_loops().tween_property(hand, "rotation", TAU, 6.0).from(0.0)
