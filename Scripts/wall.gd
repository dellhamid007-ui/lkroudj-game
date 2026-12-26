@tool
extends StaticBody2D

@export var size := Vector2(200, 32):
	set(value):
		size = value
		queue_redraw()

@export var color := Color.SLATE_GRAY:
	set(value):
		color = value
		queue_redraw()

@export var top_texture: Texture2D:
	set(value):
		var old := top_texture
		top_texture = value
		_sync_texture_signal(old, top_texture, body_texture)
		queue_redraw()

@export var body_texture: Texture2D:
	set(value):
		var old := body_texture
		body_texture = value
		_sync_texture_signal(old, body_texture, top_texture)
		queue_redraw()

@export_range(0.25, 8.0, 0.25, "or_greater") var tile_scale := 1.0:
	set(value):
		tile_scale = value
		queue_redraw()

func _sync_texture_signal(old_tex: Texture2D, new_tex: Texture2D, other_tex: Texture2D) -> void:
	if old_tex != null and old_tex != new_tex and old_tex != other_tex:
		if old_tex.changed.is_connected(queue_redraw):
			old_tex.changed.disconnect(queue_redraw)
	if new_tex != null and not new_tex.changed.is_connected(queue_redraw):
		new_tex.changed.connect(queue_redraw)

func _resolve_texture(tex: Texture2D) -> Dictionary:
	if tex == null:
		return {}
	var base_tex := tex
	var r := Rect2(Vector2.ZERO, tex.get_size())
	if tex is AtlasTexture:
		var atlas := tex as AtlasTexture
		if atlas.atlas == null:
			return {}
		base_tex = atlas.atlas
		r = atlas.region if (atlas.region.size.x > 0.0 and atlas.region.size.y > 0.0) else Rect2(Vector2.ZERO, base_tex.get_size())
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return {}
	return {"tex": base_tex, "region": r}

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var shape := RectangleShape2D.new()
	shape.size = size
	var collision := CollisionShape2D.new()
	collision.shape = shape
	add_child(collision)

func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return

	var rect := Rect2(-size / 2.0, size)
	var top_data := _resolve_texture(top_texture)
	if top_data.is_empty():
		draw_rect(rect, color)
		return

	var s := maxf(tile_scale, 0.01)
	var top_tex: Texture2D = top_data["tex"]
	var top_src: Rect2 = top_data["region"]
	var first_row_h := minf(top_src.size.y * s, size.y)
	_draw_tiled_row(top_tex, top_src, rect.position.x, rect.end.x, rect.position.y, first_row_h, s)

	var y := rect.position.y + first_row_h
	if y < rect.end.y - 0.001:
		var body_data := _resolve_texture(body_texture)
		if not body_data.is_empty():
			var body_tex: Texture2D = body_data["tex"]
			var body_src: Rect2 = body_data["region"]
			while y < rect.end.y - 0.001:
				var row_h := minf(body_src.size.y * s, rect.end.y - y)
				_draw_tiled_row(body_tex, body_src, rect.position.x, rect.end.x, y, row_h, s)
				y += body_src.size.y * s
		else:
			draw_rect(Rect2(rect.position.x, y, rect.size.x, rect.end.y - y), color)

func _draw_tiled_row(tex: Texture2D, src: Rect2, start_x: float, end_x: float, y: float, max_h: float, s: float) -> void:
	var step_x := src.size.x * s
	var row_h := minf(src.size.y * s, max_h)
	var src_h := row_h / s
	var x := start_x
	while x < end_x - 0.001:
		var draw_w := minf(step_x, end_x - x)
		var src_w := draw_w / s
		draw_texture_rect_region(tex, Rect2(x, y, draw_w, row_h), Rect2(src.position, Vector2(src_w, src_h)))
		x += step_x
