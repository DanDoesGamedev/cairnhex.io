# Draws a Board and plays a turn's events as one slide. Never changes the board.
class_name BoardView
extends Node2D

signal finished

const GAP := 0.97 # tiles are drawn slightly small, leaving a dark seam

var playing := false
var hex_size := 30.0
var pointy := true

var _board: Board
var _zone := Rect2()
var _views: Dictionary[int, HexView] = {}
var _world := Node2D.new() # moves with the camera in line_shift
var _tiles := Node2D.new()
var _lock := Node2D.new()
var _flash := Node2D.new()
var _hero: HeroView
var _tween: Tween


func _ready() -> void:
	_tiles.y_sort_enabled = true # lower rows cover the slabs of the rows behind
	_lock.draw.connect(_draw_outline.bind(_lock, "lock_ring", 1.6, 0.8))
	_flash.draw.connect(_draw_outline.bind(_flash, "blocked", 3.0, 1.0))
	_flash.modulate.a = 0.0
	_hero = HeroView.new(Data.art.rows[Data.tables.heroes.bladebound.art])
	add_child(_world)
	for n: Node2D in [_tiles, _lock, _flash, _hero]:
		_world.add_child(n)


func fit(zone: Rect2) -> void:
	_zone = zone
	if _board:
		show_board(_board)


# Rebuilds every view from the board and drops any animation in progress.
func show_board(board: Board) -> void:
	if _tween:
		_tween.kill()
	playing = false
	_board = board
	pointy = Data.tunables.hex_orientation == "pointy"
	var extent := Hex.board_extent(board.radius, pointy)
	hex_size = minf(_zone.size.x / extent.x, _zone.size.y / (extent.y + 0.2)) # 0.2: the slab at the bottom
	position = _zone.get_center()
	for child in _tiles.get_children():
		child.free()
	_views.clear()
	for h in board.cells:
		_add_view(board.cells[h].uid, board.cells[h].terrain).position = _px(h)
	_lock.visible = Data.tunables.movement_model == "slide_all"
	_lock.queue_redraw()
	_flash.queue_redraw()
	_flash.modulate.a = 0.0
	_hero.resize(hex_size)
	_hero.position = _px(board.hero_at)
	_world.position = _camera(board.hero_at)


func play(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	playing = true
	if events[0].type == "blocked":
		await _play_blocked(events[0])
	else:
		# A recentre is a second slide, after the step that caused it.
		var phase: Array[Dictionary] = []
		for e in events:
			if e.type == "recentre":
				await _play_slide(phase)
				phase = []
			else:
				phase.append(e)
		await _play_slide(phase)
	playing = false
	finished.emit()


# Board hex under a point on screen. May be off the board.
func hex_at(screen_pos: Vector2) -> Vector2i:
	return Hex.from_pixel(_world.get_global_transform_with_canvas().affine_inverse() * screen_pos, hex_size, pointy)


func hero_screen_pos() -> Vector2:
	return _world.get_global_transform_with_canvas() * _px(_board.hero_at)


# Dev check: "" when every view sits exactly where its cell is.
func desync() -> String:
	if _views.size() != _board.cells.size():
		return "%d views for %d cells" % [_views.size(), _board.cells.size()]
	for h in _board.cells:
		var v: HexView = _views.get(_board.cells[h].uid)
		if v == null or not v.position.is_equal_approx(_px(h)):
			return "hex %s is out of place" % h
	return "" if _hero.position.is_equal_approx(_px(_board.hero_at)) else "hero is out of place"


func _play_slide(events: Array[Dictionary]) -> void:
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var t: float = Data.tunables.shift_ms / 1000.0
	_tween.tween_interval(t)
	for e in events:
		match e.type:
			"move":
				_tween.tween_property(_views[e.uid], "position", _px(e.to), t)
			"spawn":
				var v := _add_view(e.uid, e.terrain)
				v.position = _px(e.at - e.offset)
				v.modulate.a = 0.0
				_tween.tween_property(v, "position", _px(e.at), t)
				_tween.tween_property(v, "modulate:a", 1.0, t)
			"despawn":
				var v := _views[e.uid]
				_views.erase(e.uid)
				_tween.tween_property(v, "position", _px(e.at + e.offset), t)
				_tween.tween_property(v, "modulate:a", 0.0, t)
				_tween.tween_callback(v.queue_free).set_delay(t)
			"hero_move":
				_tween.tween_property(_hero, "position", _px(e.to), t)
				_tween.tween_property(_world, "position", _camera(e.to), t)
	await _tween.finished


func _play_blocked(e: Dictionary) -> void:
	var home := _px(_board.hero_at)
	var lean: Vector2 = (_px(e.at) - home).normalized() * Data.tunables.blocked_nudge_px
	var t: float = Data.tunables.blocked_ms / 1000.0
	_flash.position = _px(e.at)
	_flash.visible = e.reason != "edge"
	_flash.modulate.a = 1.0
	_tween = create_tween()
	_tween.tween_property(_hero, "position", home + lean, t / 2.0)
	_tween.tween_property(_hero, "position", home, t / 2.0)
	_tween.parallel().tween_property(_flash, "modulate:a", 0.0, t * 2.0)
	await _tween.finished


func _add_view(uid: int, terrain: String) -> HexView:
	var v := HexView.new(uid, terrain, hex_size * GAP, pointy)
	_views[uid] = v
	_tiles.add_child(v)
	return v


func _px(h: Vector2i) -> Vector2:
	return Hex.to_pixel(h, hex_size, pointy)


func _camera(hero_at: Vector2i) -> Vector2:
	return -_px(hero_at) * Data.tunables.camera_follow


func _draw_outline(ci: Node2D, color: String, width: float, alpha: float) -> void:
	var b := TriBatch.new()
	b.polyline(Hex.corners(hex_size * 0.92, pointy), width, Color(Color(Data.art.palette[color]), alpha), true)
	b.draw(ci)
