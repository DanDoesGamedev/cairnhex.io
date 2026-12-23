extends RefCounted


func test_origin_neighbours() -> String:
	var seen := {}
	for d in 6:
		var n := Hex.neighbor(Vector2i.ZERO, d)
		if Hex.distance(n, Vector2i.ZERO) != 1:
			return "dir %d is not one step away" % d
		if Hex.neighbor(n, Hex.opposite(d)) != Vector2i.ZERO:
			return "opposite of %d does not lead back" % d
		seen[n] = true
	return "" if seen.size() == 6 else "neighbours repeat"


func test_distance() -> String:
	return "" if Hex.distance(Vector2i(2, -1), Vector2i(-1, 1)) == 3 else "wrong distance"


func test_board_and_ring_sizes() -> String:
	if Hex.all_in_radius(3).size() != 37:
		return "radius 3 should have 37 hexes"
	var ring := Hex.ring(3)
	for h in ring:
		if Hex.distance(h, Vector2i.ZERO) != 3 or ring.count(h) != 1:
			return "bad ring hex %s" % h
	return "" if ring.size() == 18 else "ring(3) should have 18 hexes"


func test_pixel_round_trip() -> String:
	for pointy: bool in [true, false]:
		for h in Hex.all_in_radius(4):
			for nudge: Vector2 in [Vector2.ZERO, Vector2(9, 5), Vector2(-7, -10)]:
				var back := Hex.from_pixel(Hex.to_pixel(h, 30.0, pointy) + nudge, 30.0, pointy)
				if back != h:
					return "%s came back as %s (pointy %s)" % [h, back, pointy]
	return ""


func test_line() -> String:
	var on_axis := Hex.line(Vector2i.ZERO, Hex.Dir.E, 3)
	if on_axis.size() != 7 or on_axis[0] != Vector2i(-3, 0) or on_axis[-1] != Vector2i(3, 0):
		return "axis line wrong: %s" % [on_axis]
	var off_axis := Hex.line(Vector2i(0, 2), Hex.Dir.E, 3)
	return "" if off_axis.size() == 5 else "off-axis line should have 5 hexes, has %d" % off_axis.size()


func test_board_extent() -> String:
	for pointy: bool in [true, false]:
		var box := Rect2()
		for h in Hex.all_in_radius(3):
			for c in Hex.corners(1.0, pointy):
				box = box.expand(Hex.to_pixel(h, 1.0, pointy) + c)
		if not box.size.is_equal_approx(Hex.board_extent(3, pointy)):
			return "extent %s, expected %s" % [Hex.board_extent(3, pointy), box.size]
	return ""


func test_six_way_swipes() -> String:
	# Every swipe within 25 degrees of a hex direction must pick that direction.
	for pointy: bool in [true, false]:
		for d in 6:
			for off: float in [-25.0, 0.0, 25.0]:
				var v := Hex.to_pixel(Hex.DIRS[d], 50.0, pointy).rotated(deg_to_rad(off))
				if Hex.dir_from_vector(v, 6, Vector2i.ZERO, pointy) != d:
					return "dir %d off by %s misread (pointy %s)" % [d, off, pointy]
	return ""


func test_four_way_zigzag_is_straight() -> String:
	for pointy: bool in [true, false]:
		for start: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)]:
			for pair: Array in [[Vector2.UP, Vector2.DOWN], [Vector2.RIGHT, Vector2.LEFT]]:
				var at := start
				var from := Hex.to_pixel(start, 1.0, pointy)
				for i in 4:
					at += Hex.DIRS[Hex.dir_from_vector(pair[0], 4, at, pointy)]
				var drift := (Hex.to_pixel(at, 1.0, pointy) - from).normalized().dot(pair[0])
				if drift < 0.999:
					return "4 moves %s from %s drift sideways (pointy %s)" % [pair[0], start, pointy]
				for i in 4:
					at += Hex.DIRS[Hex.dir_from_vector(pair[1], 4, at, pointy)]
				if at != start:
					return "there and back from %s ended at %s (pointy %s)" % [start, at, pointy]
	return ""
