# One hex on screen, with whatever stands on it. Sliding only moves the node.
class_name HexView
extends Node2D

var token: TokenView
var selected := false:
	set(v):
		if v != selected:
			selected = v
			queue_redraw()
var modifier := "":
	set(v):
		modifier = v
		_stir.visible = v != ""
		set_process(v != "" and not _calm)
		queue_redraw()
static var _calm := UrlFlags.prefers_reduced_motion()
var _stir := Node2D.new() # what moves on a modifier
var _wait := 0.0
var _uid: int
var terrain: String
var _cracks: int
var _size: float
var _pointy: bool


func _init(uid: int, ground: String, cracks: int, size: float, pointy: bool) -> void:
	_uid = uid
	_size = size
	_pointy = pointy
	set_terrain(ground, cracks)
	_stir.draw.connect(func() -> void:
		if modifier != "":
			HexPainter.stir(_stir, _size, Data.art.rows[Data.tables.modifiers[modifier].art], Time.get_ticks_msec() / 1000.0, _uid))
	add_child(_stir)
	set_process(false)


# Slow movement doesn't need every frame.
func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.06
		_stir.queue_redraw()


func set_terrain(to: String, cracks: int) -> void:
	terrain = to
	_cracks = cracks
	queue_redraw()


func set_occupant(occupant: Dictionary) -> void:
	if token:
		token.queue_free()
		token = null
	if not occupant.is_empty():
		token = TokenView.new(occupant, _size)
		add_child(token)


# Hands the token over as this hex slides out from under it.
func release_token() -> TokenView:
	var old := token
	token = null
	return old


func adopt(t: TokenView) -> void:
	token = t
	t.reparent(self)


# Lets the old token fade while the hex is already free.
func drop_token(fade: float, to_size := 1.25) -> void:
	var old := token
	token = null
	var t := old.create_tween().set_parallel()
	t.tween_property(old, "modulate:a", 0.0, fade)
	t.tween_property(old, "scale", Vector2(to_size, to_size), fade)
	t.chain().tween_callback(old.queue_free)


func _draw() -> void:
	var row: Dictionary = Data.art.rows[Data.tables.terrain[terrain].art]
	HexPainter.draw_tile(self, _size, row, _uid, _pointy)
	if modifier != "":
		HexPainter.draw_modifier(self, _size, Data.art.rows[Data.tables.modifiers[modifier].art], _pointy)
	if _cracks > 0:
		HexPainter.draw_cracks(self, _size, row)
	if selected:
		var b := TriBatch.new()
		b.polyline(Hex.corners(_size * 0.88, _pointy), 2.5, Color(Data.art.palette.select), true)
		b.draw(self)
