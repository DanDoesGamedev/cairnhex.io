extends RefCounted


func test_slide_all() -> String:
	for sense: String in ["walk", "push"]:
		for dir in 6:
			var c := Fixture.ctx({"movement_model": "slide_all", "input_sense": sense})
			var b := Fixture.open_board(c)
			var source := Hex.neighbor(Vector2i.ZERO, dir if sense == "walk" else Hex.opposite(dir))
			var expected := b.cells[source].uid
			var ev := Turn.resolve(b, {"type": "shift", "dir": dir}, c)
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
	var ev := Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.NE}, c)
	if ev.size() != 1 or ev[0].type != "blocked" or ev[0].at != Hex.DIRS[Hex.Dir.NE]:
		return "expected one blocked event, got %s" % [ev]
	return "" if b.snapshot() == before else "a blocked shift changed the board"


func test_line_shift() -> String:
	for dir in 6:
		var c := Fixture.ctx({"movement_model": "line_shift", "slide_on": "always"})
		var b := Fixture.open_board(c)
		b.hero_at = Vector2i(0, 1)
		var line := Hex.line(b.hero_at, dir, 3)
		var before := b.snapshot()
		var ev := Turn.resolve(b, {"type": "shift", "dir": dir}, c)
		if b.hero_at != Hex.neighbor(Vector2i(0, 1), dir):
			return "dir %d: hero at %s" % [dir, b.hero_at]
		if Fixture.count(ev, "despawn") != 1 or Fixture.count(ev, "spawn") != 1 or b.cells.size() != 37:
			return "dir %d: expected one hex out, one in" % dir
		if b.cells[b.hero_at].uid != before.cells[Vector2i(0, 1)].uid:
			return "dir %d: hero should ride its hex" % dir
		for h in b.cells:
			if not line.has(h) and b.cells[h].uid != before.cells[h].uid:
				return "dir %d: %s is off the line but changed" % [dir, h]
	return ""


func test_line_shift_blocked() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	c.data.terrain.mountain.erase("hits")
	var b := Fixture.open_board(c)
	b.hero_at = Vector2i(3, 0)
	b.cells[Vector2i(2, 0)].terrain = "mountain"
	var before := b.snapshot()
	var edge := Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.E}, c)
	var terrain := Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.W}, c)
	if edge[0].get("reason") != "edge" or terrain[0].get("reason") != "terrain":
		return "wrong reasons: %s / %s" % [edge, terrain]
	return "" if b.snapshot() == before else "a blocked step changed the board"


func test_recentre() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift", "slide_on": "always", "recentre_every": 2, "threat_per_hex": 0})
	var b := Fixture.open_board(c)
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "occupants": {"none": 1}}]
	Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.E}, c)
	var under := b.cells[b.hero_at].uid
	var ev := Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.E}, c)
	if Fixture.count(ev, "recentre") != 1 or b.hero_at != Vector2i.ZERO or b.cells.size() != 37:
		return "hero at %s, %d cells" % [b.hero_at, b.cells.size()]
	return "" if b.cells[Vector2i.ZERO].uid == under else "hero lost its hex"
