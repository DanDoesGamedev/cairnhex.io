extends RefCounted

const E := Hex.Dir.E
const AT := Vector2i(1, 0)


# Every hit lands, so amounts are exact.
func _sure(overrides := {}) -> Dictionary:
	var c := Fixture.ctx(overrides)
	c.expect = true
	return c


func test_stats() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, AT).occupant
	if Stats.max_hp(b.hero, c.data) != 20 or Stats.max_hp(foe, c.data) != 10:
		return "health should be 10 + vitality x level for heroes, vitality + level for enemies"
	b.hero.level = 2
	if Stats.max_hp(b.hero, c.data) != 30 or Stats.hp_for(9, 3, false) != 12:
		return "level is ignored"
	if Stats.power(b.hero, "melee", c.data) != 4 or Stats.power(b.hero, "ranged", c.data) != 0:
		return "power: melee %d, ranged %d" % [Stats.power(b.hero, "melee", c.data), Stats.power(b.hero, "ranged", c.data)]
	b.hero.bonus.strength = -9
	return "" if Stats.value(b.hero, "strength", c.data) == 1 else "strength went below 1"


func test_block_then_armour_then_health() -> String:
	var c := _sure()
	c.data.enemies.walker.stats.block = 3
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, AT).occupant
	b.hero.armour = 1
	Turn.resolve(b, E, c)
	if foe.hp != 9:
		return "block should leave at least 1 damage, enemy has %d" % foe.hp
	return "" if b.hero.armour == 0 and b.hero.hp == 19 else "armour should go first: %s" % b.hero


func test_dodge_and_accuracy() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, AT).occupant
	for i in 300:
		if Combat.swing(b.hero, foe.duplicate(true), 1, c).miss:
			return "100% accuracy missed a target with no dodge"
	c.data.enemies.walker.stats.dodge = 30
	var misses := 0
	for i in 3000:
		misses += int(Combat.swing(b.hero, foe.duplicate(true), 1, c).miss)
	return "" if absf(misses / 3000.0 - 0.3) < 0.04 else "30%% dodge missed %d of 3000" % misses


func test_bump_trades_blows() -> String:
	for model: String in ["slide_all", "line_shift"]:
		var c := _sure({"movement_model": model})
		var b := Fixture.open_board(c)
		var cell := Fixture.put_enemy(b, c, AT)
		var ev := Turn.resolve(b, E, c)
		if Fixture.types(ev) != ["bump"]:
			return "%s: expected only a bump, got %s" % [model, ev]
		if cell.occupant.hp != 6 or b.hero.hp != 18 or b.hero_at != Vector2i.ZERO or b.cells[AT] != cell:
			return "%s: enemy %s, hero %s at %s" % [model, cell.occupant, b.hero, b.hero_at]
	return ""


func test_pacifist_never_hits_back() -> String:
	var c := _sure()
	c.data.enemies.grub.stats.vitality = 30
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, AT, "grub")
	var ev := Turn.resolve(b, E, c)
	return "" if b.hero.hp == 20 and Fixture.types(ev) == ["bump"] else "got %s" % [ev]


func test_twice_as_fast_attacks_twice() -> String:
	var c := _sure()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, AT, "brute").occupant # speed 2 against 5, block 1
	Turn.resolve(b, E, c)
	if foe.hp != 12 or b.hero.hp != 16:
		return "hero should hit twice and be hit once: brute %d, hero %d" % [foe.hp, b.hero.hp]
	b = Fixture.open_board(c)
	Fixture.put_enemy(b, c, AT, "grub")
	if Turn.resolve(b, E, c)[0].swings.size() != 1:
		return "the hero went on hitting a dead enemy"
	c.data.enemies.walker.stats.speed = 10
	b = Fixture.open_board(c)
	foe = Fixture.put_enemy(b, c, AT).occupant
	Turn.resolve(b, E, c)
	# It strikes twice before the move, so it can't answer the bump.
	return "" if foe.hp == 6 and b.hero.hp == 16 else "fast enemy: enemy %d, hero %d" % [foe.hp, b.hero.hp]


