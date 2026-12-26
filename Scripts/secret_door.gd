extends CanvasLayer
# Secret doors in the last level, and the visits back to earlier levels.

const UI := preload("res://Scripts/ui.gd")
const Solved := preload("res://Scripts/solved.gd")
const Portal := preload("res://Scripts/secret_portal.gd")
const Menu := preload("res://Scripts/secret_menu.gd")
const PLACES := ["main", "room2", "room3", "tower"]
const SPOTS := [Vector2(115, 600), Vector2(1165, 600)]

var scene: Node
var level := ""
var portals: Array[Node2D] = []
var menu: Control
var ready_at := {} # "p1" / "p2" -> [player, door] after pressing at it

func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS

func open() -> void:
	if menu:
		return
	menu = Menu.new()
	menu.back = level != "room4"
	menu.chosen.connect(go)
	add_child(menu)
	get_tree().paused = true

func close() -> void:
	if menu:
		menu.queue_free()
		menu = null

func go(place: String) -> void:
	close()
	get_tree().paused = false
	if place != "" and place != level:
		get_tree().change_scene_to_file("res://Scenes/%s.tscn" % place)

func _physics_process(_delta: float) -> void:
	if get_tree().current_scene != scene:
		scene = get_tree().current_scene
		portals.clear()
		ready_at.clear()
		if scene == null:
			return
		level = scene.scene_file_path.get_file().get_basename()
		if Countdown.running() and level in PLACES:
			Solved.restore(scene, level)
			add_start_doors()
	if scene and level == "room4":
		show_portals(Countdown.running())

# The same secret door where each player starts, to move between levels.
func add_start_doors() -> void:
	if level == "tower":
		add_portal(scene, Vector2(110, 600))
		return
	for path in Solved.VIEWS:
		var world: Node = scene.get_node(path)
		add_portal(world, world.get_node("Player").position + Vector2(0, 46)) # on the floor

func add_portal(world: Node, spot: Vector2) -> void:
	var portal := Portal.new()
	portal.position = spot
	world.add_child(portal)
	for child in world.get_children():
		if "input_prefix" in child:
			world.move_child(portal, child.get_index()) # behind the players
			break
	portals.append(portal)

func show_portals(wanted: bool) -> void:
	if wanted and portals.is_empty():
		for spot in SPOTS:
			add_portal(scene, spot)
	elif not wanted:
		for portal in portals:
			portal.queue_free()
		portals.clear()

func _input(event: InputEvent) -> void:
	if menu and event is InputEventKey and event.pressed and event.physical_keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		go("")
		return
	if menu or get_tree().paused or not Countdown.running() or not event is InputEventKey:
		return
	# Both players must press: E for player 1, Enter for player 2.
	for portal in portals:
		for player in portal.get_parent().get_children():
			if "input_prefix" in player and event.is_action_pressed(player.input_prefix + "_grab") \
					and at_door(player, portal):
				get_viewport().set_input_as_handled()
				ready_at[player.input_prefix] = [player, portal]
				if both_ready():
					ready_at.clear()
					open()
				return

func at_door(player: Node2D, portal: Node2D) -> bool:
	return player.position.distance_to(portal.position + Vector2(0, -32)) < 70

func both_ready() -> bool:
	for key in ready_at.keys():
		if not is_instance_valid(ready_at[key][1]) or not at_door(ready_at[key][0], ready_at[key][1]):
			ready_at.erase(key) # walked away: they must press again
	if ready_at.size() < 2:
		return false
	var a: Node2D = ready_at["p1"][1]
	var b: Node2D = ready_at["p2"][1]
	return level != "room4" or a != b # the last level: one door each
