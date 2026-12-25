extends Control

const KEYS := {"p1": "A / D, then E", "p2": "Arrows, then Enter"}
const TITLES := {"p1": "FUTURE", "p2": "PAST"}

var index := {"p1": 0, "p2": 1}
var ready_players := {"p1": false, "p2": false}
var cards: Array[ColorRect] = []
var tags: Array[Label] = []

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 30)
	center.add_child(column)
	column.add_child(make_label("CHOOSE YOUR CHARACTERS", 40))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	column.add_child(row)

	for character in Game.CHARACTERS:
		var box := VBoxContainer.new()
		row.add_child(box)

		var card := ColorRect.new()
		card.custom_minimum_size = Vector2(180, 180)
		box.add_child(card)
		cards.append(card)

		var picture := TextureRect.new()
		picture.texture = Game.texture(character, "idle")
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(picture)
		picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		box.add_child(make_label(character.capitalize(), 24))
		var tag := make_label("", 20)
		tag.custom_minimum_size.y = 60
		box.add_child(tag)
		tags.append(tag)

	for player in KEYS:
		column.add_child(make_label("%s: %s" % [TITLES[player], KEYS[player]], 20))
	refresh()

func make_label(text: String, font_size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	return label

func _unhandled_input(event: InputEvent) -> void:
	for player in index:
		var other: String = "p2" if player == "p1" else "p1"
		if event.is_action_pressed(player + "_grab"):
			# You can't lock in a character your friend already locked.
			if ready_players[player]:
				ready_players[player] = false
			elif not (ready_players[other] and index[other] == index[player]):
				ready_players[player] = true
		elif not ready_players[player] and event.is_action_pressed(player + "_left"):
			index[player] = posmod(index[player] - 1, Game.CHARACTERS.size())
		elif not ready_players[player] and event.is_action_pressed(player + "_right"):
			index[player] = posmod(index[player] + 1, Game.CHARACTERS.size())
		else:
			continue
		refresh()

	if ready_players["p1"] and ready_players["p2"]:
		for player in index:
			Game.picks[player] = Game.CHARACTERS[index[player]]
		set_process_unhandled_input(false)
		get_tree().change_scene_to_file.call_deferred("res://Scenes/cutscene.tscn")

func refresh() -> void:
	for i in cards.size():
		var lines := []
		for player in index:
			if index[player] == i:
				lines.append(TITLES[player] + (" ✔" if ready_players[player] else ""))
		tags[i].text = "\n".join(lines)
		cards[i].color = Color.DIM_GRAY if lines.is_empty() else Color.GOLD
