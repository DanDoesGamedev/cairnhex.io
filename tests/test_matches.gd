extends RefCounted

const E := Hex.Dir.E
const TRIO: Array[Vector2i] = [Vector2i(0, -2), Vector2i(1, -2), Vector2i(1, -3)] # clear of the hero's line
const BENT: Array[Vector2i] = [Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -3)] # touching, not a triangle or line
const ROW: Array[Vector2i] = [Vector2i(-1, -2), Vector2i(0, -2), Vector2i(1, -2)]


# Every hit lands and nothing but floor slides in.
func _ctx(overrides := {}) -> Dictionary:
	var c := Fixture.ctx(overrides)
	c.expect = true
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "enemy_chance": 0.0, "enemy_share": 0.1, "pickup_chance": 0.0, "modifier_chance": 0.0, "modifiers": {"fire": 1}}]
	return c


func _paint(b: Board, cells: Array[Vector2i], modifier: String) -> void:
	for at in cells:
		b.cells[at].modifier = modifier


func _flower() -> Array[Vector2i]:
	var out: Array[Vector2i] = [Vector2i.ZERO]
	out.append_array(Hex.ring(1))
	return out


# Which boards count, shape by shape.
func test_shapes() -> String:
	var split := TRIO.slice(0, 2)
	split.append(Vector2i(3, -3))
	var boards := {"triangle": TRIO, "bent": BENT, "row": ROW, "flower": _flower(), "ring": Hex.ring(1), "pair": TRIO.slice(0, 2), "split": split}
	var want := {
		"trio": ["triangle", "bent", "row", "flower", "ring"],
		"triangle": ["triangle", "flower"],
		"line": ["row", "flower"],
		"flower": ["flower"],
		"either": ["row", "flower"],
	}
	for shape: String in Matches.SHAPES:
		var c := _ctx({"match_shape": shape})
		for id: String in boards:
			var b := Fixture.open_board(c)
			_paint(b, boards[id], "poison")
			var found := Matches.find(b, c)
			if found.size() != (1 if id in want[shape] else 0):
				return "%s on a %s: %s" % [shape, id, found]
			if not found.is_empty() and found[0].cells.size() != boards[id].size():
				return "%s should take the whole %s: %s" % [shape, id, found]
	return ""


func test_size_kind_and_scope() -> String:
	var c := _ctx({"match_min": 4})
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "poison")
	if not Matches.find(b, c).is_empty():
		return "3 is too few when match_min is 4"
	c = _ctx()
	b.cells[TRIO[0]].modifier = "fire"
	if not Matches.find(b, c).is_empty():
		return "two kinds don't mix"
	_paint(b, TRIO, "stone")
	if not Matches.find(b, c).is_empty():
		return "stone never matches"
	_paint(b, TRIO, "poison")
	_paint(b, [Vector2i(-1, 2), Vector2i(0, 2), Vector2i(0, 3)], "poison")
	if Matches.find(b, c).size() != 2:
		return "two groups apart are two matches"
	b = Fixture.open_board(c)
	for at in TRIO:
		b.cells[at].terrain = "forest"
	if not Matches.find(b, c).is_empty():
		return "ground only matches when match_scope says so"
	c.tunables.match_scope = "terrain_too"
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "match") == 1 and b.cells[TRIO[0]].terrain == "floor" and b.hero.gold == 3 else "forest: %s" % [ev]


func test_poison_match() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "poison")
	var on := Fixture.put_enemy(b, c, TRIO[0]).occupant
	var near := Fixture.put_enemy(b, c, Vector2i(2, -3)).occupant
	var far := Fixture.put_enemy(b, c, Vector2i(-3, 1)).occupant
	Turn.resolve(b, E, c)
	if on.conditions[0].turns != 3 or near.conditions[0].turns != 3 or not far.conditions.is_empty():
		return "on %s, near %s, far %s" % [on, near, far]
	return "" if b.cells[TRIO[0]].modifier == "" and b.hero.matches == 1 else "the hexes should be used up"


func test_fire_match_burns_the_hero_too() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, [Vector2i(1, -1), Vector2i(1, -2), Vector2i(2, -2)], "fire") # next to where the hero steps
	var foe := Fixture.put_enemy(b, c, Vector2i(2, -3)).occupant
	Turn.resolve(b, E, c)
	return "" if b.hero.hp == 16 and foe.hp == 6 else "hero %d, enemy %d" % [b.hero.hp, foe.hp]


func test_lightning_match() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "lightning")
	var foes: Array[Dictionary] = []
	for at: Vector2i in [TRIO[0], Vector2i(-2, -1), Vector2i(-3, 1), Vector2i(-1, 3)]:
		foes.append(Fixture.put_enemy(b, c, at).occupant)
	Turn.resolve(b, E, c)
	var hp := foes.map(func(f: Dictionary) -> int: return f.hp)
	return "" if hp == [4, 4, 4, 10] else "one on it, then two more: %s" % [hp]


