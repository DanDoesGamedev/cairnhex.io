extends RefCounted


func test_lines() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(1, 0))
	var bump := LogFormatter.line(Turn.resolve(b, {"type": "shift", "dir": Hex.Dir.E}, c), c.data)
	if bump != "You hit the Skeleton for 4. It hits back for 2.":
		return bump
	Fixture.put_enemy(b, c, Vector2i(-1, 0), "crawler")
	var hits := LogFormatter.line(Turn.resolve(b, {"type": "hold", "dir": Hex.Dir.E}, c), c.data)
	return "" if hits == "You strike the Skeleton for 4. 2 enemies hit you for 3." else hits


# A missing template raises an engine error, which fails the test.
func test_every_event_has_words() -> String:
	var seen := {}
	for seed_value in 30:
		var c := Fixture.ctx({"grow_at": {"2": 3, "3": 6}}, seed_value + 1)
		var b := Board.generate(2, c)
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_value
		for n in 120:
			var roll := pick.randi() % 7
			var ev := Turn.resolve(b, {"type": "hold", "dir": -1} if roll == 6 else {"type": "shift", "dir": roll}, c)
			if "{" in LogFormatter.line(ev, c.data):
				return "unfilled: " + LogFormatter.line(ev, c.data)
			for e in ev:
				seen[e.type] = true
	for type: String in ["bump", "hold", "kill", "wait", "enemy_attack", "crack", "pickup", "arrive", "grow", "hero_died", "blocked"]:
		if not seen.has(type):
			return "never saw " + type
	return ""
