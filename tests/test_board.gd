extends RefCounted


func test_generate() -> String:
	var b := Board.generate(3, Fixture.ctx())
	if b.cells.size() != 37 or b.threat != 0:
		return "%d cells, threat %d" % [b.cells.size(), b.threat]
	return "" if b.cells[Vector2i.ZERO].terrain == "floor" else "hero must start on open floor"


func test_hold_does_nothing_yet() -> String:
	var c := Fixture.ctx()
	var b := Board.generate(3, c)
	var before := b.snapshot()
	return "" if Turn.resolve(b, {"type": "hold"}, c).is_empty() and b.snapshot() == before else "hold changed something"


func test_snapshot_round_trip() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	b.cells[Vector2i(1, 0)].occupant = {"kind": "enemy", "hp": 3}
	Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.W}, c)
	var copy := Board.from_snapshot(b.snapshot())
	if copy.snapshot() != b.snapshot():
		return "copy differs"
	copy.cells[Vector2i(2, 0)].occupant["hp"] = 1
	return "" if b.cells[Vector2i(2, 0)].occupant.hp == 3 else "copy shares state with the original"


func test_same_seed_same_events() -> String:
	for model: String in ["slide_all", "line_shift"]:
		var runs := []
		for i in 2:
			var c := Fixture.ctx({"movement_model": model}, 8812)
			var b := Board.generate(3, c)
			var log := [b.snapshot()]
			for n in 60:
				log.append(Turn.resolve(b, {"type": "shift", "dir": (n * 7 + n / 5) % 6}, c))
			runs.append(log)
		if runs[0] != runs[1]:
			return "%s replay differs" % model
	return ""
