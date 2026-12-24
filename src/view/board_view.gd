# Draws a Board and plays a turn's events in order. Never changes the board.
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
var _marks := Node2D.new()
var _preview: Array[Dictionary] = []
var _danger := Node2D.new() # hatching on hexes a ranged enemy is about to fire along
var _lines := {} # those hexes
var _selected := -1 # uid of the hex the info panel is on
var _sfx := Sfx.new()
var _calm := UrlFlags.prefers_reduced_motion()


func _ready() -> void:
	_tiles.y_sort_enabled = true # lower rows cover the slabs of the rows behind
	_lock.draw.connect(_draw_outline.bind(_lock, "lock_ring", 1.6, 0.8))
	_flash.draw.connect(_draw_outline.bind(_flash, "blocked", 3.0, 1.0))
	_flash.modulate.a = 0.0
	_hero = HeroView.new(Data.art.rows[Data.tables.heroes.bladebound.art])
	_hero.z_index = 1
	_marks.z_index = 2
	_danger.draw.connect(_draw_danger)
	_marks.draw.connect(_draw_marks)
	add_child(_world)
	add_child(_sfx)
	for n: Node2D in [_tiles, _danger, _lock, _flash, _hero, _marks]:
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
	scale = Vector2.ONE
	clear_preview()
	pointy = Data.tunables.hex_orientation == "pointy"
	var extent := Hex.board_extent(board.radius, pointy)
	hex_size = minf(_zone.size.x / extent.x, _zone.size.y / (extent.y + 0.2)) # 0.2: the slab at the bottom
	position = _zone.get_center()
	for child in _tiles.get_children():
		child.free()
	_views.clear()
	for h in board.cells:
		var c := board.cells[h]
		_add_view(c.uid, c.terrain, c.cracks, c.occupant).position = _px(h)
	_lock.visible = Data.tunables.movement_model == "slide_all"
	_lock.queue_redraw()
	_flash.queue_redraw()
	_flash.modulate.a = 0.0
	_hero.resize(hex_size)
	_hero.position = _px(board.hero_at)
	_hero.armour = board.hero.armour
	_hero.modulate = Color.WHITE if board.hero.hp > 0 else Color.TRANSPARENT
	_mark_attackers()
	_world.position = _camera(board.hero_at)


