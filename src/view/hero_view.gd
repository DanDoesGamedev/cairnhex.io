# The hero token: a pulsing ring under a gently bobbing figure.
class_name HeroView
extends Node2D

var _row: Dictionary
var _size := 1.0
var _ring := Node2D.new()
var _figure := Node2D.new()


func _init(row: Dictionary) -> void:
	_row = row
	_ring.draw.connect(func() -> void: TokenPainter.draw_ring(_ring, _size, _row))
	_figure.draw.connect(func() -> void: TokenPainter.draw_hero(_figure, _size, _row))
	add_child(_ring)
	add_child(_figure)


func _ready() -> void:
	var bob := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	bob.tween_property(_figure, "position:y", -1.5, 1.0)
	bob.tween_property(_figure, "position:y", 0.0, 1.0)
	var pulse := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_ring, "modulate:a", 0.72, 1.0)
	pulse.tween_property(_ring, "modulate:a", 1.0, 1.0)


func resize(size: float) -> void:
	_size = size
	_ring.queue_redraw()
	_figure.queue_redraw()
