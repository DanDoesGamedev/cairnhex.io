# The long-press gauge: an open ring that fills while you hold and drains twice as fast when you let
# go early. Once full it acts and is gone at once. Anything opened by a long press uses this, so holding always looks the same.
class_name HoldRing
extends Control

signal filled

var _at := Vector2.ZERO
var _radius := 20.0
var _progress := 0.0
var _held := false


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func begin(at: Vector2, radius: float) -> void:
	_at = at
	_radius = radius
	_progress = 0.0
	_held = true


func release() -> void:
	_held = false


func _process(delta: float) -> void:
	if not _held and _progress <= 0.0:
		return
	var step: float = delta * 1000.0 / maxf(1.0, Data.tunables.long_press_ms)
	_progress = clampf(_progress + (step if _held else -2.0 * step), 0.0, 1.0)
	queue_redraw()
	if _held and _progress >= 1.0:
		_held = false
		_progress = 0.0
		filled.emit()


func _draw() -> void:
	if _progress <= 0.0:
		return
	var pts := PackedVector2Array()
	var parts := maxi(2, int(40 * _progress))
	for i in parts + 1:
		pts.append(_at + Vector2.from_angle(-PI / 2.0 + TAU * _progress * i / parts) * _radius)
	var b := TriBatch.new()
	var alpha := lerpf(0.2, 0.95, _progress)
	b.polyline(pts, 6.0, Color(Color(Data.art.palette.bg), alpha * 0.6))
	b.polyline(pts, 3.0, Color(Color(Data.art.palette.select), alpha))
	b.draw(self)
