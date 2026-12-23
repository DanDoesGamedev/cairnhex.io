extends RefCounted

const E := Hex.Dir.E
const AT := Vector2i(1, 0)
const SHIFT := {"type": "shift", "dir": Hex.Dir.E}
const HOLD := {"type": "hold", "dir": -1}


func test_damage_floor() -> String:
	return "" if Combat.damage(1, 5) == 1 and Combat.damage(4, 1) == 3 and Combat.damage(4, 0, 1.5) == 6 else "wrong damage"


func test_bump_trades_blows() -> String:
	for model: String in ["slide_all", "line_shift"]:
		var c := Fixture.ctx({"movement_model": model})
		var b := Fixture.open_board(c)
		var cell := Fixture.put_enemy(b, c, AT)
		var ev := Turn.resolve(b, SHIFT, c)
		if Fixture.types(ev) != ["bump"]:
			return "%s: expected only a bump, got %s" % [model, ev]
		if cell.occupant.hp != 6 or b.hero.hp != 18 or b.hero_at != Vector2i.ZERO or b.cells[AT] != cell or b.threat != 0:
			return "%s: enemy %s, hero %s at %s" % [model, cell.occupant, b.hero, b.hero_at]
	return ""


func test_kill_slides_the_line() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	var cell := Fixture.put_enemy(b, c, AT)
	cell.occupant.hp = 3
	var ev := Turn.resolve(b, SHIFT, c)
	if ev[0].taken != 0 or b.hero.hp != 20 or b.hero.kills != 1 or not cell.occupant.is_empty():
		return "a killing blow should not be answered: %s" % ev[0]
	if b.hero_at != AT or b.cells[Vector2i(2, 0)] != cell or b.threat != 1 or Fixture.count(ev, "spawn") != 1:
		return "line did not slide: hero %s, threat %d" % [b.hero_at, b.threat]
	return ""


func test_empty_step_keeps_the_board() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	var cells := b.cells.duplicate()
	var ev := Turn.resolve(b, SHIFT, c)
	if Fixture.types(ev) != ["step", "hero_move"] or b.hero_at != AT or b.threat != 0 or b.turn != 1:
		return "got %s" % [ev]
	return "" if b.cells == cells else "an empty step moved hexes"


func test_pickups() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.hero.hp = 17
	b.cells[AT].occupant = {"kind": "pickup", "id": "herbs"}
	var ev := Turn.resolve(b, SHIFT, c)
	if b.hero.hp != 20 or ev[0].amount != 3 or b.threat != 1 or b.hero_at != AT:
		return "herbs: hero %s, %s" % [b.hero, ev[0]]
	b.cells[Vector2i(2, 0)].occupant = {"kind": "pickup", "id": "whetstone"}
	Turn.resolve(b, SHIFT, c)
	return "" if b.hero.atk == 5 else "whetstone: atk %d" % b.hero.atk


func test_mountain_breaks() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.cells[AT].terrain = "mountain"
	var first := Turn.resolve(b, SHIFT, c)
	var second := Turn.resolve(b, SHIFT, c)
	if first[0].cleared or not second[0].cleared or b.cells[AT].terrain != "rock":
		return "%s / %s" % [first, second]
	Turn.resolve(b, SHIFT, c)
	return "" if b.hero_at == AT and b.turn == 3 and b.threat == 0 else "hero could not step in"


func test_hold() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var idle := Turn.resolve(b, HOLD, c)
	if Fixture.types(idle) != ["wait"] or b.turn != 1 or b.threat != 0:
		return "idle hold: %s" % [idle]
	Fixture.put_enemy(b, c, AT)
	var weak := Fixture.put_enemy(b, c, Hex.neighbor(Vector2i.ZERO, Hex.Dir.W), "crawler")
	var ev := Turn.resolve(b, HOLD, c)
	if Fixture.types(ev) != ["hold", "enemy_attack", "enemy_attack"] or weak.occupant.hp != 2 or b.hero.hp != 17:
		return "hold should hit the weakest, then both attack: %s" % [ev]
	Turn.resolve(b, {"type": "hold", "dir": E}, c)
	return "" if b.cells[AT].occupant.hp == 6 else "hold ignored the chosen target"


func test_bumped_enemy_hits_once() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, AT)
	Fixture.put_enemy(b, c, Hex.neighbor(Vector2i.ZERO, Hex.Dir.W))
	var ev := Turn.resolve(b, SHIFT, c)
	return "" if Fixture.types(ev) == ["bump", "enemy_attack"] and b.hero.hp == 16 else "got %s" % [ev]


func test_death_happens_once() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	for dir in 6:
		Fixture.put_enemy(b, c, Hex.DIRS[dir], "brute")
	b.hero.hp = 6
	var ev := Turn.resolve(b, HOLD, c)
	if Fixture.count(ev, "hero_died") != 1 or ev[-1] != {"type": "hero_died", "cause": "brute"} or b.hero.hp != 0:
		return "got %s" % [ev]
	return "" if Turn.resolve(b, HOLD, c).is_empty() else "a dead hero acted"


func test_growth() -> String:
	var c := Fixture.ctx()
	var b := Board.generate(2, c)
	b.threat = int(c.tunables.grow_at["2"])
	var ev := Turn.resolve(b, HOLD, c)
	if b.radius != 3 or b.cells.size() != 37 or Fixture.count(ev, "grow") != 1 or b.threat != 12:
		return "radius %d, %d cells, threat %d" % [b.radius, b.cells.size(), b.threat]
	b.radius = 5
	b.threat = 9999
	return "" if Fixture.count(Turn.resolve(b, HOLD, c), "grow") == 0 else "grew past the largest size"


func test_preview_matches_and_changes_nothing() -> String:
	var c := Fixture.ctx({}, 77)
	var b := Board.generate(2, c)
	for n in 60:
		var action := {"type": "shift", "dir": (n * 5 + n / 4) % 6}
		var before := b.snapshot()
		var seen := Turn.preview(b, action, c)
		if b.snapshot() != before:
			return "the preview changed the board"
		if Turn.resolve(b, action, c) != seen:
			return "turn %d differed from its preview" % n
	return ""


# Hundreds of random runs: nobody spawns beside the hero, and there is always a move and a goal.
func test_random_runs_stay_playable() -> String:
	for seed_value in 60:
		var c := Fixture.ctx({}, seed_value + 1)
		var b := Board.generate(2, c)
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_value
		for n in 150:
			b.hero.hp = 20
			var ev := Turn.resolve(b, {"type": "shift", "dir": pick.randi() % 6}, c)
			for e in ev:
				if e.type in ["spawn", "arrive"] and e.occupant.get("kind") == "enemy" and Hex.distance(e.at, b.hero_at) <= 1:
					return "seed %d turn %d: %s appeared beside the hero" % [seed_value, n, e.occupant.id]
			if b.cells.size() != Hex.all_in_radius(b.radius).size() or not Hex.in_board(b.hero_at, b.radius):
				return "seed %d turn %d: broken board" % [seed_value, n]
			if not b.cells.values().any(func(cell: Cell) -> bool: return not cell.occupant.is_empty()):
				return "seed %d turn %d: nothing left to do" % [seed_value, n]
			if b.cells.values().any(func(cell: Cell) -> bool: return not cell.occupant.is_empty() and cell.blocks(c.data)):
				return "seed %d turn %d: something is inside a mountain" % [seed_value, n]
	return ""
