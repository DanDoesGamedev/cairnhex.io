# An enemy or pickup standing on a hex. A child of its HexView, so it slides with it.
class_name TokenView
extends Node2D

var occupant: Dictionary
var warning := false: # attacks next turn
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
	var enemy: bool = what.kind == "enemy"
	var row: Dictionary = Data.tables["enemies" if enemy else "pickups"][what.id]
	_row = Data.art.rows[row.art]
	if enemy:
		_max_hp = int(row.hp)
	z_index = 1 # above every tile, so a lunge isn't covered by the row in front


func set_hp(hp: int) -> void:
	occupant.hp = hp
	queue_redraw()


func _draw() -> void:
	TokenPainter.draw_ring(self, _size, _row)
	TokenPainter.draw_figure(self, _size, _row)
	if _max_hp == 0:
		return
	var p: Dictionary = Data.art.palette
	var half := _size * 0.5
	var y := _size * 0.66
	var b := TriBatch.new()
	b.line(Vector2(-half - 1.5, y), Vector2(half + 1.5, y), 7, Color(p.bg))
	b.line(Vector2(-half, y), Vector2(half, y), 4, Color(p.hp_back))
	if occupant.hp > 0:
		b.line(Vector2(-half, y), Vector2(lerpf(-half, half, occupant.hp / float(_max_hp)), y), 4, Color(p.hp).lightened(0.15))
	if warning:
		var top := -_size * 0.86
		b.poly(PackedVector2Array([Vector2(-3.4, top - 13), Vector2(3.4, top - 13), Vector2(1.6, top - 2), Vector2(-1.6, top - 2)]), Color(p.blocked))
		b.ellipse(Vector2(0, top + 2.4), Vector2(2.4, 2.4), Color(p.blocked), Color(p.blocked), 10)
	b.draw(self)
	Fx.text(self, Vector2(0, y - 2), str(occupant.hp), maxi(13, int(_size * 0.3)), Color(p.ui_text))
