extends RefCounted


func test_weights_respected() -> String:
	var c := Fixture.ctx()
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


func test_modifier_weights() -> String:
	var c := Fixture.ctx()
	var row: Dictionary = c.data.spawn[0]
	var b := Board.new()
	var counts := {}
	for i in 4000:
		var cell := HexGen.make_cell(b, Vector2i(3, 0), c)
		if cell.terrain != "mountain":
			counts[cell.modifier] = counts.get(cell.modifier, 0) + 1
		if cell.modifier == "stone" and not cell.occupant.is_empty():
			return "someone is inside a stone"
	var all := 0.0
	var total := 0.0
	for id: String in counts:
		all += counts[id]
	for w: float in row.modifiers.values():
		total += w
	for id: String in row.modifiers:
		var want: float = row.modifier_chance * row.modifiers[id] / total
		if absf(counts.get(id, 0) / all - want) > 0.02:
			return "%s is %.3f, want %.3f" % [id, counts.get(id, 0) / all, want]
	return ""


# What the player is shown is what slides in.
func test_incoming_is_what_arrives() -> String:
	var c := Fixture.ctx()
	var b := Board.generate(2, c)
	var pick := RandomNumberGenerator.new()
	var slides := 0
	for i in 400:
		b.hero.hp = 20
		var dir := pick.randi() % 6
		var shown := b.incoming[dir].snapshot() if b.incoming.has(dir) else {}
		for e in Turn.resolve(b, dir, c):
			if e.type == "grow":
				break
			if e.type == "spawn":
				slides += 1
				if e.uid != shown.uid or e.terrain != shown.terrain or e.modifier != shown.modifier or e.occupant.get("id") != shown.occupant.get("id"):
					return "turn %d: showed %s, got %s" % [i, shown, e]
	return "" if slides > 200 else "only %d slides" % slides
