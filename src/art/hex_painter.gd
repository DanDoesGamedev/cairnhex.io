# Draws a terrain hex from its art.json row. Shapes live here; every colour comes from the row.
class_name HexPainter
extends RefCounted

const VARIANTS := 8 # different doodle layouts per terrain; picked by cell uid, so a hex keeps its look
const FACE := 0.86

static var _cache := {}
static var _cache_key := []


static func draw_tile(ci: CanvasItem, size: float, row: Dictionary, uid: int, pointy: bool) -> void:
	if _cache_key != [size, pointy]:
		_cache.clear()
		_cache_key = [size, pointy]
	var key: Array = [row.id, uid % VARIANTS]
	if not _cache.has(key):
		_cache[key] = _build(size, row, uid % VARIANTS, pointy)
	_cache[key].draw(ci)


static func draw_cracks(ci: CanvasItem, size: float, row: Dictionary) -> void:
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(size, size), 0.0, Vector2.ZERO)
	for branch: PackedVector2Array in [
			PackedVector2Array([Vector2(0.08, -0.62), Vector2(-0.06, -0.3), Vector2(0.12, -0.06), Vector2(-0.04, 0.24), Vector2(0.1, 0.56)]),
			PackedVector2Array([Vector2(0.12, -0.06), Vector2(0.36, 0.06), Vector2(0.44, 0.3)]),
			PackedVector2Array([Vector2(-0.06, -0.3), Vector2(-0.3, -0.12), Vector2(-0.36, 0.14)])]:
		b.polyline(t * branch, maxf(size * 0.08, 2.2), Color(row.palette.edge))
	b.draw(ci)


static func _build(size: float, row: Dictionary, variant: int, pointy: bool) -> TriBatch:
	var b := TriBatch.new()
	var p: Dictionary = row.palette
	var edge := Color(p.edge)
	# Slab below the tile: hidden by the next row, so the board reads as thick at its bottom edge.
	for drop: float in [0.16, 0.08]:
		var slab := Transform2D(0.0, Vector2(0, size * drop)) * Hex.corners(size, pointy)
		b.poly(slab, edge.lerp(Color(p.bevel), 0.0 if drop > 0.1 else 0.45))
	b.poly(Hex.corners(size, pointy), edge)
	# Bevel: each side is lit by how much it faces the top left.
	var outer := Hex.corners(size * 0.95, pointy)
	var inner := Hex.corners(size * FACE, pointy)
	for i in 6:
		var j := (i + 1) % 6
		var facing := (outer[i] + outer[j]).normalized().dot(Vector2(-0.5, -0.87))
		var shade := Color(p.bevel).lightened(0.22 * facing) if facing > 0.0 else Color(p.bevel).darkened(-0.6 * facing)
		b.poly(PackedVector2Array([outer[i], outer[j], inner[j], inner[i]]), shade)
	b.poly(inner, Color(p.face), Color(p.glow))

	var rng := RandomNumberGenerator.new()
	rng.seed = hash([row.id, variant])
	var spots := _spots(rng, int(row.params.count), size)
	match String(row.params.doodle):
		"grass": _grass(b, rng, spots, size, p)
		"trees": _trees(b, rng, spots, size, p)
		"boulders": _boulders(b, rng, spots, size, p)
		"waves": _waves(b, rng, int(row.params.count), size, p)
		"peak": _peak(b, rng, size, p)
	b.polyline(inner, 1.2, Color(edge, 0.55), true)
	return b


