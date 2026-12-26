extends Control

# Character select, inside the tower. Left/right to browse, grab to lock in.

const UI := preload("res://Scripts/ui.gd")
const WALL := preload("res://Sprites/tower/wall.png")
const CLOCK := preload("res://Sprites/tower/clock_empty.png")
const TORCH := preload("res://Sprites/tower/torch_lit.png")
const MOVE_SOUND := preload("res://Sounds/footstep_wood.mp3")
const PICK_SOUND := preload("res://Sounds/footstep_grass.mp3")

const KEYS := {"p1": "A / D (Q / D), then E", "p2": "Arrows, then Enter"}
const TITLES := {"p1": "P1 FUTURE", "p2": "P2 PAST"}
const COLORS := {"p1": UI.P1, "p2": UI.P2}

var index := {"p1": 0, "p2": 1}
var ready_players := {"p1": false, "p2": false}
var cards: Array[PanelContainer] = []
var pictures: Array[TextureRect] = []
var tags: Array[VBoxContainer] = []
var move_sound: AudioStreamPlayer
var pick_sound: AudioStreamPlayer

func _ready() -> void:
	Game.eggs.clear() # a new run
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	build_background()
	move_sound = UI.sound(self, MOVE_SOUND)
	pick_sound = UI.sound(self, PICK_SOUND)

	var column := VBoxContainer.new()
	column.position = Vector2(0, 50)
	column.size = Vector2(1280, 620)
	column.add_theme_constant_override("separation", 28)
	add_child(column)
	column.add_child(UI.label("CHOOSE YOUR CHARACTERS", 52, UI.GOLD))

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	column.add_child(row)
	for character in Game.CHARACTERS:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(240, 370)
		row.add_child(card)
		cards.append(card)
		var box := VBoxContainer.new()
		card.add_child(box)

		var picture := TextureRect.new()
		picture.texture = Game.texture(character, "idle")
		picture.custom_minimum_size = Vector2(200, 220)
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		box.add_child(picture)
		pictures.append(picture)
		box.add_child(UI.label(character.capitalize(), 30))

		var tag := VBoxContainer.new()
		tag.custom_minimum_size.y = 70
		box.add_child(tag)
		tags.append(tag)

	for player in KEYS:
		var help := UI.label("%s:  %s" % [TITLES[player], KEYS[player]], 22, COLORS[player])
		help.size_flags_horizontal = Control.SIZE_FILL
		column.add_child(help)
	column.add_child(UI.label("Esc: back to the menu", 18))
	refresh()

func build_background() -> void:
	var back := Node2D.new()
	back.position.x = -300 # puts the clock in the middle
	add_child(back)
	add_picture(back, WALL, Vector2.ZERO, 4.0)
	add_picture(back, CLOCK, Vector2(748, 78), 8.0)
	for x in [300.0, 660.0, 1200.0]:
		var torch := add_picture(back, TORCH, Vector2(x - 84, 205), 3.5)
		var flicker := create_tween().set_loops()
		flicker.tween_property(torch, "modulate", Color(1.3, 1.15, 1.0), 0.25)
		flicker.tween_property(torch, "modulate", Color(0.9, 0.85, 0.85), 0.3)
	var shade := ColorRect.new()
	shade.color = Color(0.05, 0.03, 0.1, 0.45)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

func add_picture(parent: Node, texture: Texture2D, pos: Vector2, size: float) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.centered = false
	sprite.position = pos
	sprite.scale = Vector2.ONE * size
	parent.add_child(sprite)
	return sprite

# The characters someone is looking at walk on the spot.
func _process(_delta: float) -> void:
	var step := "walk-a" if Time.get_ticks_msec() / 200 % 2 == 0 else "walk-b"
	for i in pictures.size():
		var looked_at: bool = index.values().has(i)
		pictures[i].texture = Game.texture(Game.CHARACTERS[i], step if looked_at else "idle")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		get_tree().change_scene_to_file("res://Scenes/menu.tscn")
		return
	for player in index:
		var other: String = "p2" if player == "p1" else "p1"
		if event.is_action_pressed(player + "_grab"):
			# You can't lock in a character your friend already locked.
			if ready_players[player]:
				ready_players[player] = false
			elif not (ready_players[other] and index[other] == index[player]):
				ready_players[player] = true
				pick_sound.play()
		elif not ready_players[player] and event.is_action_pressed(player + "_left"):
			index[player] = posmod(index[player] - 1, Game.CHARACTERS.size())
			move_sound.play()
		elif not ready_players[player] and event.is_action_pressed(player + "_right"):
			index[player] = posmod(index[player] + 1, Game.CHARACTERS.size())
			move_sound.play()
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
		for old in tags[i].get_children():
			old.queue_free()
		var border := UI.GOLD.darkened(0.55)
		var width := 4
		for player in index:
			if index[player] == i:
				border = COLORS[player]
				width = 7
				var words: String = TITLES[player] + ("  READY" if ready_players[player] else "")
				tags[i].add_child(UI.label(words, 22, COLORS[player]))
		cards[i].add_theme_stylebox_override("panel", UI.panel(UI.DARK, border, width))
