@tool
extends CharacterBody2D

signal landed

const CRATE := preload("res://Sprites/castle/other_and_decorative.png")

var held := false
var landed_at := -1000

func _ready() -> void:
	if not Engine.is_editor_hint():
		add_to_group("boxes")

func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or held:
		return
	velocity.y += 1200.0 * delta
	var was_on_floor := is_on_floor()
	move_and_slide()
	if is_on_floor() and not was_on_floor:
		landed_at = Time.get_ticks_msec()
		landed.emit()

func set_held(value: bool) -> void:
	held = value
	velocity = Vector2.ZERO
	$CollisionShape2D.set_deferred("disabled", value)

# The castle pack's iron-bound crate.
func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect_region(CRATE, Rect2(-24, -24, 48, 48), Rect2(209, 113, 14, 15), Color(1.5, 1.3, 1.15))