# Skeletons (slower) swing after the move and miss a hero who walks off; crawlers (faster) don't.
func test_speed_order() -> String:
	var c := _sure()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(-1, 1))
	var ev := Turn.resolve(b, E, c)
	if b.hero.hp != 20 or Fixture.count(ev, "enemy_attack") != 0:
		return "a slower enemy hit a hero who had left"
	b = Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(-1, 1), "crawler")
	ev = Turn.resolve(b, E, c)
	if ev[0].type != "enemy_attack" or b.hero.hp != 19 or b.hero_at != AT:
		return "a faster enemy should strike first: %s" % [ev]
	return "" if b.hero.conditions[0].id == "webbed" and Stats.value(b.hero, "accuracy", c.data) == 75 else "no web: %s" % b.hero


func test_conditions_run_out() -> String:
	var c := Fixture.ctx()
	var unit := Stats.new_unit("hero", c.data.heroes.bladebound)
	Stats.add_condition(unit, "webbed", c.data)
	for i in 4: # the turn it lands, then three more
		if unit.conditions.is_empty():
			return "gone after %d turns" % i
		Stats.tick(unit, c.data)
	return "" if unit.conditions.is_empty() else "still there: %s" % unit


func test_regen_counts_part_points() -> String:
	var c := Fixture.ctx()
	c.data.heroes.bladebound.stats.regen = 3
	var unit := Stats.new_unit("hero", c.data.heroes.bladebound)
	unit.hp = 10
	var seen := []
	for i in 20:
		if Stats.tick(unit, c.data) > 0:
			seen.append(i + 1)
	return "" if unit.hp == 16 and seen == [4, 7, 10, 14, 17, 20] else "hp %d after ticks %s" % [unit.hp, seen]


func test_kill_slides_the_line() -> String:
	var c := _sure({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	var cell := Fixture.put_enemy(b, c, AT)
	cell.occupant.hp = 3
	var ev := Turn.resolve(b, E, c)
	if ev[0].taken != 0 or b.hero.hp != 20 or b.hero.kills != 1 or not cell.occupant.is_empty():
		return "a killing blow should not be answered: %s" % ev[0]
	if b.hero_at != AT or b.cells[Vector2i(2, 0)] != cell or Fixture.count(ev, "spawn") != 1:
		return "line did not slide: hero %s" % b.hero_at
	return ""


func test_every_step_slides() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var walker := Fixture.put_enemy(b, c, Vector2i(2, 0))
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "spawn") == 1 and b.hero_at == AT and b.cells[Vector2i(3, 0)] == walker else "got %s" % [ev]


# Ahead of the hero the ground slides out from under everyone; behind, they come along.
func test_nobody_is_pushed_off() -> String:
	var c := Fixture.ctx()
	for dir in 6:
		var b := Fixture.open_board(c)
		var ahead := Hex.DIRS[dir] * 3
		var behind := Hex.DIRS[dir] * -2
		var foe := Fixture.put_enemy(b, c, ahead, "grub").occupant
		b.cells[Hex.DIRS[dir] * 2].occupant = {"kind": "pickup", "id": "herbs", "hp": 4}
		var friend := Fixture.put_enemy(b, c, behind, "grub").occupant
		var ev := Turn.resolve(b, dir, c)
		if not is_same(b.cells[ahead].occupant, foe) or b.cells[Hex.DIRS[dir] * 2].occupant.get("id") != "herbs":
			return "dir %d: something ahead moved" % dir
		if not is_same(b.cells[behind + Hex.DIRS[dir]].occupant, friend) or not b.cells[Hex.DIRS[dir]].occupant.is_empty():
			return "dir %d: whoever was behind should ride along" % dir
		if Fixture.count(ev, "stay") != 2:
			return "dir %d: %s" % [dir, ev]
	return ""


func test_mountain_breaks_under_someone() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, Vector2i(3, 0), "grub").occupant
	b.cells[Vector2i(2, 0)].terrain = "mountain"
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "crumble") == 1 and b.cells[Vector2i(3, 0)].terrain == "rock" and is_same(b.cells[Vector2i(3, 0)].occupant, foe) else "got %s" % [ev]


