extends RefCounted

const E := Hex.Dir.E
const AT := Vector2i(1, 0)


func test_damage_floor() -> String:
	return "" if Combat.damage(1, 5) == 1 and Combat.damage(4, 1) == 3 and Combat.damage(4, 0, 1.5) == 6 else "wrong damage"


func test_bump_trades_blows() -> String:
	for model: String in ["slide_all", "line_shift"]:
		var c := Fixture.ctx({"movement_model": model})
		var b := Fixture.open_board(c)
		var cell := Fixture.put_enemy(b, c, AT)
		var ev := Turn.resolve(b, E, c)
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
	var ev := Turn.resolve(b, E, c)
	if ev[0].taken != 0 or b.hero.hp != 20 or b.hero.kills != 1 or not cell.occupant.is_empty():
		return "a killing blow should not be answered: %s" % ev[0]
	if b.hero_at != AT or b.cells[Vector2i(2, 0)] != cell or b.threat != 1 or Fixture.count(ev, "spawn") != 1:
		return "line did not slide: hero %s, threat %d" % [b.hero_at, b.threat]
	return ""


func test_empty_step_pauses_the_board() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(1, -1)) # beside the hero before and after
	var cells := b.cells.duplicate()
	var ev := Turn.resolve(b, E, c)
	if Fixture.types(ev) != ["step", "hero_move"] or b.hero_at != AT or b.threat != 0 or b.hero.hp != 20:
		return "got %s" % [ev]
	if b.cells != cells:
		return "an empty step moved hexes"
	c.tunables.enemies_act_on = "move"
	return "" if Fixture.count(Turn.resolve(b, Hex.Dir.W, c), "enemy_attack") == 1 else "enemies_act_on move was ignored"


func test_empty_board_slides() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "spawn") == 1 and b.threat == 1 and b.hero_at == AT else "got %s" % [ev]


func test_pickups() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.hero.hp = 17
	b.cells[AT].occupant = {"kind": "pickup", "id": "herbs", "hp": 4}
	var ev := Turn.resolve(b, E, c)
	if b.hero.hp != 20 or ev[0].amount != 3 or b.threat != 1 or b.hero_at != AT:
		return "herbs: hero %s, %s" % [b.hero, ev[0]]
	b.cells[Vector2i(2, 0)].occupant = {"kind": "pickup", "id": "whetstone", "hp": 6}
	Turn.resolve(b, E, c)
	return "" if b.hero.atk == 5 else "whetstone: atk %d" % b.hero.atk


func test_mountain_breaks() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.cells[AT].terrain = "mountain"
	var first := Turn.resolve(b, E, c)
	var second := Turn.resolve(b, E, c)
	if first[0].cleared or not second[0].cleared or b.cells[AT].terrain != "rock":
		return "%s / %s" % [first, second]
	Fixture.put_enemy(b, c, Vector2i(-3, 0)) # so an empty step does not slide
	Turn.resolve(b, E, c)
	return "" if b.hero_at == AT and b.turn == 3 and b.threat == 0 else "hero could not step in"


func test_neighbours_attack_on_a_slide() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, AT).occupant.hp = 1
	Fixture.put_enemy(b, c, Vector2i(1, 1)) # beside (1, 0), where the hero ends up
	Fixture.put_enemy(b, c, Vector2i(2, -1), "crawler")
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "enemy_attack") == 2 and b.hero.hp == 17 else "got %s" % [ev]


func test_death_happens_once() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	for dir in 6:
		Fixture.put_enemy(b, c, Hex.neighbor(AT, dir), "brute")
	b.cells[AT].occupant = {"kind": "pickup", "id": "whetstone", "hp": 6}
	b.hero.hp = 6
	var ev := Turn.resolve(b, E, c)
	if Fixture.count(ev, "hero_died") != 1 or ev[-1] != {"type": "hero_died", "cause": "brute"} or b.hero.hp != 0:
		return "got %s" % [ev]
	return "" if Turn.resolve(b, E, c).is_empty() else "a dead hero acted"


# A slide along the bottom row makes the spitter at `from` fire along `dir`.
func _fire(from: Vector2i, dir: int, setup: Callable) -> Array:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	b.hero_at = Vector2i(-2, 3)
	b.cells[Vector2i(-1, 3)].occupant = {"kind": "pickup", "id": "herbs", "hp": 4}
	Fixture.put_enemy(b, c, from, "spitter").occupant.dir = dir
	setup.call(b, c)
	var ev := Turn.resolve(b, E, c)
	return [b, ev.filter(func(e: Dictionary) -> bool: return e.type in ["shot", "hurt", "kill", "shatter"])]


