extends Node2D
# The floor before the top. A gear blocks each side, and only your friend's
# lever can lift it. The brake overheats quickly, so pull when they are ready.

const PLAYER := preload("res://Scenes/player.tscn")
const UI := preload("res://Scripts/ui.gd")
const Decor := preload("res://Scripts/room_decor.gd")
const Realism := preload("res://Scripts/realism.gd")

const FLOOR_Y := 600.0
const GEAR_X := [320.0, 960.0]      # gear blocking player 1, player 2
const SPAWNS := [70.0, 1210.0]
const GOALS := [560.0, 720.0]
const LEVERS := [[150.0, 490.0], [1130.0, 790.0]] # where player 1, player 2 can pull
const HOLD_TIME := 1.8              # seconds the brake lasts
const COOL_TIME := 2.0

var players: Array[CharacterBody2D] = []
var gears: Array[Node2D] = []
var lift := [0.0, 0.0]              # 0 = down, 1 = fully up
var heat := [0.0, 0.0]              # of each player's brake
var cooling := [false, false]
var meters: Array[Label] = []
var handles: Array[Line2D] = []
var handle_owner: Array[int] = []
var done := false

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for i in 2:
		var wall := Decor.picture(self, "wall", Vector2(640 * i, 0), Vector2(4, 4))
		wall.region_enabled = true
		wall.region_rect = Rect2(0, 0, 160, 150)
		wall.modulate = [Color(0.5, 0.55, 0.75), Color.WHITE][i]
	Decor.tiled(self, Decor.MAIN, Rect2(1152, 80, 144, 112), Rect2(0, FLOOR_Y, 1280, 144), Color(2.6, 2.1, 1.9))
	solid(Rect2(-400, FLOOR_Y, 2080, 200))
	solid(Rect2(-40, -600, 40, 1200))
	solid(Rect2(1280, -600, 40, 1200))
	solid(Rect2(637, -600, 6, 1200))
	box(Rect2(637, 0, 6, FLOOR_Y), Color.WHITE)

	for i in 2:
		add_doorway(GOALS[i])
		for x in LEVERS[i]:
			add_lever(x, i)
		add_frame(GEAR_X[i])
		var gear := Node2D.new()
		add_child(gear)
		for y in [FLOOR_Y - 60, FLOOR_Y - 180, FLOOR_Y - 300]:
			gear.add_child(cog(Vector2(GEAR_X[i], y)))
		gears.append(gear)
		var meter := UI.label("", 24, [UI.P1, UI.P2][i])
		meter.position = Vector2(640 * i, 150)
		meter.size.x = 640
		add_child(meter)
		meters.append(meter)

	var help := UI.label("Hold E / Enter at your lever to lift your FRIEND's gear.\nReach the stairways.", 26)
	help.position = Vector2(0, 60)
	help.size.x = 1280
	add_child(help)

	for i in 2:
		var player := PLAYER.instantiate()
		player.input_prefix = "p%d" % (i + 1)
		player.position = Vector2(SPAWNS[i], FLOOR_Y - 32)
		add_child(player)
		player.get_node("Camera2D").enabled = false
		players.append(player)
	var camera := Camera2D.new()
	camera.position = Vector2(640, 360)
	add_child(camera)

func add_doorway(x: float) -> void:
	Realism.drawing(self, Vector2(x, FLOOR_Y), func(n: Node2D):
		n.draw_circle(Vector2(0, -88), 46, Color("7a7480"))
		n.draw_rect(Rect2(-46, -88, 92, 88), Color("7a7480"))
		n.draw_circle(Vector2(0, -88), 36, Color("0f0c14"))
		n.draw_rect(Rect2(-36, -88, 72, 88), Color("0f0c14"))
		for step in 3: # stairs going up
			n.draw_rect(Rect2(-36 + step * 12, -10 - step * 10, 72 - step * 12, 10), Color("4b4554").darkened(step * 0.2)))

