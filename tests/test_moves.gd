extends RefCounted


func test_slide_all() -> String:
	for sense: String in ["walk", "push"]:
		for dir in 6:
			var c := Fixture.ctx({"movement_model": "slide_all", "input_sense": sense})
			var b := Fixture.open_board(c)
			var source := Hex.neighbor(Vector2i.ZERO, dir if sense == "walk" else Hex.opposite(dir))
			var expected := b.cells[source].uid
			var ev := Turn.resolve(b, dir, c)
			var counts := [b.cells.size(), Fixture.count(ev, "despawn"), Fixture.count(ev, "spawn"), Fixture.count(ev, "move")]
			if counts != [37, 7, 7, 30]:
				return "%s dir %d: cells/despawn/spawn/move = %s" % [sense, dir, counts]
			if b.cells[Vector2i.ZERO].uid != expected:
				return "%s dir %d: wrong hex under the hero" % [sense, dir]
			if b.hero_at != Vector2i.ZERO or b.turn != 1:
				return "hero moved or turn did not advance"
	return ""


func test_slide_all_blocked() -> String:
	var c := Fixture.ctx({"movement_model": "slide_all"})
	c.data.terrain.mountain.erase("hits")
	var b := Fixture.open_board(c)
	b.cells[Hex.DIRS[Hex.Dir.NE]].terrain = "mountain"
	var before := b.snapshot()
	var ev := Turn.resolve(b, Hex.Dir.NE, c)
	if ev.size() != 1 or ev[0].type != "blocked" or ev[0].at != Hex.DIRS[Hex.Dir.NE]:
		return "expected one blocked event, got %s" % [ev]
	return "" if b.snapshot() == before else "a blocked shift changed the board"


func test_line_shift() -> String:
	for dir in 6:
		var c := Fixture.ctx({"movement_model": "line_shift"})
		var b := Fixture.open_board(c)
		b.hero_at = Vector2i(0, 1)
		var line := Hex.line(b.hero_at, dir, 3)
		var before := b.snapshot()
		var ev := Turn.resolve(b, dir, c)
		if b.hero_at != Hex.neighbor(Vector2i(0, 1), dir):
			return "dir %d: hero at %s" % [dir, b.hero_at]
		if Fixture.count(ev, "despawn") != 1 or Fixture.count(ev, "spawn") != 1 or b.cells.size() != 37:
			return "dir %d: expected one hex out, one in" % dir
		for h in b.cells:
			var i := line.find(h)
			var behind := i >= 0 and i <= line.find(Vector2i(0, 1))
			if not behind and b.cells[h].uid != before.cells[h].uid:
				return "dir %d: %s isn't behind the hero but changed" % [dir, h]
			if behind and i > 0 and b.cells[h].uid != before.cells[line[i - 1]].uid:
				return "dir %d: %s should hold the hex from behind it" % [dir, h]
	return ""


# With the edge right behind the hero, the line along it follows. Whatever is ahead still never moves.
func test_edge_slides_round() -> String:
	for from in Hex.ring(3):
		for dir in 6:
			var to := Hex.neighbor(from, dir)
			if not Hex.in_board(to, 3) or Hex.in_board(Hex.neighbor(from, Hex.opposite(dir)), 3):
				continue
			for hole: bool in [false, true]:
				var c := Fixture.ctx({"movement_model": "line_shift"})
				var b := Fixture.open_board(c)
				b.hero_at = from
				if hole:
					b.cells[to].terrain = "hole"
				var before := b.snapshot()
				var ev := Turn.resolve(b, dir, c)
				var straight_out := from + Hex.DIRS[dir] * 3 == Vector2i.ZERO
				var moved := Fixture.count(ev, "move") - int(hole)
				if (moved == 0) != straight_out or b.cells.size() != 37 or b.hero_at != to:
					return "from %s dir %d: %d hexes followed" % [from, dir, moved]
				for h in b.cells:
					var side := Hex.distance(h, to) <= Hex.distance(h, from) and not (hole and h == to)
					if side and b.cells[h].uid != before.cells[h].uid:
						return "from %s dir %d: %s is ahead but changed" % [from, dir, h]
	var c := Fixture.ctx({"movement_model": "line_shift", "edge_slide": false})
	var b := Fixture.open_board(c)
	b.hero_at = Vector2i(-3, 1)
	return "" if Fixture.count(Turn.resolve(b, Hex.Dir.E, c), "move") == 0 else "edge_slide off should move nothing"


func test_line_shift_blocked() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	c.data.terrain.mountain.erase("hits")
	var b := Fixture.open_board(c)
	b.hero_at = Vector2i(3, 0)
	b.cells[Vector2i(2, 0)].terrain = "mountain"
	var before := b.snapshot()
	var edge := Turn.resolve(b, Hex.Dir.E, c)
	var terrain := Turn.resolve(b, Hex.Dir.W, c)
	if edge[0].get("reason") != "edge" or terrain[0].get("reason") != "terrain":
		return "wrong reasons: %s / %s" % [edge, terrain]
	return "" if b.snapshot() == before else "a blocked step changed the board"


func test_recentre() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift", "recentre_every": 2})
	var b := Fixture.open_board(c)
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "enemy_chance": 0.0, "enemy_share": 0.1, "pickup_chance": 0.0, "modifier_chance": 0.0, "modifiers": {"fire": 1}}]
	Turn.resolve(b, Hex.Dir.E, c)
	var next := b.cells[Hex.neighbor(b.hero_at, Hex.Dir.E)].uid
	var ev := Turn.resolve(b, Hex.Dir.E, c)
	if Fixture.count(ev, "recentre") != 1 or b.hero_at != Vector2i.ZERO or b.cells.size() != 37:
		return "hero at %s, %d cells" % [b.hero_at, b.cells.size()]
	return "" if b.cells[Vector2i.ZERO].uid == next else "hero lost its hex"