func test_shot_hits_the_first_thing() -> String:
	var got := _fire(Vector2i(-3, 0), E, func(b: Board, c: Dictionary) -> void:
		b.cells[Vector2i(0, 0)].occupant = {"kind": "pickup", "id": "herbs", "hp": 2}
		Fixture.put_enemy(b, c, Vector2i(2, 0)))
	if Fixture.types(got[1]) != ["shot", "hurt", "shatter"] or got[1][0].to != Vector2i.ZERO or got[1][0].hit != "pickup":
		return "item in the way: %s" % [got[1]]
	if not got[0].cells[Vector2i.ZERO].occupant.is_empty() or got[0].cells[Vector2i(2, 0)].occupant.hp != 10:
		return "the shot went through the item"
	got = _fire(Vector2i(-3, 0), E, func(b: Board, c: Dictionary) -> void: Fixture.put_enemy(b, c, Vector2i(2, 0)).occupant.hp = 2)
	if Fixture.types(got[1]) != ["shot", "hurt", "kill"] or got[0].hero.kills != 0:
		return "enemy in the way: %s" % [got[1]]
	got = _fire(Vector2i(-3, 0), E, func(b: Board, _c: Dictionary) -> void: b.cells[Vector2i(1, 0)].terrain = "mountain")
	if got[1][0].hit != "terrain" or got[1][0].to != Vector2i(1, 0):
		return "mountain in the way: %s" % [got[1]]
	got = _fire(Vector2i(-3, 0), E, func(_b: Board, _c: Dictionary) -> void: pass)
	if got[1][0].hit != "" or got[1][0].to != Vector2i(3, 0):
		return "clear line: %s" % [got[1]]
	got = _fire(Vector2i(-1, 0), Hex.Dir.SE, func(_b: Board, _c: Dictionary) -> void: pass)
	return "" if got[1][0].hit == "hero" and got[0].hero.hp == 18 else "hero in the way: %s" % [got[1]]


func test_enemy_chance_scales() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var empty := HexGen.enemy_chance(b, "floor", c)
	for h in Hex.ring(3):
		Fixture.put_enemy(b, c, h)
	var full := HexGen.enemy_chance(b, "floor", c)
	if empty <= full:
		return "an emptier board should fill faster: %.2f vs %.2f" % [empty, full]
	if HexGen.enemy_chance(b, "forest", c) <= full or HexGen.enemy_chance(b, "mountain", c) != 0:
		return "terrain is ignored"
	c.tunables.difficulty = "hard"
	if HexGen.enemy_chance(b, "floor", c) <= full:
		return "difficulty is ignored"
	c.tunables.difficulty = "normal"
	b.radius = 5
	if HexGen.enemy_chance(b, "floor", c) <= full:
		return "board size is ignored"
	b.radius = 3
	b.threat = 50
	return "" if HexGen.enemy_chance(b, "floor", c) > full else "threat is ignored"


func test_growth() -> String:
	var c := Fixture.ctx()
	var b := Board.generate(2, c)
	b.cells[AT].terrain = "floor"
	b.cells[AT].occupant = {}
	b.threat = int(c.tunables.grow_at["2"])
	var ev := Turn.resolve(b, E, c)
	if b.radius != 3 or b.cells.size() != 37 or Fixture.count(ev, "grow") != 1 or b.threat != 12:
		return "radius %d, %d cells, threat %d" % [b.radius, b.cells.size(), b.threat]
	return "" if not c.tunables.grow_at.has("5") else "radius 5 should be the largest size"


func test_preview_matches_and_changes_nothing() -> String:
	var c := Fixture.ctx({}, 77)
	var b := Board.generate(2, c)
	for n in 60:
		var action := (n * 5 + n / 4) % 6
		var before := b.snapshot()
		var seen := Turn.preview(b, action, c)
		if b.snapshot() != before:
			return "the preview changed the board"
		if Turn.resolve(b, action, c) != seen:
			return "turn %d differed from its preview" % n
	return ""


# Random runs: nobody appears beside the hero or out of nowhere, and the board never dries up.
func test_random_runs_stay_playable() -> String:
	for seed_value in 60:
		var c := Fixture.ctx({}, seed_value + 1)
		var b := Board.generate(2, c)
		var pick := RandomNumberGenerator.new()
		pick.seed = seed_value
		for n in 150:
			b.hero.hp = 20
			var before := b.snapshot()
			var ev := Turn.resolve(b, pick.randi() % 6, c)
			var fresh := {}
			for e in ev:
				if e.type == "spawn":
					fresh[e.uid] = true
					if e.occupant.get("kind") == "enemy" and Hex.distance(e.at, b.hero_at) <= 1:
						return "seed %d turn %d: %s appeared beside the hero" % [seed_value, n, e.occupant.id]
			var had := {}
			for h: Vector2i in before.cells:
				had[before.cells[h].uid] = not before.cells[h].occupant.is_empty()
			for h in b.cells:
				var cell := b.cells[h]
				if not cell.occupant.is_empty() and not fresh.has(cell.uid) and not had[cell.uid]:
					return "seed %d turn %d: something appeared on an old hex" % [seed_value, n]
				if not cell.occupant.is_empty() and cell.blocks(c.data):
					return "seed %d turn %d: something is inside a mountain" % [seed_value, n]
			if b.cells.size() != Hex.all_in_radius(b.radius).size() or not Hex.in_board(b.hero_at, b.radius):
				return "seed %d turn %d: broken board" % [seed_value, n]
	return ""