# A floor lever: iron base, a rod that tips when pulled, a coloured grip.
func add_lever(x: float, owner_index: int) -> void:
	Realism.drawing(self, Vector2(x, FLOOR_Y), func(n: Node2D):
		n.draw_colored_polygon(PackedVector2Array([Vector2(-20, 0), Vector2(-12, -14), Vector2(12, -14), Vector2(20, 0)]), Color("2e2c33"))
		for dx in [-12.0, 12.0]:
			n.draw_circle(Vector2(dx, -5), 2.5, Color("8b8894")))
	var rod := Line2D.new()
	rod.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -42)])
	rod.width = 6.0
	rod.default_color = Color("8b8894")
	rod.position = Vector2(x, FLOOR_Y - 12)
	rod.rotation = -0.5
	var grip := Line2D.new()
	grip.points = PackedVector2Array([Vector2(0, -42), Vector2(0, -56)])
	grip.width = 11.0
	grip.default_color = [UI.P1, UI.P2][owner_index].darkened(0.3)
	rod.add_child(grip)
	add_child(rod)
	handles.append(rod)
	handle_owner.append(owner_index)

# The timber frame and iron rail the gears slide up.
func add_frame(x: float) -> void:
	Realism.drawing(self, Vector2(x, 0), func(n: Node2D):
		n.draw_rect(Rect2(-7, 40, 14, FLOOR_Y - 40), Color("26232b"))
		n.draw_rect(Rect2(-2, 40, 3, FLOOR_Y - 40), Color("6b6872"))
		for side in [-84.0, 70.0]:
			n.draw_rect(Rect2(side, 40, 14, FLOOR_Y - 40), Color("4a2f20"))
			n.draw_rect(Rect2(side, 40, 4, FLOOR_Y - 40), Color("6e4a30"))
		n.draw_rect(Rect2(-92, 40, 184, 20), Color("4a2f20"))
		n.draw_circle(Vector2(0, 62), 16, Color("6b6872"))
		n.draw_circle(Vector2(0, 62), 5, Color("2e2c33")))

func box(rect: Rect2, color: Color) -> void:
	var node := ColorRect.new()
	node.position = rect.position
	node.size = rect.size
	node.color = color
	add_child(node)

func solid(rect: Rect2) -> void:
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func cog(at: Vector2) -> Polygon2D:
	var shape := Polygon2D.new()
	var points := PackedVector2Array()
	for i in 40:
		points.append(Vector2.from_angle(TAU * i / 40.0) * (62.0 if i % 4 < 2 else 48.0))
	shape.polygon = points
	shape.color = Color("b58a4a")
	shape.position = at
	var hub := Polygon2D.new()
	hub.polygon = points
	hub.scale = Vector2.ONE * 0.3
	hub.color = Color("3b2a1e")
	shape.add_child(hub)
	return shape

func pulling(i: int) -> bool:
	var player := players[i]
	if not Input.is_action_pressed(player.input_prefix + "_grab") or not player.is_on_floor():
		return false
	return LEVERS[i].any(func(x): return absf(player.position.x - x) < 45.0)

func _physics_process(delta: float) -> void:
	if done:
		return
	var held := [false, false] # is gear i being lifted
	for i in 2:
		var active: bool = pulling(i) and not cooling[i]
		if active:
			heat[i] += delta / HOLD_TIME
			cooling[i] = heat[i] >= 1.0
		else:
			heat[i] = maxf(heat[i] - delta / COOL_TIME, 0.0)
			if heat[i] == 0.0:
				cooling[i] = false
		held[1 - i] = active
		for k in handles.size():
			if handle_owner[k] == i:
				var here: bool = active and absf(players[i].position.x - handles[k].position.x) < 45.0
				handles[k].rotation = 0.5 if here else -0.5
		meters[i].text = "Brake cooling..." if cooling[i] else "Brake: %d%%" % roundi((1.0 - heat[i]) * 100)

	for i in 2:
		lift[i] = move_toward(lift[i], 1.0 if held[i] else 0.0, delta * 4.0)
		gears[i].position.y = -lift[i] * 130.0
		for wheel in gears[i].get_children():
			if not held[i]:
				wheel.rotation += delta * 3.0
		# A lowered gear throws the player back to the side they came from.
		var player := players[i]
		var away: float = player.position.x - GEAR_X[i]
		if lift[i] < 0.6 and absf(away) < 80.0:
			player.position.x = GEAR_X[i] + signf(away if away != 0.0 else 1.0) * 100.0

	if absf(players[0].position.x - GOALS[0]) < 45.0 and absf(players[1].position.x - GOALS[1]) < 45.0:
		done = true
		Game.go("res://Scenes/room4.tscn", "THE TOP", "Meanwhile...")
