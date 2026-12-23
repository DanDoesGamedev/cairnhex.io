extends RefCounted


func test_weights_respected() -> String:
	var c := Fixture.ctx({"threat_per_hex": 0})
	for row: Dictionary in c.data.spawn:
		var b := Board.new()
		b.threat = int(row.threat_min)
		var counts := {}
		for i in 1000:
			var t := HexGen.make_cell(b, Vector2i(3, 0), c).terrain
			counts[t] = counts.get(t, 0) + 1
		var total := 0.0
		for w: float in row.weights.values():
			total += w
		for id: String in row.weights:
			var share: float = counts.get(id, 0) / 1000.0
			var want: float = row.weights[id] / total
			if absf(share - want) > 0.05:
				return "threat %d: %s is %.2f, want %.2f" % [row.threat_min, id, share, want]
	return ""


func test_threat_per_hex() -> String:
	var c := Fixture.ctx({"movement_model": "slide_all"})
	var b := Fixture.open_board(c)
	var ev := Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.E}, c)
	# The leading edge of a radius-3 board has 7 hexes on it across two sides.
	if b.threat != Fixture.count(ev, "spawn") or Fixture.count(ev, "threat") != 1:
		return "threat %d after %d spawns" % [b.threat, Fixture.count(ev, "spawn")]
	return "" if ev.has({"type": "threat", "delta": b.threat, "total": b.threat}) else "bad threat event"