func test_treasure_match() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "treasure")
	Turn.resolve(b, E, c)
	return "" if b.hero.gold >= 15 and b.hero.gold <= 24 else "got %d gold" % b.hero.gold


func test_bigger_is_stronger() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "fire")
	b.cells[Vector2i(2, -3)].modifier = "fire"
	var foe := Fixture.put_enemy(b, c, Vector2i(3, -3)).occupant
	Turn.resolve(b, E, c)
	return "" if foe.hp == 4 else "4 hexes should deal 6: %d left" % foe.hp


# The first match kills a rotling, and the poison it leaves makes the second.
func test_cascade_raises_combo() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "lightning")
	Fixture.put_enemy(b, c, Vector2i(-2, 1), "rotling").occupant.hp = 1
	_paint(b, [Vector2i(-2, 2), Vector2i(-3, 2)], "poison")
	var foe := Fixture.put_enemy(b, c, Vector2i(-1, 1), "brute").occupant
	var seen := []
	for e in Turn.resolve(b, Hex.Dir.E, c):
		if e.type == "match":
			seen.append([e.id, e.combo])
	if seen != [["lightning", 1], ["poison", 2]] or b.hero.best_combo != 2:
		return "matches %s" % [seen]
	return "" if foe.conditions[0].turns == 5 else "poison 3 x 1.5 should round to 5: %s" % foe


func test_loop_guard() -> String:
	var c := _ctx({"cascade_max": 5})
	c.data.modifiers.poison.rules[1].effects = [{"op": "paint", "modifier": "poison"}] # matches for ever
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "poison")
	var n := Fixture.count(Turn.resolve(b, E, c), "match")
	return "" if n == 5 else "%d matches" % n


func test_combo_window() -> String:
	for window: int in [0, 3]:
		var c := _ctx({"combo_window": window})
		var b := Fixture.open_board(c)
		_paint(b, TRIO, "treasure")
		Turn.resolve(b, E, c)
		Turn.resolve(b, Hex.Dir.W, c)
		_paint(b, TRIO, "treasure")
		Turn.resolve(b, E, c)
		if b.hero.best_combo != (2 if window > 0 else 1):
			return "window %d: best combo %d" % [window, b.hero.best_combo]
	return ""


func test_leaves_and_refill() -> String:
	var c := _ctx({"match_leaves": "one"})
	var b := Fixture.open_board(c)
	_paint(b, TRIO, "poison")
	Turn.resolve(b, E, c)
	if TRIO.filter(func(at: Vector2i) -> bool: return b.cells[at].modifier != "").size() != 1:
		return "one hex should keep its poison"
	c = _ctx({"match_refill": "regrow", "cascade_max": 1})
	b = Fixture.open_board(c)
	c.data.spawn[0].modifier_chance = 1.0
	_paint(b, TRIO, "poison")
	Turn.resolve(b, E, c)
	return "" if TRIO.all(func(at: Vector2i) -> bool: return b.cells[at].modifier == "fire") else "should have grown back as fire"


# Nothing goes off that the player had no part in.
func test_boards_start_without_matches() -> String:
	for shape: String in ["trio", "line"]:
		for s in 60:
			var c := Fixture.ctx({"match_shape": shape, "modifier_rate": 2.5, "match_scope": "terrain_too"}, s + 1)
			var b := Board.generate(4, c)
			if not Matches.find(b, c).is_empty():
				return "%s, seed %d" % [shape, s + 1]
	return ""


# The turn stays inside its time budget however much happens in it.
func test_turns_play_quickly() -> String:
	var t: Dictionary = Fixture.ctx().tunables
	var ev: Array[Dictionary] = [{"type": "shift"}, {"type": "move"}, {"type": "hero_move"}]
	for n in 4:
		ev.append({"type": "match", "combo": n + 1})
		ev.append({"type": "paint"})
		ev.append({"type": "bolt"})
		ev.append({"type": "hurt", "cause": "lightning"})
	for n in 3:
		ev.append({"type": "enemy_attack", "swings": [{}]})
	var beats := Sequencer.beats(ev, t)
	var plan := beats.map(func(b: Dictionary) -> String: return b.kind)
	if plan != ["slide", "match", "burst", "match", "burst", "match", "burst", "match", "burst", "blows", "blows", "blows"]:
		return "beats: %s" % [plan]
	var ms := Sequencer.length(beats) * Sequencer.pace(beats, t)
	if ms > 1200:
		return "worst turn takes %d ms" % ms
	t.anim_speed = 2.0
	return "" if is_equal_approx(Sequencer.length(beats) * Sequencer.pace(beats, t), ms / 2.0) else "double speed should halve it"
