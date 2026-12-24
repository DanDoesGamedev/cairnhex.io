# Axial hex coordinates: Vector2i(q, r). The only file that does hex maths.
class_name Hex
extends RefCounted

# Names are for pointy-top hexes. Flat-top boards reuse the same six offsets, rotated 30 degrees.
enum Dir { E, NE, NW, W, SW, SE }
const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]


static func neighbor(h: Vector2i, dir: int) -> Vector2i:
	return h + DIRS[dir]


static func opposite(dir: int) -> int:
	return (dir + 3) % 6


static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	@warning_ignore("integer_division")
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2


static func in_board(h: Vector2i, radius: int) -> bool:
	return distance(h, Vector2i.ZERO) <= radius


# In order around the edge, so neighbours in the list touch on the board.
static func ring(radius: int) -> Array[Vector2i]:
	if radius == 0:
		return [Vector2i.ZERO]
	var out: Array[Vector2i] = []
	var h := DIRS[Dir.SW] * radius
	for dir in 6:
		for i in radius:
			out.append(h)
			h = neighbor(h, dir)
	return out


static func all_in_radius(radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for q in range(-radius, radius + 1):
		for r in range(maxi(-radius, -q - radius), mini(radius, -q + radius) + 1):
			out.append(Vector2i(q, r))
	return out


# Every board hex on the axis through `from` along `dir`, ordered back to front.
static func line(from: Vector2i, dir: int, radius: int) -> Array[Vector2i]:
	var h := from
	while in_board(neighbor(h, opposite(dir)), radius):
		h = neighbor(h, opposite(dir))
	var out: Array[Vector2i] = []
	while in_board(h, radius):
		out.append(h)
		h = neighbor(h, dir)
	return out


static func to_pixel(h: Vector2i, size: float, pointy := true) -> Vector2:
	if pointy:
		return size * Vector2(sqrt(3.0) * (h.x + h.y / 2.0), 1.5 * h.y)
	return size * Vector2(1.5 * h.x, sqrt(3.0) * (h.y + h.x / 2.0))


static func from_pixel(p: Vector2, size: float, pointy := true) -> Vector2i:
	var v := p / size
	var q: float
	var r: float
	if pointy:
		r = v.y / 1.5
		q = v.x / sqrt(3.0) - r / 2.0
	else:
		q = v.x / 1.5
		r = v.y / sqrt(3.0) - q / 2.0
	# Cube rounding: fix the axis with the largest rounding error.
	var s := -q - r
	var rq := roundf(q)
	var rr := roundf(r)
	var rs := roundf(s)
	if absf(rq - q) > absf(rr - r) and absf(rq - q) > absf(rs - s):
		rq = -rr - rs
	elif absf(rr - r) > absf(rs - s):
		rr = -rq - rs
	return Vector2i(int(rq), int(rr))


static func corners(size: float, pointy := true) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		pts.append(Vector2.from_angle(deg_to_rad(60.0 * i - (30.0 if pointy else 0.0))) * size)
	return pts


# Width of one hex across, for a given size (centre to corner).
static func hex_width(size: float, pointy := true) -> float:
	return size * (sqrt(3.0) if pointy else 2.0)


# Pixel extent of a whole board when size = 1.
static func board_extent(radius: int, pointy := true) -> Vector2:
	var across := sqrt(3.0) * (2 * radius + 1)
	var along := 3.0 * radius + 2.0
	return Vector2(across, along) if pointy else Vector2(along, across)


# The direction whose on-screen angle is closest to v (screen space, y down).
static func nearest_dir(v: Vector2, pointy := true) -> int:
	var best := 0
	var best_dot := -INF
	for d in 6:
		var dot := v.normalized().dot(to_pixel(DIRS[d], 1.0, pointy).normalized())
		if dot > best_dot:
			best_dot = dot
			best = d
	return best


# 4-direction input: a screen direction (right/up/left/down) becomes a hex direction.
# The axis without a straight hex neighbour zig-zags by the parity of `steps` (the net
# directions taken so far), so going up then down returns to the same hex.
static func dir_from_cardinal(cardinal: Vector2i, steps: Vector2i, pointy := true) -> int:
	if pointy:
		var odd := posmod(steps.y, 2) == 1
		match cardinal:
			Vector2i.RIGHT: return Dir.E
			Vector2i.LEFT: return Dir.W
			Vector2i.UP: return Dir.NW if odd else Dir.NE
			_: return Dir.SW if odd else Dir.SE
	var odd_col := posmod(steps.x, 2) == 1
	match cardinal:
		Vector2i.UP: return Dir.NW
		Vector2i.DOWN: return Dir.SE
		Vector2i.RIGHT: return Dir.NE if odd_col else Dir.E
		_: return Dir.W if odd_col else Dir.SW


static func dir_from_vector(v: Vector2, directions: int, steps: Vector2i, pointy := true) -> int:
	if directions == 6:
		return nearest_dir(v, pointy)
	var cardinal := Vector2i(int(signf(v.x)), 0) if absf(v.x) >= absf(v.y) else Vector2i(0, int(signf(v.y)))
	return dir_from_cardinal(cardinal, steps, pointy)


# The outer edges of a group of hexes, as pairs of points: every side not shared by two of them.
static func outline(cells: Array[Vector2i], size: float, pointy := true) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var ring := corners(size, pointy)
	for h in cells:
		var at := to_pixel(h, size, pointy)
		for dir in 6:
			if not neighbor(h, dir) in cells:
				out.append(PackedVector2Array([at + ring[(6 - dir) % 6], at + ring[(7 - dir) % 6]]))
	return out
