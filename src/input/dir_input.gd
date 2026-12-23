# Turns swipes, taps and keys into one signal: direction_chosen(dir).
# Touch arrives as emulated mouse events, so phones and desktop share one path.
class_name DirInput
extends Node

signal direction_chosen(dir: int)
signal hold_chosen(dir: int) # -1: hit the weakest
signal preview_changed(dir: int) # -1: nothing to preview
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
var _pressed_ms := 0
var _aim := -1 # direction the held swipe or the mouse points at
var _shown := -1
var _strike := false # Shift + a direction strikes without moving
var _swiped := false # this press has gone past the swipe distance


func _process(_delta: float) -> void:
	var held := _start != Vector2.INF
	if held and Time.get_ticks_msec() - _pressed_ms < Data.tunables.preview_ms:
		return # a quick swipe shouldn't flash a preview
	if _aim != _shown:
		_shown = _aim
		preview_changed.emit(_aim)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		_start = Vector2.INF # a second finger cancels the swipe
		_aim = -1
		if event.index == 2:
			dev_toggled.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start = event.position
			_pressed_ms = Time.get_ticks_msec()
			_swiped = false
		elif _start != Vector2.INF:
			_release(event.position)
			_start = Vector2.INF
			_aim = -1
	elif event is InputEventMouseMotion:
		_aim = _point(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event)


func _release(at: Vector2) -> void:
	var t: Dictionary = Data.tunables
	var v := at - _start
	if v.length() >= t.swipe_min_px:
		_choose(Hex.dir_from_vector(v, int(t.directions), board.steps, view.pointy))
	elif v.length() <= t.tap_max_px and not _swiped: # dragging back to the start cancels
		_tap(at)


# Where a held swipe or a hovering mouse points; -1 for nowhere.
func _point(at: Vector2) -> int:
	if _start == Vector2.INF:
		return Hex.DIRS.find(view.hex_at(at) - board.hero_at)
	var v := at - _start
	if v.length() < Data.tunables.swipe_min_px:
		return -1
	_swiped = true
	return Hex.dir_from_vector(v, int(Data.tunables.directions), board.steps, view.pointy)


func _tap(at: Vector2) -> void:
	var h := view.hex_at(at)
	if h == board.hero_at or not Hex.in_board(h, board.radius):
		return
	var beside := Hex.DIRS.find(h - board.hero_at)
	if beside >= 0:
		_choose(beside)
	else:
		_choose(Hex.dir_from_vector(at - view.hero_screen_pos(), int(Data.tunables.directions), board.steps, view.pointy))


func _key(event: InputEventKey) -> void:
	var key := event.physical_keycode
	_strike = event.shift_pressed
	if key == KEY_QUOTELEFT:
		dev_toggled.emit()
	elif key == KEY_SPACE:
		hold_chosen.emit(-1)
	elif ARROWS.has(key):
		choose_cardinal(ARROWS[key])
	elif int(Data.tunables.directions) == 4 and LETTERS_4.has(key):
		choose_cardinal(LETTERS_4[key])
	elif int(Data.tunables.directions) == 6 and LETTERS_6[view.pointy].has(key):
		_choose(LETTERS_6[view.pointy][key])


func choose_cardinal(c: Vector2i) -> void:
	_choose(Hex.dir_from_cardinal(c, board.steps, view.pointy))


func _choose(dir: int) -> void:
	if _strike:
		hold_chosen.emit(dir)
	else:
		direction_chosen.emit(dir)
	_strike = false
