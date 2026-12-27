extends Node2D

# THE GEARS: the floor before the top. Left = P1 (future), right = P2 (past).
# Hold grab (E / Enter) at a lever to lift your FRIEND'S gear.
# 1. P2 holds the floor lever, P1 rides up.
# 2. P1 holds the lever up there, P2 rides up.
# 3. Both knock on their doors at the same moment.

const PLAYER := preload("res://Scenes/player.tscn")
const Decor := preload("res://Scripts/room_decor.gd")
const Ruin := preload("res://Scripts/future_ruin.gd")
const EXIT := preload("res://Scenes/exit_zone.tscn")
const UI := preload("res://Scripts/ui.gd")

const SYNC_MS := 400 # how close the two knocks must be
const HOLD_TIME := 0.8 # seconds a gear waits after the lever is let go
const SPEED := 100.0   # pixels per second
const FLOOR_Y := 600.0
const TOP_Y := 320.0
const GEAR_X := [300.0, 980.0]
const DOOR_X := [570.0, 710.0]
const SPAWN_X := [180.0, 1100.0]
# Where each lever is, and whose gear it lifts (0 = P1, 1 = P2).
const LEVERS := [
	{"user": 1, "pos": Vector2(1190, FLOOR_Y), "lifts": 0},
	{"user": 0, "pos": Vector2(440, TOP_Y), "lifts": 1},
]

var players: Array[CharacterBody2D] = []
var gears: Array[AnimatableBody2D] = []
var doors: Array[Node2D] = []
var knocked := [-100000, -100000]
var opened_at := -1
var status: Label
var wait := [0.0, 0.0]
var pulled := [false, false]
var spin := [0.0, 0.0]
var won := false
var win_screen: ColorRect
var art := Node2D.new()

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 2:
		var wall := Decor.picture(self, "wall", Vector2(640 * i, 0), Vector2(4, 4))
		wall.region_enabled = true
		wall.region_rect = Rect2(0, 0, 160, 150)
		wall.modulate = [Color(0.5, 0.55, 0.75), Color.WHITE][i]
	Decor.torch(self, Vector2(130, 260))
	Decor.torch(self, Vector2(1150, 260))
	brick(Rect2(0, FLOOR_Y, 1280, 144))
	solid(Rect2(-40, FLOOR_Y, 1360, 200))
	solid(Rect2(-40, -600, 40, 1200))
	solid(Rect2(1280, -600, 40, 1200))
	solid(Rect2(634, -600, 12, 1200)) # the split between the two times
	for ledge in [Rect2(368, TOP_Y, 266, 28), Rect2(646, TOP_Y, 266, 28)]:
		brick(ledge)
		solid(ledge, true)

	Ruin.add(self, FLOOR_Y, [Vector2(70, 40), Vector2(230, 190), Vector2(520, 20), Vector2(150, 420), Vector2(590, 380)], [80.0, 450.0, 590.0])
	art.draw.connect(draw_machines)
	add_child(art)
	for i in 2:
		var gear := AnimatableBody2D.new()
		gear.sync_to_physics = false # moved by hand, riders are carried below
		gear.position = Vector2(GEAR_X[i], FLOOR_Y - 1)
		var collision := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = Vector2(130, 14)
		collision.shape = shape
		collision.position.y = 7
		collision.one_way_collision = true
		gear.add_child(collision)
		add_child(gear)
		gears.append(gear)

	for x in DOOR_X: # the same doors as on the other floors
		var door := EXIT.instantiate()
		door.position = Vector2(x, TOP_Y)
		add_child(door)
		doors.append(door)

	for i in 2:
		var player := PLAYER.instantiate()
		player.input_prefix = "p%d" % (i + 1)
		player.position = Vector2(SPAWN_X[i], FLOOR_Y - 46)
		add_child(player)
		player.get_node("Camera2D").enabled = false
		players.append(player)

	var camera := Camera2D.new()
	camera.position = Vector2(640, 360)
	add_child(camera)

	add_text("THE GEARS", Vector2(0, 40), 40, UI.GOLD, 1280)
	add_text("Hold E or Enter at a lever to lift your friend's gear (same colour).", Vector2(0, 95), 22, UI.CREAM, 1280)
	status = UI.label("Then knock on your doors at the same moment.", 22, UI.GOLD)
	status.position = Vector2(0, 135)
	status.size.x = 1280
	add_child(status)

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	win_screen = ColorRect.new()
	win_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.name = "Label"
	win_screen.add_child(label)
	layer.add_child(win_screen)
	Game.style_win_screen(win_screen)
	win_screen.hide()

func add_text(words: String, pos: Vector2, size: int, color: Color, width: float) -> void:
	var label := UI.label(words, size, color)
	label.position = pos
	label.size.x = width
	add_child(label)