func play(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	playing = true
	clear_preview()
	_danger.hide()
	var slide: Array[Dictionary] = [] # played together
	var volley: Array[Array] = [] # shots in a row fly together; each with what it did to its target
	for i in events.size():
		var e := events[i]
		if e.type in ["move", "spawn", "despawn", "hero_move", "stay"]:
			slide.append(e)
			continue
		if e.type == "shot":
			volley.append([e])
			continue
		if e.type in ["hurt", "shatter"] or (e.type == "kill" and e.by == "shot"):
			volley[-1].append(e)
			continue
		if e.type == "shift":
			continue
		# Anything else waits for what came before it. A recentre is a second slide.
		await _play_slide(slide)
		await _play_volley(volley)
		slide = []
		volley = []
		match e.type:
			"blocked", "crack":
				await _play_nudge(e)
			"bump", "enemy_attack":
				await _play_blows(e)
			"crumble":
				_play_crumble(e)
			"pickup":
				_play_pickup(e)
			"condition":
				var row: Dictionary = Data.tables.conditions[e.condition]
				_say(_hero.position + Vector2(0, -hex_size * 1.1), row.name, "heal" if row.good else "threat")
			"regen":
				if e.uid >= 0:
					_views[e.uid].token.set_health(e)
				_say((_hero if e.uid < 0 else _views[e.uid]).position, "+%d" % e.amount, "heal")
			"round":
				if e.rose:
					_say(Vector2(0, -hex_size), "%s %d" % [Data.tables.strings.threat, e.threat], "threat")
			"grow": # always last: the rest of the events are the new ring
				await _play_grow(events.slice(i + 1))
				break
	await _play_slide(slide)
	await _play_volley(volley)
	if _board.hero.hp <= 0:
		_tween = create_tween()
		_tween.tween_property(_hero, "modulate:a", 0.0, 0.4)
		await _tween.finished
	_mark_attackers()
	playing = false
	finished.emit()


# Shows what a turn would do: hexes that slide, damage both ways and who attacks after.
func show_preview(events: Array[Dictionary]) -> void:
	_preview = events
	_marks.queue_redraw()


func clear_preview() -> void:
	show_preview([])


# Board hex under a point on screen. May be off the board.
func hex_at(screen_pos: Vector2) -> Vector2i:
	return Hex.from_pixel(_world.get_global_transform_with_canvas().affine_inverse() * screen_pos, hex_size, pointy)


func screen_pos(h: Vector2i) -> Vector2:
	return _world.get_global_transform_with_canvas() * _px(h)


# What the info panel calls the hex under a point: its uid, the hero, or nothing off the board.
func uid_at(point: Vector2) -> int:
	var h := hex_at(point)
	if h == _board.hero_at:
		return InfoPanel.HERO
	return _board.cells[h].uid if _board.cells.has(h) else InfoPanel.NOTHING


func select(uid: int) -> void:
	_selected = uid
	_danger.queue_redraw()
	for id in _views:
		_views[id].selected = id == uid


# Dev check: "" when every view sits exactly where its cell is.
func desync() -> String:
	if _views.size() != _board.cells.size():
		return "%d views for %d cells" % [_views.size(), _board.cells.size()]
	for h in _board.cells:
		var v: HexView = _views.get(_board.cells[h].uid)
		if v == null or not v.position.is_equal_approx(_px(h)):
			return "hex %s is out of place" % h
		var shown: Dictionary = v.token.occupant if v.token else {}
		var real := _board.cells[h].occupant
		if ["id", "hp", "armour", "dir"].any(func(k: String) -> bool: return shown.get(k) != real.get(k)):
			return "hex %s shows the wrong token" % h
	return "" if _hero.position.is_equal_approx(_px(_board.hero_at)) else "hero is out of place"


func _play_slide(events: Array[Dictionary]) -> void:
	if events.is_empty():
		return
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var t: float = Data.tunables.shift_ms / 1000.0
	_tween.tween_interval(t)
	_hand_over(events, t)
	for e in events:
		match e.type:
			"move":
				_tween.tween_property(_views[e.uid], "position", _px(e.to), t)
			"spawn":
				var v := _add_view(e.uid, e.terrain, 0, e.occupant)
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


# Whoever stands ahead of the hero stays put while its hex slides away and the next one arrives.
func _hand_over(events: Array[Dictionary], t: float) -> void:
	var held := {}
	for e in events:
		if e.type == "stay":
			held[e.to_uid] = _views[e.uid].release_token()
	for uid: int in held:
		_views[uid].adopt(held[uid])
		_tween.tween_property(held[uid], "position", Vector2.ZERO, t)


# The hero leans at something that doesn't give way (yet).
func _play_nudge(e: Dictionary) -> void:
	_flash.position = _px(e.at)
	_flash.visible = e.get("reason") != "edge"
	_flash.modulate.a = 1.0
	if e.type == "crack":
		var row: Dictionary = Data.tables.terrain[e.terrain]
		_views[e.uid].set_terrain(row.becomes if e.cleared else e.terrain, 0 if e.cleared else 1)
		if e.cleared:
			_burst_stone(_px(e.at))
		else:
			Fx.sparks(_world, _px(e.at), Color(Data.art.rows[row.art].palette.detail))
	create_tween().tween_property(_flash, "modulate:a", 0.0, Data.tunables.blocked_ms / 500.0)
	await _lunge(_hero, _px(_board.hero_at), _px(e.at), Callable())


func _play_crumble(e: Dictionary) -> void:
	_views[e.uid].set_terrain(e.terrain, 0)
	_burst_stone(_px(e.at))


func _burst_stone(at: Vector2) -> void:
	var stone: Dictionary = Data.art.rows[Data.tables.terrain.mountain.art].palette
	Fx.shatter(_world, at, hex_size, [Color(stone.detail), Color(stone.detail2), Color(stone.cap)])
	_sfx.play()


# A bump or an enemy's attack: each blow in turn, from whichever side it came.
func _play_blows(e: Dictionary) -> void:
	var token := _views[e.uid].token
	var at := _px(e.at)
	for blow: Dictionary in e.swings:
		if blow.by == "hero":
			await _lunge(_hero, _hero.position, at, func() -> void:
				if blow.miss:
					_say(at, Data.tables.strings.info.miss, "ui_muted")
					return
				token.set_health(blow)
				Fx.flash(token)
				Fx.sparks(_world, at, Color(Data.art.palette.spark))
				_show_damage(at, blow, "ui_text")
				if blow.hp == 0:
					_views[e.uid].drop_token(0.25))
		else:
			await _lunge(token, Vector2.ZERO, _hero.position - at, _hero_hit.bind(blow))


# A short word or number that floats up from a hex.
func _say(at: Vector2, words: String, color: String) -> void:
	Fx.number(_world, at + Vector2(0, -hex_size * 0.5), words, Color(Data.art.palette[color]))


# Moves `n` a little towards `to` and back, calling `on_hit` at the far end.
func _lunge(n: Node2D, home: Vector2, to: Vector2, on_hit: Callable) -> void:
	var t: float = Data.tunables.blocked_ms / 2000.0
	_tween = create_tween()
	_tween.tween_property(n, "position", home + (to - home).normalized() * Data.tunables.blocked_nudge_px, t)
	if on_hit.is_valid():
		_tween.tween_callback(on_hit)
	_tween.tween_property(n, "position", home, t)
	await _tween.finished


# Damage to armour and to health float up apart, in their own colours. Losing the last of the armour
# breaks it off in shards.
func _show_damage(at: Vector2, e: Dictionary, color: String) -> void:
	var soaked: int = e.get("soaked", 0)
	if e.dealt > soaked:
		_say(at, "-%d" % (e.dealt - soaked), color)
	if soaked > 0:
		_say(at + Vector2(hex_size * 0.55, hex_size * 0.25), "-%d" % soaked, "armour")
		if e.armour == 0:
			var steel := Color(Data.art.palette.armour)
			Fx.shatter(_world, at, hex_size * 0.8, [steel, steel.lightened(0.4), steel.darkened(0.4)])
			_sfx.play()
		else:
			Fx.sparks(_world, at, Color(Data.art.palette.armour))


# `e` is a blow or a shot. 0 dealt is a miss: a hit always deals at least 1.
func _hero_hit(e: Dictionary) -> void:
	if e.dealt == 0:
		_say(_hero.position, Data.tables.strings.info.miss, "ui_muted")
		return
	Fx.flash(_hero)
	_hero.armour = e.armour
	_show_damage(_hero.position, e, "threat")
	if _calm:
		return
	var home := _zone.get_center()
	var shake := create_tween()
	for i in 4:
		shake.tween_property(self, "position", home + Vector2.from_angle(i * 2.4) * Data.tunables.shake_px, 0.025)
	shake.tween_property(self, "position", home, 0.025)


func _play_pickup(e: Dictionary) -> void:
	_views[e.uid].drop_token(0.3)
	if e.op == "armour":
		_hero.armour += e.amount
	_say(_px(e.at), "+%d" % e.amount, {"heal": "heal", "armour": "armour"}.get(e.op, "ui_gold"))


# Every shooter fires at once. A shot that hits nothing flies off the board.
func _play_volley(volley: Array[Array]) -> void:
	if volley.is_empty():
		return
	_tween = create_tween().set_parallel()
	for shot in volley:
		var e: Dictionary = shot[0]
		_views[e.uid].token.turn_to(e.dir)
		var from := _px(e.at)
		var to := _px(e.to)
		if e.hit == "":
			to += _px(Hex.DIRS[e.dir]) * 0.6
		var t: float = maxf(1.0, from.distance_to(to) / (hex_size * 1.73)) * Data.tunables.shot_ms_per_hex / 1000.0
		var ball := Node2D.new()
		ball.position = from
		ball.z_index = 3
		ball.draw.connect(_draw_ball.bind(ball))
		_world.add_child(ball)
		_tween.tween_property(ball, "position", to, t)
		if e.hit == "":
			_tween.tween_property(ball, "modulate:a", 0.0, t * 0.3).set_delay(t * 0.7)
		_tween.tween_callback(_land_shot.bind(shot, ball)).set_delay(t)
	await _tween.finished


func _land_shot(shot: Array, ball: Node2D) -> void:
	ball.queue_free()
	var e: Dictionary = shot[0]
	if e.hit == "":
		return
	Fx.sparks(_world, _px(e.to), Color(Data.art.palette.spark))
	if e.hit == "hero":
		_hero_hit(e)
	elif e.miss:
		_say(_px(e.to), Data.tables.strings.info.miss, "ui_muted")
	for after: Dictionary in shot.slice(1):
		var v := _views[after.uid]
		match after.type:
			"hurt":
				v.token.set_health(after)
				Fx.flash(v.token)
				_say(_px(after.at), "-%d" % after.dealt, "ui_text")
			"kill":
				v.drop_token(0.25)
			"shatter":
				Fx.shatter(_world, _px(after.at), hex_size, v.token.shard_colors())
				_sfx.play()
				v.set_occupant({})


func _draw_ball(ball: Node2D) -> void:
	var p: Dictionary = Data.art.palette
	var b := TriBatch.new()
	var r := hex_size * 0.16
	b.glow_ring(Vector2.ZERO, Vector2(r, r), r, Color(Color(p.blocked), 0.8), 16)
	b.ellipse(Vector2.ZERO, Vector2(r, r), Color(p.spark), Color.WHITE, 14)
	b.draw(ball)


# Zooms out, then deals the new ring in around the edge, each hex flipping up like a card.
func _play_grow(ring: Array[Dictionary]) -> void:
	var before := hex_size
	show_board(_board)
	playing = true
	var cfg: Dictionary = Data.tunables
	var zoom: float = cfg.grow_zoom_ms / 1000.0
	scale = Vector2.ONE * before / hex_size
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", Vector2.ONE, zoom)
	for i in ring.size():
		var v := _views[ring[i].uid]
		v.modulate.a = 0.0
		_tween.tween_method(_flip.bind(v, _px(ring[i].at)), 0.0, 1.0, cfg.grow_flip_ms / 1000.0).set_delay(zoom * 0.6 + i * cfg.grow_step_ms / 1000.0)
	await _tween.finished


# open 0 to 1: edge-on and clear to flat and solid, hinged on the side facing the board.
func _flip(open: float, v: HexView, home: Vector2) -> void:
	if open >= 1.0:
		v.transform = Transform2D(0.0, home)
		v.modulate.a = 1.0
		return
	var out := home.angle()
	var fold := Transform2D(out, Vector2.ZERO) * Transform2D(0.0, Vector2(maxf(open, 0.02), 1.0), 0.0, Vector2.ZERO) * Transform2D(-out, Vector2.ZERO)
	fold.origin = home - home.normalized() * (1.0 - open) * hex_size * 0.87
	v.transform = fold
	v.modulate.a = open * 0.75


# Warns about every enemy that will hit the hero if nothing changes: "!" on the enemy, and hatching
# along the line of a shot.
func _mark_attackers() -> void:
	var ctx := {"data": Data.tables}
	_lines.clear()
	var pace := Stats.value(_board.hero, "speed", Data.tables)
	for h in _board.cells:
		var cell := _board.cells[h]
		if not cell.has_enemy():
			continue
		var plan := Turn.intent(_board, h, ctx)
		var early := Stats.value(cell.occupant, "speed", Data.tables) > pace
		_views[cell.uid].token.warning = "" if plan.is_empty() else "now" if early else "soon"
		if plan.get("kind") == "ranged":
			for i in range(1, Hex.distance(h, plan.to) + 1):
				_lines[h + Hex.DIRS[plan.dir] * i] = true
	_danger.show()
	_danger.queue_redraw()


func _draw_danger() -> void:
	var b := TriBatch.new()
	var color := Color(Data.art.palette.blocked)
	var edge := Hex.corners(hex_size * 0.86, pointy)
	for h in _selected_reach():
		b.polyline(Transform2D(0.0, _px(h)) * edge, 2.5, Color(Color(Data.art.palette.spark), 0.75), true)
	for h: Vector2i in _lines:
		var at := _px(h)
		b.polyline(Transform2D(0.0, at) * edge, 1.5, Color(color, 0.8), true)
		for i in range(-3, 4):
			var stripe := PackedVector2Array([Vector2(i * 0.42 - 1.0, 1.0) * hex_size, Vector2(i * 0.42 + 1.0, -1.0) * hex_size])
			for part in Geometry2D.intersect_polyline_with_polygon(stripe, edge):
				b.line(at + part[0], at + part[-1], maxf(2.0, hex_size * 0.09), Color(color, 0.5))
	b.draw(_danger)


# Hexes the selected shooter can fire into.
func _selected_reach() -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for h in _board.cells:
		var foe := _board.cells[h].occupant
		if _board.cells[h].uid != _selected or foe.get("kind") != "enemy":
			continue
		var reach := Stats.trait_value(foe, "ranged", Data.tables)
		if reach > 0:
			for dir: int in range(6) if Stats.trait_value(foe, "aggressive", Data.tables) > 0 else [foe.dir]:
				var end := Turn.shot_end(_board, h, dir, reach, {"data": Data.tables})
				for i in range(1, Hex.distance(h, end) + 1):
					out.append(h + Hex.DIRS[dir] * i)
	return out


func _add_view(uid: int, terrain: String, cracks: int, occupant: Dictionary) -> HexView:
	var v := HexView.new(uid, terrain, cracks, hex_size * GAP, pointy)
	v.set_occupant(occupant)
	v.selected = uid == _selected
	_views[uid] = v
	_tiles.add_child(v)
	return v


func _draw_marks() -> void:
	if _preview.is_empty():
		return
	var p: Dictionary = Data.art.palette
	var gold := Color(p.ui_gold)
	var b := TriBatch.new()
	var chips := {} # position -> [text, colour]
	var hurt := 0
	var healed := 0
	for e in _preview:
		if e.type == "grow":
			break
		match e.type:
			"move":
				_mark(b, _px(e.from), gold, 0.55)
			"bump", "crack", "pickup":
				_mark(b, _px(e.at), gold, 1.0)
				if e.has("dealt"):
					var odds: int = e.swings[0].chance if not e.swings.is_empty() else 100
					chips[_px(e.at)] = ["-%d" % e.dealt + (" (%d%%)" % odds if odds < 100 else ""), Color(p.ui_text)]
					hurt += e.taken
				elif e.type == "pickup" and e.op == "heal":
					healed += e.amount
			"blocked":
				if e.reason != "edge":
					_mark(b, _px(e.at), Color(p.blocked), 1.0)
			"hero_move":
				_mark(b, _px(e.to), gold, 1.0)
			"enemy_attack":
				_mark(b, _views[e.uid].position, Color(p.blocked), 1.0)
				hurt += e.dealt
			"shot":
				b.line(_px(e.at), _px(e.to), 3, Color(Color(p.blocked), 0.85 if e.hit == "hero" else 0.4))
				if e.hit == "hero":
					hurt += e.dealt
				elif e.dealt > 0:
					chips[_px(e.to)] = ["-%d" % e.dealt, Color(p.ui_text)]
	b.draw(_marks)
	for at: Vector2 in chips:
		Fx.text(_marks, at + Vector2(hex_size * 0.55, -hex_size * 0.3), chips[at][0], 20, chips[at][1])
	var words: PackedStringArray = []
	if healed > 0:
		words.append("+%d" % healed)
	if hurt > 0:
		words.append("-%d" % hurt)
	Fx.text(_marks, _hero.position + Vector2(0, -hex_size * 0.8), " ".join(words), 20, Color(p.threat if hurt > 0 else p.heal))


func _mark(b: TriBatch, at: Vector2, color: Color, alpha: float) -> void:
	b.polyline(Transform2D(0.0, at) * Hex.corners(hex_size * 0.9, pointy), 2.5, Color(color, alpha), true)


func _px(h: Vector2i) -> Vector2:
	return Hex.to_pixel(h, hex_size, pointy)


func _camera(hero_at: Vector2i) -> Vector2:
	return -_px(hero_at) * Data.tunables.camera_follow


func _draw_outline(ci: Node2D, color: String, width: float, alpha: float) -> void:
	var b := TriBatch.new()
	b.polyline(Hex.corners(hex_size * 0.92, pointy), width, Color(Color(Data.art.palette[color]), alpha), true)
	b.draw(ci)
