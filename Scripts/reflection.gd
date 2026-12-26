extends ColorRect
# A reflective floor strip. Follows the camera every frame.

func _process(_delta: float) -> void:
	var top := get_viewport_transform() * get_global_transform().origin
	(material as ShaderMaterial).set_shader_parameter("line_v", top.y / get_viewport_rect().size.y)
