extends CharacterBody2D

@export var input_prefix := "p1"
@export var speed := 250.0
@export var crouch_speed := 120.0
@export var jump_velocity := -500.0
@export var gravity := 1200.0
@export var character := "" # anes, adnane, abdelhamid or maram

var crouching := false

@onready var sprite: Sprite2D = $Sprite2D
@onready var collision: CollisionShape2D = $CollisionShape2D

var landed_at := -1000
var facing := 1.0
var held_box: CharacterBody2D = null
var frames := {}

func _ready() -> void:
	# Give each player its own shape, so one crouching doesn't shrink both.
	collision.shape = collision.shape.duplicate()
	load_character()

func load_character() -> void:
	character = Game.picks[input_prefix]
	for pose in ["idle", "walk-a", "walk-b", "squat"]:
		var path := "res://Sprites/%s-%s.png" % [character, pose]
		if not ResourceLoader.exists(path):
			push_warning("Missing picture: " + path)
			frames.clear()
			return
		frames[pose] = load(path)
	sprite.texture = frames["idle"]
	sprite.scale = Vector2.ONE * 128.0 / frames["idle"].get_height()
	sprite.position.y = -32.0 # keeps the feet on the floor
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$ColorRect.hide()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	var wants_crouch := Input.is_action_pressed(input_prefix + "_crouch")
	if wants_crouch and is_on_floor():
		set_crouch(true)
	elif not wants_crouch and crouching and not test_move(global_transform, Vector2(0, -32)):
		set_crouch(false) # only stand up if there is headroom

	if Input.is_action_just_pressed(input_prefix + "_jump") and is_on_floor() and not crouching:
		velocity.y = jump_velocity

	var direction := Input.get_axis(input_prefix + "_left", input_prefix + "_right")
	velocity.x = direction * (crouch_speed if crouching else speed)
	if direction != 0:
		facing = signf(direction)

	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		landed_at = Time.get_ticks_msec()

	if Input.is_action_just_pressed(input_prefix + "_grab"):
		if held_box:
			drop_box()
		elif is_on_floor():
			grab_box()
	if held_box:
		held_box.global_position = global_position + Vector2(0, -120)

	update_sprite()

func set_crouch(value: bool) -> void:
	if crouching == value:
		return
	crouching = value
	var height := 32.0 if value else 64.0
	var offset := 32.0 - height / 2.0 # keeps the feet in place
	(collision.shape as RectangleShape2D).size.y = height
	collision.position.y = offset
	$ColorRect.offset_top = 32.0 - height

func grab_box() -> void:
	for box in get_tree().get_nodes_in_group("boxes"):
		# Groups span both worlds, so check the box is in this one.
		if box.get_world_2d() != get_world_2d() or box.held:
			continue
		var offset: Vector2 = box.global_position - global_position
		if absf(offset.x) < 72 and absf(offset.y) < 24:
			held_box = box
			box.set_held(true)
			return

func drop_box() -> void:
	var target := global_position + Vector2(facing * 60, 0)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = held_box.get_node("CollisionShape2D").shape
	query.transform = Transform2D(0, target)
	query.exclude = [get_rid(), held_box.get_rid()]
	# Only drop if there is free space in front of the player.
	if get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		held_box.global_position = target
		held_box.set_held(false)
		held_box = null

func update_sprite() -> void:
	if frames.is_empty():
		return
	var pose := "idle"
	if crouching:
		pose = "squat"
	elif velocity.x != 0 and is_on_floor():
		pose = "walk-a" if Time.get_ticks_msec() / 150 % 2 == 0 else "walk-b"
	sprite.texture = frames[pose]
	sprite.flip_h = facing < 0