# Walking up to an enemy or into its line of fire is free, however fast it is.
func test_no_hit_on_arrival() -> String:
	for grace: bool in [true, false]:
		var c := _sure({"arrival_grace": grace})
		c.data.enemies.archer.stats.speed = 3
		for id: String in ["walker", "crawler", "archer"]:
			var b := Fixture.open_board(c)
			b.cells[AT].terrain = "mountain" # so the second move doesn't leave
			b.hero_at = Vector2i(-1, 0)
			Fixture.put_enemy(b, c, Vector2i(1, -1) if id != "archer" else Vector2i(0, -3), id)
			Turn.resolve(b, E, c)
			if (b.hero.hp == 20) != (grace or id == "crawler"):
				return "%s, grace %s: hero has %d on arrival" % [id, grace, b.hero.hp]
			var left: int = b.hero.hp
			b.cells[AT].terrain = "mountain"
			b.cells[AT].cracks = 0
			Turn.resolve(b, E, c)
			if b.hero.hp >= left:
				return "%s, grace %s: no hit the turn after" % [id, grace]
	return ""


func test_no_strength_no_fists() -> String:
	var c := _sure()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, AT, "spitter").occupant
	foe.dir = Hex.Dir.NE # facing away
	Turn.resolve(b, E, c)
	if b.hero.hp != 20 or Stats.power(foe, "melee", c.data) != 0:
		return "a spitter hit back with nothing"
	c.data.heroes.bladebound.stats.erase("strength")
	var before := b.snapshot()
	var ev := Turn.resolve(b, E, c)
	return "" if ev[0].get("reason") == "no_strength" and b.snapshot() == before else "got %s" % [ev]


func test_rounds_raise_threat() -> String:
	var c := Fixture.ctx()
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "enemy_chance": 0.0, "enemy_share": 0.1, "pickup_chance": 0.0, "modifier_chance": 0.0, "modifiers": {"fire": 1}}]
	var b := Fixture.open_board(c)
	for i in 65:
		var ev := Turn.resolve(b, E if i % 2 == 0 else Hex.Dir.W, c)
		if (Fixture.count(ev, "round") == 1) != (i % 10 == 9):
			return "turn %d: %s" % [i + 1, ev]
	if b.threat != 3:
		return "threat %d after 65 turns" % b.threat
	Turn.resolve(b, Hex.Dir.NW, c)
	b.hero_at = Vector2i(3, 0)
	var turn := b.turn
	Turn.resolve(b, E, c)
	return "" if b.turn == turn else "a blocked move used a turn"


func test_pickups() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.hero.hp = 18
	b.cells[AT].occupant = {"kind": "pickup", "id": "herbs", "hp": 4}
	var ev := Turn.resolve(b, E, c)
	if b.hero.hp != 20 or ev[0].amount != 2 or b.hero_at != AT or b.hero.conditions[0].id != "mending":
		return "herbs: hero %s, %s" % [b.hero, ev[0]]
	b.cells[Vector2i(2, 0)].occupant = {"kind": "pickup", "id": "whetstone", "hp": 6}
	Turn.resolve(b, E, c)
	b.cells[Vector2i(1, 0)].occupant = {"kind": "pickup", "id": "scrap", "hp": 6}
	Turn.resolve(b, Hex.Dir.W, c)
	return "" if Stats.power(b.hero, "melee", c.data) == 5 and b.hero.armour == 4 else "hero %s" % b.hero


func test_mountain_breaks() -> String:
	var c := Fixture.ctx({"movement_model": "line_shift"})
	var b := Fixture.open_board(c)
	b.cells[AT].terrain = "mountain"
	var first := Turn.resolve(b, E, c)
	var second := Turn.resolve(b, E, c)
	if first[0].cleared or not second[0].cleared or b.cells[AT].terrain != "rock":
		return "%s / %s" % [first, second]
	Turn.resolve(b, E, c)
	return "" if b.hero_at == AT and b.turn == 3 else "hero could not step in"