# Evenly spread points inside the face, sorted back to front.
static func _spots(rng: RandomNumberGenerator, count: int, size: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i in count:
		var best := Vector2.ZERO
		var best_gap := -1.0
		for attempt in 8:
			var at := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * 0.66
			var gap := INF
			for o in out:
				gap = minf(gap, at.distance_to(o))
			if gap > best_gap:
				best_gap = gap
				best = at
		out.append(best)
	out.sort_custom(func(a: Vector2, z: Vector2) -> bool: return a.y < z.y)
	for i in count:
		out[i] *= size
	return out


static func _grass(b: TriBatch, rng: RandomNumberGenerator, spots: Array[Vector2], size: float, p: Dictionary) -> void:
	for i in spots.size():
		var at := spots[i]
		if i % 5 == 0: # bare patch
			b.ellipse(at, Vector2(0.17, 0.08) * size * rng.randf_range(0.8, 1.3), Color(p.detail2), Color(p.detail2), 9)
			continue
		for blade in 3:
			var tip := at + Vector2((blade - 1) * 0.075 + rng.randf_range(-0.02, 0.02), -rng.randf_range(0.11, 0.19)) * size
			b.line(at + Vector2((blade - 1) * 0.03 * size, 0), tip, size * 0.045, Color(p.detail).darkened(0.16 * blade))


static func _trees(b: TriBatch, rng: RandomNumberGenerator, spots: Array[Vector2], size: float, p: Dictionary) -> void:
	for i in spots.size():
		var h := size * rng.randf_range(0.17, 0.25)
		var w := h * 0.55
		var at := spots[i] + Vector2(0, h * 0.35)
		var c := Color(p.detail if rng.randf() < 0.45 else p.detail2)
		b.poly(PackedVector2Array([at + Vector2(0, -h * 1.25), at + Vector2(w * 1.25, h * 0.28), at + Vector2(-w * 1.25, h * 0.28)]), Color(p.edge))
		b.poly(PackedVector2Array([at + Vector2(0, -h), at + Vector2(w, h * 0.15), at + Vector2(-w, h * 0.15)]), c)
		b.poly(PackedVector2Array([at + Vector2(0, -h), at + Vector2(w, h * 0.15), at + Vector2(w * 0.1, h * 0.15)]), c.darkened(0.38))


static func _boulders(b: TriBatch, rng: RandomNumberGenerator, spots: Array[Vector2], size: float, p: Dictionary) -> void:
	for i in spots.size():
		spots[i] *= 0.82 # keep whole rocks inside the face
	for i in spots.size():
		var r := size * rng.randf_range(0.2, 0.32)
		var body := PackedVector2Array()
		var top := PackedVector2Array()
		for k in 7:
			var d := Vector2.from_angle(TAU * k / 7.0 + rng.randf_range(-0.15, 0.15)) * Vector2(1.0, 0.82)
			body.append(spots[i] + d * r)
			top.append(spots[i] + d * r * 0.62 + Vector2(-0.1, -0.2) * r)
		b.poly(Transform2D(0.0, Vector2(1.18, 1.18), 0.0, -spots[i] * 0.18) * body, Color(p.edge))
		b.poly(body, Color(p.detail2))
		b.poly(top, Color(p.detail).darkened(0.1), Color(p.detail))


static func _waves(b: TriBatch, rng: RandomNumberGenerator, count: int, size: float, p: Dictionary) -> void:
	b.ellipse(Vector2(0, 0.04) * size, Vector2(0.68, 0.56) * size, Color(p.detail2), Color(p.glow), 20)
	for i in count:
		var y := lerpf(-0.42, 0.46, i / float(count - 1))
		var half := 0.42 * sqrt(1.0 - pow(y / 0.62, 2.0))
		var x0 := rng.randf_range(-half, -half * 0.75)
		var pts := PackedVector2Array()
		for k in 9:
			pts.append(Vector2(x0 + k * half * 0.21, y + sin(k * 1.5) * 0.025) * size)
		b.polyline(pts, size * 0.035, Color(Color(p.detail), 0.85))


static func _peak(b: TriBatch, rng: RandomNumberGenerator, size: float, p: Dictionary) -> void:
	for m: Array in [[-0.34, 0.62], [0.36, 0.55], [0.0, 1.0]]: # two foothills, then the main peak
		var s: float = size * m[1] * rng.randf_range(0.94, 1.04)
		var foot := Vector2(m[0] * size, size * 0.5)
		var tip := foot + Vector2(rng.randf_range(-0.06, 0.06) * s, -s * 1.18)
		var l := foot + Vector2(-0.56 * s, 0)
		var r := foot + Vector2(0.56 * s, 0)
		var ridge := foot + Vector2(rng.randf_range(0.02, 0.14) * s, 0)
		b.poly(PackedVector2Array([tip + Vector2(0, -0.07) * size, r + Vector2(0.06, 0.03) * size, l + Vector2(-0.06, 0.03) * size]), Color(p.edge))
		b.poly(PackedVector2Array([tip, r, ridge]), Color(p.detail2))
		b.poly(PackedVector2Array([tip, ridge, l]), Color(p.detail))
		var snow := 0.36
		var left := tip.lerp(l, snow)
		var right := tip.lerp(r, snow)
		var mid := tip.lerp(ridge, snow * 1.5)
		b.poly(PackedVector2Array([tip, mid, left]), Color(p.cap))
		b.poly(PackedVector2Array([tip, right, mid]), Color(p.cap).darkened(0.35))
