extends RefCounted

# Shared look of the menu screens (same style as the dialogue box).

const FONT := preload("res://Fonts/PixelifySans.ttf")
const GOLD := Color("e8b86d")
const CREAM := Color("f6efe2")
const DARK := Color("1e1b2eee")
const P1 := Color("6fc3ff")
const P2 := Color("ff9d6f")

static func panel(fill := DARK, border := GOLD, width := 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(14)
	style.shadow_color = Color(0, 0, 0, 0.35)
	style.shadow_size = 8
	return style

static func label(words: String, size: int, color := CREAM) -> Label:
	var text := Label.new()
	text.text = words
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_override("font", FONT)
	text.add_theme_font_size_override("font_size", size)
	text.add_theme_color_override("font_color", color)
	text.add_theme_color_override("font_outline_color", Color("17141f"))
	text.add_theme_constant_override("outline_size", 8)
	return text

static func sound(parent: Node, stream: AudioStream) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	parent.add_child(player)
	return player