func test_death_happens_once() -> String:
	var c := _sure()
	var b := Fixture.open_board(c)
	for dir in 6:
		Fixture.put_enemy(b, c, Hex.neighbor(AT, dir), "brute")
	b.cells[AT].occupant = {"kind": "pickup", "id": "whetstone", "hp": 6}
	b.cells[Vector2i.ZERO].occupant = {}
	b.hero.hp = 6
	var ev := Turn.resolve(b, E, c)
	if Fixture.count(ev, "hero_died") != 1 or ev[-1] != {"type": "hero_died", "cause": "brute"} or b.hero.hp != 0:
		return "got %s" % [ev]
	return "" if Turn.resolve(b, E, c).is_empty() else "a dead hero acted"


# A step along the bottom row makes the spitter at `from` fire along `dir`.
func _fire(from: Vector2i, dir: int, setup: Callable) -> Array:
	var c := _sure()
	c.data.enemies.spitter.traits.ranged = 6
	c.tunables.arrival_grace = false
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


func test_range_and_aim() -> String:
	var got := _fire(Vector2i(-3, 0), E, func(b: Board, c: Dictionary) -> void:
		c.data.enemies.spitter.traits.ranged = 2
		Fixture.put_enemy(b, c, Vector2i(2, 0)))
	if got[1][0].hit != "" or got[1][0].to != Vector2i(-1, 0):
		return "range 2: %s" % [got[1]]
	var c := _sure({"arrival_grace": false})
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, Vector2i(1, -3), "archer") # in line with (1, 0), where the hero ends up
	if Turn.intent(b, Vector2i(1, -3), c) != {}:
		return "an archer aims at a hero who isn't in line"
	var ev := Turn.resolve(b, E, c)
	if Fixture.count(ev, "shot") != 1 or b.hero.hp != 18:
		return "the archer should turn and fire: %s" % [ev]
	if Turn.intent(b, Vector2i(1, -3), c).get("kind") != "ranged":
		return "no warning for a hero in line"
	ev = Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "shot") == 0 and b.hero.hp == 18 else "it fired at a hero who left the line"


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
	b.threat = 9
	return "" if HexGen.enemy_chance(b, "floor", c) > full else "threat is ignored"


func test_growth() -> String:
	var c := Fixture.ctx()
	var b := Board.generate(2, c)
	b.cells[AT].terrain = "floor"
	b.cells[AT].occupant = {}
	b.turn = 29
	b.threat = int(c.tunables.grow_at["2"]) - 1
	var ev := Turn.resolve(b, E, c)
	if b.radius != 3 or b.cells.size() != 37 or Fixture.count(ev, "grow") != 1:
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
		c.expect = true
		if Turn.resolve(b, action, c) != seen:
			return "turn %d differed from its preview" % n
	return ""


# Random runs: nobody appears beside the hero or out of nowhere, nobody is lost over the edge, and the board never dries up.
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
			var had := 0
			for h: Vector2i in before.cells:
				had += int(not before.cells[h].occupant.is_empty())
			var gone := Fixture.count(ev, "kill") + Fixture.count(ev, "shatter") + Fixture.count(ev, "pickup") - Fixture.count(ev, "drop")
			var now := 0
			for h in b.cells:
				var cell := b.cells[h]
				now += int(not cell.occupant.is_empty() and not fresh.has(cell.uid))
				if not cell.occupant.is_empty() and cell.blocks(c.data):
					return "seed %d turn %d: something is inside a mountain" % [seed_value, n]
			if now != had - gone:
				return "seed %d turn %d: %d on the board, expected %d - %d" % [seed_value, n, now, had, gone]
			if b.cells.size() != Hex.all_in_radius(b.radius).size() or not Hex.in_board(b.hero_at, b.radius):
				return "seed %d turn %d: broken board" % [seed_value, n]
	return ""
