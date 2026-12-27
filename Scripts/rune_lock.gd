extends Node2D

# Last level: a lock you can only open by talking. Player 1 (future) sees the
# order of the symbols, player 2 (past) has the stones and presses them.

const UI := preload("res://Scripts/ui.gd")
const NAMES := ["SUN", "MOON", "STAR"]
const COLORS := [Color("ffd04a"), Color("9fc4ff"), Color("ff8ad0")]
const SPOTS := [720.0, 880.0, 1180.0]
const FLOOR_Y := 600.0

var players: Array = []
var order := [0, 1, 2]
var step := 0
var solved := false
var glow := [0.0, 0.0, 0.0]
var clue: Label
var help: Label

func _ready() -> void:
	order.shuffle()
	clue = add_text("The wall says:\n" + ",  ".join(order.map(func(i): return NAMES[i])), Vector2(0, 220), 28, UI.GOLD)
	help = add_text("Press the three stones\nin your friend's order (Enter).", Vector2(640, 220), 22, UI.CREAM)
	for i in 3:
		add_text(NAMES[i], Vector2(SPOTS[i] - 320, FLOOR_Y - 100), 18, COLORS[i])

func add_text(words: String, pos: Vector2, size: int, color: Color) -> Label:
	var label := UI.label(words, size, color)
	label.position = pos
	label.size.x = 640
	add_child(label)
	return label

func _process(delta: float) -> void:
	for i in 3:
		glow[i] = move_toward(glow[i], 0.0, delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if solved or not event.is_action_pressed("p2_grab"):
		return
	var player: CharacterBody2D = players[1]
	if not player.is_physics_processing():
		return
	for i in 3:
		if absf(player.position.x - SPOTS[i]) < 45.0:
			press(i)

func press(i: int) -> void:
	glow[i] = 0.5
	if order[step] != i:
		step = 0
		help.text = "Wrong order. The stones reset."
		return
	step += 1
	help.text = "%d / 3" % step
	if step == 3:
		solved = true
		clue.text = "The seal is open."
		help.text = "Now jump onto your plates together."

func _draw() -> void:
	for i in 3:
		var lit: bool = solved or glow[i] > 0.0 or order.find(i) < step
		var center := Vector2(SPOTS[i], FLOOR_Y - 30)
		draw_circle(center, 30.0, Color("4a4458"))
		draw_circle(center, 22.0, COLORS[i] if lit else COLORS[i].darkened(0.6))
