# Collects shapes into one triangle list, so a whole tile or token is a single draw call.
# Edges get a thin transparent fringe, because 2D MSAA isn't available on the web renderer.
class_name TriBatch
extends RefCounted

const FEATHER := 0.6

var _points := PackedVector2Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func draw(ci: CanvasItem) -> void:
	if not _indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), _indices, _points, _colors)


# Convex polygon, optionally shading from `centre` in the middle to `color` at the corners.
func poly(pts: PackedVector2Array, color: Color, centre := color) -> void:
	var mid := Vector2.ZERO
	for p in pts:
		mid += p
	mid /= pts.size()
	var hub := _add(mid, centre)
	var rim := _fringe(pts, color)
	for i in pts.size():
		_tri(hub, rim + i * 2, rim + (i + 1) % pts.size() * 2)


# Any simple polygon (may be concave), one flat colour.
func shape(pts: PackedVector2Array, color: Color) -> void:
	var rim := _fringe(pts, color)
	for i in Geometry2D.triangulate_polygon(pts):
		_indices.append(rim + i * 2)


func ellipse(c: Vector2, r: Vector2, color: Color, centre := color, sides := 16) -> void:
	var pts := PackedVector2Array()
	for i in sides:
		pts.append(c + Vector2.from_angle(TAU * i / sides) * r)
	poly(pts, color, centre)


func line(a: Vector2, b: Vector2, width: float, color: Color) -> void:
	var n := (b - a).normalized().orthogonal() * width / 2.0
	poly(PackedVector2Array([a + n, b + n, b - n, a - n]), color)


func polyline(pts: PackedVector2Array, width: float, color: Color, closed := false) -> void:
	for i in pts.size() if closed else pts.size() - 1:
		line(pts[i], pts[(i + 1) % pts.size()], width, color)


# Elliptical band that is solid `color` at radius r and fades out over `spread` on each side.
func glow_ring(c: Vector2, r: Vector2, spread: float, color: Color, sides := 40) -> void:
	var clear := Color(color, 0.0)
	var first := _points.size()
	for i in sides:
		var d := Vector2.from_angle(TAU * i / sides)
		_add(c + d * (r - Vector2.ONE * spread), clear)
		_add(c + d * r, color)
		_add(c + d * (r + Vector2.ONE * spread), clear)
	for i in sides:
		var a := first + i * 3
		var b := first + (i + 1) % sides * 3
		_quad(a, a + 1, b, b + 1)
		_quad(a + 1, a + 2, b + 1, b + 2)


# Adds each corner twice, just inside (solid) and just outside (clear), and joins the fringe.
func _fringe(pts: PackedVector2Array, color: Color) -> int:
	var n := pts.size()
	var side := -1.0 if Geometry2D.is_polygon_clockwise(pts) else 1.0
	var clear := Color(color, 0.0)
	var first := _points.size()
	for i in n:
		var before := (pts[i] - pts[i - 1]).normalized().orthogonal()
		var after := (pts[(i + 1) % n] - pts[i]).normalized().orthogonal()
		var out := (before + after).normalized() * side * FEATHER
		_add(pts[i] - out, color)
		_add(pts[i] + out, clear)
	for i in n:
		var a := first + i * 2
		var b := first + (i + 1) % n * 2
		_quad(a, a + 1, b, b + 1)
	return first


func _add(p: Vector2, c: Color) -> int:
	_points.append(p)
	_colors.append(c)
	return _points.size() - 1


func _tri(a: int, b: int, c: int) -> void:
	_indices.append(a)
	_indices.append(b)
	_indices.append(c)


func _quad(a: int, b: int, c: int, d: int) -> void:
	_tri(a, b, c)
	_tri(b, d, c)
