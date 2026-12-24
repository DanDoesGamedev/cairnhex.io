extends RefCounted


func test_lines() -> String:
	var c := Fixture.ctx()
	c.expect = true # every hit lands
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(1, 0))
	var bump := LogFormatter.line(Turn.resolve(b, Hex.Dir.E, c), c.data)
	if bump != "You hit the Skeleton for 4. It hits back for 2.":
		return bump
	Fixture.put_enemy(b, c, Vector2i(1, 0), "grub")
	var grub := LogFormatter.line(Turn.resolve(b, Hex.Dir.E, c), c.data)
	if grub != "You slay the Glowgrub.":
		return grub
	Fixture.put_enemy(b, c, Vector2i(1, 1))
	Fixture.put_enemy(b, c, Vector2i(0, 1), "brute")
	b.cells[Vector2i(2, 0)].terrain = "mountain"
	var hits := LogFormatter.line(Turn.resolve(b, Hex.Dir.E, c), c.data)
	return "" if hits == "The mountain cracks. 2 enemies hit you for 6." else hits


# A missing template raises an engine error, which fails the test.
func test_every_event_has_words() -> String:
	var seen := {}
	for seed_value in 30:
		var c := Fixture.ctx({"grow_at": {"2": 2, "3": 3}}, seed_value + 1)
		c.data.enemies.ember.min_threat = 0
		var b := Board.generate(2, c)
		b.hero.hp = 200 if seed_value % 2 == 0 else 20 # half of the runs last
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_value
		for n in 120:
			var ev := Turn.resolve(b, pick.randi() % 6, c)
			if "{" in LogFormatter.line(ev, c.data):
				return "unfilled: " + LogFormatter.line(ev, c.data)
			for e in ev:
				seen[e.type] = true
	for type: String in ["bump", "kill", "enemy_attack", "shot", "shatter", "crack", "pickup", "grow", "hero_died", "blocked", "round", "condition", "hero_hurt", "gold", "destroy", "fuse", "blast", "trigger", "bolt", "drop"]:
		if not seen.has(type):
			return "never saw " + type
	return ""
