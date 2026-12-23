# An enemy or pickup standing on a hex. A child of its HexView, so it slides with it.
class_name TokenView
extends Node2D

var occupant: Dictionary
var warning := false: # will hit the hero the next time the board slides
	set(v):
		if v != warning:
			warning = v
			queue_redraw()
var _size: float
var _row: Dictionary
var _max_hp := 0


func _init(what: Dictionary, size: float) -> void:
	occupant = what.duplicate()
	_size = size
	var row: Dictionary = Data.tables["enemies" if what.kind == "enemy" else "pickups"][what.id]
	_row = Data.art.rows[row.art]
	_max_hp = int(row.hp)
	z_index = 1 # above every tile, so a lunge isn't covered by the row in front


func set_hp(hp: int) -> void:
	occupant.hp = hp
	queue_redraw()


func _draw() -> void:
	var enemy: bool = occupant.kind == "enemy"
	var angle := Hex.to_pixel(Hex.DIRS[occupant.get("dir", 0)], 1.0, Data.tunables.hex_orientation == "pointy").angle()
	TokenPainter.draw_ring(self, _size, _row)
	TokenPainter.draw_figure(self, _size, _row, angle)
	if not enemy and occupant.hp == _max_hp:
		return # items only show a bar once something has hit them
	var p: Dictionary = Data.art.palette
	var half := _size * 0.5
	var y := _size * 0.66
	var b := TriBatch.new()
	b.line(Vector2(-half - 1.5, y), Vector2(half + 1.5, y), 7, Color(p.bg))
	b.line(Vector2(-half, y), Vector2(half, y), 4, Color(p.hp_back))
	if occupant.hp > 0:
		b.line(Vector2(-half, y), Vector2(lerpf(-half, half, occupant.hp / float(_max_hp)), y), 4, Color(p.hp if enemy else p.heal).lightened(0.15))
	if warning:
		var c := Vector2(_size * 0.5, -_size * 0.5)
		b.ellipse(c, Vector2(9, 9), Color(p.bg), Color(p.bg), 20)
		b.ellipse(c, Vector2(7.5, 7.5), Color(p.blocked), Color(p.blocked), 20)
		b.line(c + Vector2(0, -4.6), c + Vector2(0, 1), 2.6, Color.WHITE)
		b.ellipse(c + Vector2(0, 3.8), Vector2(1.5, 1.5), Color.WHITE, Color.WHITE, 8)
	b.draw(self)
	Fx.text(self, Vector2(0, y - 2), str(occupant.hp), maxi(13, int(_size * 0.3)), Color(p.ui_text))
	if occupant.has("dir"):
		TokenPainter.draw_aim(self, _size, _row, angle)


func shard_colors() -> Array[Color]:
	return [Color(_row.palette.body), Color(_row.palette.light), Color(_row.palette.blade)]
