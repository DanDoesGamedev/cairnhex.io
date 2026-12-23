# Turns swipes, taps and keys into one signal: direction_chosen(dir).
# Touch arrives as emulated mouse events, so phones and desktop share one path.
class_name DirInput
extends Node

signal direction_chosen(dir: int)
signal dev_toggled

# Letter keys as laid out on the keyboard: QWE over ASD mirrors the six hexes around the hero.
const LETTERS_6 := {
	true: { KEY_Q: Hex.Dir.NW, KEY_W: Hex.Dir.NE, KEY_E: Hex.Dir.E, KEY_A: Hex.Dir.W, KEY_S: Hex.Dir.SW, KEY_D: Hex.Dir.SE },
	false: { KEY_Q: Hex.Dir.W, KEY_W: Hex.Dir.NW, KEY_E: Hex.Dir.NE, KEY_A: Hex.Dir.SW, KEY_S: Hex.Dir.SE, KEY_D: Hex.Dir.E },
}
const ARROWS := { KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT }
const LETTERS_4 := { KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT }

var board: Board
var view: BoardView
var _start := Vector2.INF # where the current press began; INF = no press


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		_start = Vector2.INF # a second finger cancels the swipe
		if event.index == 2:
			dev_toggled.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start = event.position
		elif _start != Vector2.INF:
			_release(event.position)
			_start = Vector2.INF
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.physical_keycode)


func _release(at: Vector2) -> void:
	var t: Dictionary = Data.tunables
	var v := at - _start
	if v.length() >= t.swipe_min_px:
		_choose(Hex.dir_from_vector(v, int(t.directions), board.steps, view.pointy))
	elif v.length() <= t.tap_max_px:
		_tap(at)


func _tap(at: Vector2) -> void:
	var h := view.hex_at(at)
	if h == board.hero_at or not Hex.in_board(h, board.radius):
		return
	var beside := Hex.DIRS.find(h - board.hero_at)
	if beside >= 0:
		_choose(beside)
	else:
		_choose(Hex.dir_from_vector(at - view.hero_screen_pos(), int(Data.tunables.directions), board.steps, view.pointy))


func _key(key: int) -> void:
	if key == KEY_QUOTELEFT:
		dev_toggled.emit()
	elif ARROWS.has(key):
		choose_cardinal(ARROWS[key])
	elif int(Data.tunables.directions) == 4 and LETTERS_4.has(key):
		choose_cardinal(LETTERS_4[key])
	elif int(Data.tunables.directions) == 6 and LETTERS_6[view.pointy].has(key):
		_choose(LETTERS_6[view.pointy][key])


func choose_cardinal(c: Vector2i) -> void:
	_choose(Hex.dir_from_cardinal(c, board.steps, view.pointy))


func _choose(dir: int) -> void:
	direction_chosen.emit(dir)
