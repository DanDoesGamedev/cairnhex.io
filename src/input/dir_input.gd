# Turns swipes, taps and keys into one signal: direction_chosen(dir).
# Touch arrives as emulated mouse events, so phones and desktop share one path: a tap or click moves,
# and holding still on anything inspects it. With a mouse, resting on a hex shows it and a right click keeps it.
class_name DirInput
extends Node

signal direction_chosen(dir: int)
signal inspected(at: Vector2, touch: bool) # a point over the board
signal hovered(uid: int) # the hex under a resting mouse, InfoPanel.HERO or NOTHING
signal preview_changed(dir: int) # -1: nothing to preview
signal dev_toggled
signal tapped_hero

# Letter keys as laid out on the keyboard: QWE over ASD mirrors the six hexes around the hero.
const LETTERS_6 := {
	true: { KEY_Q: Hex.Dir.NW, KEY_W: Hex.Dir.NE, KEY_E: Hex.Dir.E, KEY_A: Hex.Dir.W, KEY_S: Hex.Dir.SW, KEY_D: Hex.Dir.SE },
	false: { KEY_Q: Hex.Dir.W, KEY_W: Hex.Dir.NW, KEY_E: Hex.Dir.NE, KEY_A: Hex.Dir.SW, KEY_S: Hex.Dir.SE, KEY_D: Hex.Dir.E },
}
const ARROWS := { KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT }
const LETTERS_4 := { KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT }

var board: Board
var view: BoardView
var blocked := Callable() # true while something covers the board
var tips: Tips
var ring: HoldRing: # the long-press gauge
	set(v):
		ring = v
		ring.filled.connect(_on_held)
var _start := Vector2.INF # where the current press began; INF = no press
var _pressed_ms := 0
var _aim := -1 # direction the held swipe or the mouse points at
var _shown := -1
var _swiped := false # this press has gone past the swipe distance
var _double := false
var _on: Control # the display element this press started on
var _mouse := Vector2.INF # where a real mouse is; INF on touch, or once it leaves the window
var _hover := InfoPanel.NOTHING


func _process(_delta: float) -> void:
	var held := _start != Vector2.INF
	if not held:
		_look()
	if held and Time.get_ticks_msec() - _pressed_ms < Data.tunables.preview_ms:
		return # a quick swipe shouldn't flash a preview
	if _aim != _shown:
		_shown = _aim
		preview_changed.emit(_aim)


# Asked every frame, because a turn puts another hex under a mouse that hasn't moved.
func _look() -> void:
	if view == null or (blocked.is_valid() and blocked.call()):
		return
	var uid := InfoPanel.NOTHING
	if _mouse != Vector2.INF and _on == null and get_viewport().gui_get_hovered_control() == null:
		uid = view.uid_at(_mouse)
	if uid != _hover:
		_hover = uid
		hovered.emit(uid)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_MOUSE_EXIT and _start == Vector2.INF:
		_mouse = Vector2.INF
		_aim = -1


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position if event.device != InputEvent.DEVICE_ID_EMULATION else Vector2.INF
	if blocked.is_valid() and blocked.call():
		_drop()
		return
	if event is InputEventScreenTouch and event.pressed and event.index > 0:
		_drop() # a second finger cancels the swipe
		if event.index == 2:
			dev_toggled.emit()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_start = event.position
			_pressed_ms = Time.get_ticks_msec()
			_swiped = false
			_double = event.double_click
			_on = tips.at(event.position)
			tips.hide_tip()
			_begin_hold(event.position)
		elif _start != Vector2.INF:
			var from := _start
			_drop()
			_release(from, event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		_drop()
		_on = tips.at(event.position)
		tips.hide_tip()
		_inspect(event.position)
	elif event is InputEventMouseMotion:
		if _start == Vector2.INF:
			_on = tips.at(event.position)
			tips.show_for(_on)
		elif event.position.distance_to(_start) > Data.tunables.tap_max_px:
			ring.release()
		_aim = _point(event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event)


func _drop() -> void:
	_start = Vector2.INF
	_aim = -1
	ring.release()


# Only on something that can be inspected. The ring stays smaller than what it is on.
func _begin_hold(at: Vector2) -> void:
	if _on:
		if not _on.get_meta("tip").is_empty():
			var r := _on.get_global_rect()
			ring.begin(r.get_center(), clampf(minf(r.size.x, r.size.y) * 0.42, 9.0, 30.0))
	elif Hex.in_board(view.hex_at(at), board.radius):
		ring.begin(view.screen_pos(view.hex_at(at)), view.hex_size * 0.6)


func _on_held() -> void:
	var at := _start
	_drop()
	Input.vibrate_handheld(int(Data.tunables.haptic_ms))
	_inspect(at)


func _inspect(at: Vector2) -> void:
	if _on:
		tips.open(_on)
	else:
		inspected.emit(at, _mouse == Vector2.INF)


func _release(from: Vector2, at: Vector2) -> void:
	var t: Dictionary = Data.tunables
	var v := at - from
	if v.length() >= t.swipe_min_px:
		_choose(Hex.dir_from_vector(v, int(t.directions), board.steps, view.pointy))
	elif v.length() <= t.tap_max_px and not _swiped: # dragging back to the start cancels
		if _on:
			if _double:
				tips.open(_on)
			else:
				tips.show_for(_on)
		else:
			_tap(at)


# Where a held swipe or a hovering mouse points; -1 for nowhere.
func _point(at: Vector2) -> int:
	if _start == Vector2.INF:
		var h := view.hex_at(at)
		return _towards(at) if _on == null and h != board.hero_at and Hex.in_board(h, board.radius) else -1
	var v := at - _start
	if v.length() < Data.tunables.swipe_min_px:
		return -1
	_swiped = true
	return Hex.dir_from_vector(v, int(Data.tunables.directions), board.steps, view.pointy)


# A tap or click anywhere picks the direction it lies in from the hero, so it works however small the hexes are.
func _tap(at: Vector2) -> void:
	if view.hex_at(at) != board.hero_at:
		_choose(_towards(at))
	else:
		tapped_hero.emit()


func _towards(at: Vector2) -> int:
	return Hex.dir_from_vector(at - view.screen_pos(board.hero_at), int(Data.tunables.directions), board.steps, view.pointy)


func _key(event: InputEventKey) -> void:
	var key := event.physical_keycode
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
