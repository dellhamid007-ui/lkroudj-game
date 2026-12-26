extends CharacterBody2D

@export var input_prefix := "p1"
@export var speed := 250.0
@export var crouch_speed := 120.0
@export var jump_velocity := -500.0
@export var gravity := 1200.0
@export var character := "" # anes, adnane, abdelhamid or maram

# The hitbox and the drawn character use the same sizes.
const WIDTH := 48.0
const HEIGHT := 92.0
const CROUCH_HEIGHT := 64.0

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
	var shape := collision.shape as RectangleShape2D
	position.y -= (HEIGHT - shape.size.y) / 2.0 # keeps the feet where the level put them
	shape.size = Vector2(WIDTH, HEIGHT)
	$ColorRect.offset_left = -WIDTH / 2.0
	$ColorRect.offset_right = WIDTH / 2.0
	$ColorRect.offset_top = -HEIGHT / 2.0
	$ColorRect.offset_bottom = HEIGHT / 2.0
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
	# Scale by the drawn character, not the picture: some have empty space on top.
	var drawn: int = frames["idle"].get_image().get_used_rect().size.y
	sprite.scale = Vector2.ONE * HEIGHT / drawn
	# The feet are at the bottom of the picture: put them at the bottom of the hitbox.
	sprite.position.y = HEIGHT / 2.0 - frames["idle"].get_height() * sprite.scale.y / 2.0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	$ColorRect.hide()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y += gravity * delta

	var wants_crouch := Input.is_action_pressed(input_prefix + "_crouch")
	if wants_crouch and is_on_floor():
		set_crouch(true)
	elif not wants_crouch and crouching and not test_move(global_transform, Vector2(0, CROUCH_HEIGHT - HEIGHT)):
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
		held_box.global_position = global_position + Vector2(0, -72)

	update_sprite()

func set_crouch(value: bool) -> void:
	if crouching == value:
		return
	crouching = value
	var height := CROUCH_HEIGHT if value else HEIGHT
	var offset := (HEIGHT - height) / 2.0 # keeps the feet in place
	(collision.shape as RectangleShape2D).size.y = height
	collision.position.y = offset
	$ColorRect.offset_top = HEIGHT / 2.0 - height

func grab_box() -> void:
	for box in get_tree().get_nodes_in_group("boxes"):
		# Groups span both worlds, so check the box is in this one.
		if box.get_world_2d() != get_world_2d() or box.held:
			continue
		var offset: Vector2 = box.global_position - global_position
		# Height of the object above the player's feet: anything the body can touch.
		var above_feet := HEIGHT / 2.0 - offset.y
		if absf(offset.x) < 100 and above_feet > -8 and above_feet < 100:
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