func brick(area: Rect2) -> void:
	Decor.tiled(self, Decor.MAIN, Rect2(1152, 80, 144, 112), area, Color(2.6, 2.1, 1.9))
	Decor.tiled(self, Decor.MAIN, Rect2(1152, 48, 112, 16), Rect2(area.position, Vector2(area.size.x, 16)), Color(3.2, 2.5, 2.0))

func solid(rect: Rect2, one_way := false) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	collision.one_way_collision = one_way
	body.add_child(collision)
	add_child(body)

func _physics_process(delta: float) -> void:
	for i in LEVERS.size():
		var lever: Dictionary = LEVERS[i]
		var player := players[lever.user]
		var feet := player.position + Vector2(0, 46)
		var held: bool = feet.distance_to(lever.pos) < 60.0 and Input.is_action_pressed(player.input_prefix + "_grab")
		if held and not pulled[i]:
			Juice.play("tick", 0.6, -10.0)
		pulled[i] = held
		var target: int = lever.lifts
		wait[target] = HOLD_TIME if held else maxf(wait[target] - delta, 0.0)

	for i in 2:
		var goal := TOP_Y if wait[i] > 0.0 else FLOOR_Y - 1
		var before := gears[i].position.y
		gears[i].position.y = move_toward(before, goal, SPEED * delta)
		var moved := gears[i].position.y - before
		spin[i] -= moved * 0.03
		# Carry whoever is standing on the gear.
		for player in players:
			var feet := player.position.y + 46.0
			if moved != 0.0 and player.velocity.y >= 0.0 and absf(player.position.x - GEAR_X[i]) < 68.0 and absf(feet - before) < 8.0:
				player.position.y = gears[i].position.y - 46.0
				player.velocity.y = 0.0
	art.queue_redraw()

	if opened_at < 0:
		for i in 2:
			if at_door(i) and Input.is_action_just_pressed(players[i].input_prefix + "_grab"):
				knock(i)

	var seen := opened_at >= 0 and Time.get_ticks_msec() - opened_at > 800
	if not won and seen and at_door(0) and at_door(1):
		won = true
		win_screen.show()
		for player in players:
			player.set_physics_process(false)

# Both doors open only if the two knocks come together.
func knock(i: int) -> void:
	var now := Time.get_ticks_msec()
	var other := 1 - i
	knocked[i] = now
	var gap: int = now - knocked[other]
	Juice.play("tick", 0.8, -8.0)
	if gap <= SYNC_MS and at_door(other):
		opened_at = now
		status.text = "Together!"
		for door in doors:
			door.open()
	elif gap < 3000:
		status.text = "%s knocked %.1f s early. Try again!" % [players[other].character.capitalize(), gap / 1000.0]
	else:
		status.text = "%s knocked. Count to three and knock together." % players[i].character.capitalize()

func at_door(i: int) -> bool:
	var player := players[i]
	return player.is_on_floor() and player.position.y < TOP_Y and absf(player.position.x - DOOR_X[i]) < 40.0

# Levers, chains and the gears under the two lifts.
func draw_machines() -> void:
	art.draw_rect(Rect2(636, -20, 8, 764), Color("e8e4f4"))
	for i in LEVERS.size():
		var base: Vector2 = LEVERS[i].pos
		var tip := base + Vector2(22 if pulled[i] else -22, -48)
		art.draw_line(base + Vector2(0, -6), tip, Color("8d949e"), 7.0)
		var colour: Color = [UI.P1, UI.P2][LEVERS[i].lifts] # matches its gear
		art.draw_circle(tip, 11, colour)
		art.draw_rect(Rect2(base.x - 22, base.y - 12, 44, 12), Color("41434c"))
	for i in 2:
		var at := gears[i].position
		art.draw_line(Vector2(at.x, -20), at, Color("41434c"), 4.0)
		var center := at + Vector2(0, 40)
		for tooth in 10:
			var dir := Vector2.from_angle(spin[i] + TAU * tooth / 10.0)
			art.draw_line(center + dir * 24, center + dir * 40, [UI.P1, UI.P2][i].darkened(0.35), 10.0)
		art.draw_circle(center, 28, [UI.P1, UI.P2][i])
		art.draw_circle(center, 9, Color("5a3a24"))
		art.draw_rect(Rect2(at.x - 65, at.y, 130, 14), Color("8d6a33"))
		art.draw_rect(Rect2(at.x - 65, at.y, 130, 4), [UI.P1, UI.P2][i])

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if won and event.physical_keycode == KEY_N:
		Game.go("res://Scenes/room4.tscn", "THE TOP", "Meanwhile...")
	elif won and event.physical_keycode == KEY_R:
		get_tree().reload_current_scene()
