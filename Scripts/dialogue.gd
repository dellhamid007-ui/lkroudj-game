extends CanvasLayer

# The dialogue box used by the cutscenes. Call play() with a list of
# [character, text, mirrored] and wait for the "finished" signal.

signal finished

const FONT := preload("res://Fonts/PixelifySans.ttf")
const BLIP := preload("res://Sounds/text_blip.mp3")
const LETTERS_PER_SECOND := 40.0

var box: PanelContainer
var portrait: TextureRect
var name_label: Label
var text_label: Label
var blip := AudioStreamPlayer.new()

var lines := []
var line := -1
var typed := 0.0

# A black rectangle above everything, for fading in and out.
static func make_fade(parent: Node) -> ColorRect:
	var layer := CanvasLayer.new()
	layer.layer = 3
	parent.add_child(layer)
	var rect := ColorRect.new()
	rect.color = Color.BLACK
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(rect)
	return rect

func _ready() -> void:
	layer = 2
	var stream: AudioStreamMP3 = BLIP.duplicate()
	stream.loop = true
	blip.stream = stream
	blip.volume_db = -8.0
	add_child(blip)
	build()

func play(new_lines: Array) -> void:
	lines = new_lines
	line = -1
	next_line()

func stop() -> void:
	box.hide()
	blip.stop()

func active() -> bool:
	return box.visible

func next_line() -> void:
	line += 1
	if line >= lines.size():
		stop()
		finished.emit()
		return
	var character: String = lines[line][0]
	portrait.texture = face(character)
	portrait.flip_h = lines[line][2]
	name_label.text = character.capitalize()
	text_label.text = lines[line][1]
	text_label.visible_characters = 0
	typed = 0.0
	box.show()
	blip.play()

func _process(delta: float) -> void:
	if not box.visible:
		return
	typed += LETTERS_PER_SECOND * delta
	text_label.visible_characters = int(typed)
	if typed >= text_label.text.length():
		blip.stop()

func _unhandled_input(event: InputEvent) -> void:
	if not box.visible:
		return
	if event.is_action_pressed("p1_grab") or event.is_action_pressed("p2_grab"):
		get_viewport().set_input_as_handled()
		if typed < text_label.text.length():
			typed = text_label.text.length() # first press shows the whole line
			text_label.visible_characters = -1
			blip.stop()
		else:
			next_line()

func panel_style(fill: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(4)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(16)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style

func make_label(font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", FONT)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func build() -> void:
	box = PanelContainer.new()
	box.add_theme_stylebox_override("panel", panel_style(Color("1e1b2eee"), Color("e8b86d")))
	box.position = Vector2(60, 30)
	box.size = Vector2(700, 170)
	box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	box.hide()
	add_child(box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	box.add_child(row)

	var frame := PanelContainer.new()
	var frame_style := panel_style(Color("3b3552"), Color("e8b86d"))
	frame_style.set_content_margin_all(6)
	frame_style.shadow_size = 0
	frame.add_theme_stylebox_override("panel", frame_style)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(frame)

	portrait = TextureRect.new()
	portrait.custom_minimum_size = Vector2(112, 112)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	frame.add_child(portrait)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(column)
	name_label = make_label(28, Color("e8b86d"))
	column.add_child(name_label)
	text_label = make_label(24, Color("f6efe2"))
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(text_label)
	var hint := make_label(16, Color("a9a2c4"))
	hint.text = "E / Enter  >    Esc: skip"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	column.add_child(hint)

# Head and shoulders, cut from the idle sprite.
func face(character: String) -> Texture2D:
	var full := Game.texture(character, "idle")
	var unit := full.get_height() / 64.0
	var atlas := AtlasTexture.new()
	atlas.atlas = full
	atlas.region = Rect2(Vector2(16, 0) * unit, Vector2(32, 32) * unit)
	return atlas
