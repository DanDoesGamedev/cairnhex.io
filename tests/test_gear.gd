extends RefCounted

const E := Hex.Dir.E


func _ctx(overrides := {}) -> Dictionary:
	var c := Fixture.ctx(overrides)
	c.expect = true # every hit lands
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "enemy_chance": 0.0, "enemy_share": 0.1, "pickup_chance": 0.0, "modifier_chance": 0.0, "modifiers": {"fire": 1}}]
	return c


func _item(base: String, affixes := {}) -> Dictionary:
	var item := Items.plain(base)
	for id: String in affixes:
		item.affixes.append({"id": id, "value": affixes[id]})
	return item


func _wearing(c: Dictionary, base: String, affixes := {}) -> Board:
	var b := Fixture.open_board(c)
	Gear.wear(b.hero, _item(base, affixes), c.data)
	return b


func _trio(b: Board, id: String) -> void:
	for at: Vector2i in [Vector2i(0, -2), Vector2i(1, -2), Vector2i(1, -3)]:
		b.cells[at].modifier = id


func test_stats_and_weapon() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	var before := Stats.power(b.hero, "melee", c.data)
	Gear.wear(b.hero, _item("warhammer", {"heavy": 1}), c.data)
	if Stats.power(b.hero, "melee", c.data) != before + 5: # 6 for 2, and a Strength
		return "damage %d" % Stats.power(b.hero, "melee", c.data)
	if Stats.value(b.hero, "speed", c.data) != 3:
		return "speed %d" % Stats.value(b.hero, "speed", c.data)
	var old := Gear.wear(b.hero, _item("dirk"), c.data)
	return "" if old.base == "warhammer" and Stats.value(b.hero, "speed", c.data) == 7 else "swap left something behind"


# The ring from the Stage 4 mockup: poison matches heal, and whoever hits you takes 6.
func test_viper_loop() -> String:
	var c := _ctx()
	var b := _wearing(c, "band", {"serpents": 3, "thorned": 6, "venom": 1})
	b.hero.hp -= 10
	var hp: int = b.hero.hp
	_trio(b, "poison")
	var ev := Turn.resolve(b, E, c)
	if b.hero.hp != hp + 3 or Fixture.count(ev, "gear") != 1:
		return "poison match healed %d" % (b.hero.hp - hp)
	b = _wearing(c, "band", {"serpents": 3, "thorned": 6})
	_trio(b, "fire")
	if Fixture.count(Turn.resolve(b, E, c), "gear") != 0:
		return "a fire match counted as poison"
	var cell := Fixture.put_enemy(b, c, b.hero_at + Hex.DIRS[E])
	Turn.resolve(b, E, c)
	return "" if not cell.has_enemy() else "thorns left it at %s" % cell.occupant


func test_hit_kill_crack_round() -> String:
	var c := _ctx()
	var b := _wearing(c, "axe", {"toxic": 2, "feeding": 1})
	var cell := Fixture.put_enemy(b, c, Hex.DIRS[E])
	Turn.resolve(b, E, c)
	if not cell.occupant.get("conditions", []).any(func(x: Dictionary) -> bool: return x.id == "poisoned"):
		return "hit did not poison"
	cell.occupant.hp = 1
	b.hero.hp = 5
	Turn.resolve(b, E, c)
	if b.hero.hp != 6:
		return "kill healed to %d" % b.hero.hp
	b = _wearing(c, "greaves", {"quaking": 4})
	b.cells[Hex.DIRS[E]].terrain = "mountain"
	var near := Fixture.put_enemy(b, c, Hex.DIRS[Hex.Dir.W], "grub")
	var far := Fixture.put_enemy(b, c, Hex.DIRS[Hex.Dir.W] * 2, "grub")
	Turn.resolve(b, E, c)
	if near.has_enemy() or not far.has_enemy():
		return "the quake should reach neighbours only"
	b.hero.armour = 1
	b.turn = int(c.tunables.round_turns) - 1
	Turn.resolve(b, E, c)
	return "" if b.hero.armour == 3 else "armour %d after a new round" % b.hero.armour


func test_rules() -> String:
	var c := _ctx()
	var b := _wearing(c, "band", {"storms": 1})
	_trio(b, "poison")
	b.cells[Vector2i(0, -2)].modifier = "lightning"
	var found := Matches.find(b, c)
	if found.size() != 1 or found[0].id != "poison" or found[0].cells.size() != 3:
		return "wild lightning found %s" % [found]
	_trio(b, "lightning")
	if Matches.find(b, c).size() != 1:
		return "plain lightning should match once"
	b = _wearing(c, "band", {"cinders": 1})
	_trio(b, "fire")
	var foe := Fixture.put_enemy(b, c, Vector2i(1, -2), "brute")
	Turn.resolve(b, E, c)
	if foe.occupant.hp != Stats.max_hp(foe.occupant, c.data) - 8:
		return "fire went off once"
	b = _wearing(c, "band", {"venom": 2, "greed": 50})
	foe = Fixture.put_enemy(b, c, Vector2i(1, -2), "brute")
	var ev: Array[Dictionary] = []
	Effects.afflict(b, Vector2i(1, -2), "poisoned", 2, c, ev)
	if foe.occupant.conditions[0].turns != 4 or Gear.more_gold(b.hero, 4) != 6:
		return "venom or greed"
	c.data.spawn[0].merge({"enemy_chance": 1.0, "enemy_share": 5.0}, true)
	b = _wearing(c, "band", {"plague": 2})
	var cell := HexGen.make_cell(b, Vector2i(3, 0), c)
	return "" if cell.has_enemy() and cell.occupant.conditions[0].turns == 2 else "plague"


# A kill made by gear must not set off "kill" gear again.
func test_loop_guard() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.hero.perks = ["cleaver"]
	Gear.refresh(b.hero, c.data)
	for dir in 6:
		Fixture.put_enemy(b, c, Hex.DIRS[dir], "grub").occupant.hp = 1
	var ev := Turn.resolve(b, E, c)
	return "" if Fixture.count(ev, "gear") == 1 and b.hero.kills == 6 else "%d hooks, %d kills" % [Fixture.count(ev, "gear"), b.hero.kills]


func test_rolls() -> String:
	var c := Fixture.ctx()
	var rare := 0
	var n := 10000
	for i in n:
		var item := Items.roll(1 + i % 12, 0.0, c)
		var ids: Array = item.affixes.map(func(a: Dictionary) -> String: return a.id)
		for id: String in ids:
			if ids.count(id) > 1:
				return "twice the same affix: %s" % [ids]
		if item.affixes.is_empty() or Items.count(item, "prefix", c.data) > 2 or Items.count(item, "suffix", c.data) > 2:
			return "wrong affixes: %s" % [ids]
		rare += 1 if Items.rarity(item, c.data) == "rare" else 0
	var want: float = c.tunables.rare_chance + c.tunables.rare_per_level * 6.5
	if absf(rare / float(n) - want) > 0.02:
		return "%.3f rare, wanted %.3f" % [rare / float(n), want]
	var again := func() -> Array: return range(20).map(func(_i: int) -> Dictionary: return Items.roll(5, 0.0, Fixture.ctx({}, 7)))
	return "" if again.call() == again.call() else "same seed, other items"


func test_drops() -> String:
	var c := Fixture.ctx()
	var b := Fixture.open_board(c)
	for i in 5000:
		Items.drop("kill", b, Vector2i.ZERO, c, [] as Array[Dictionary])
	if absf(b.hero.finds.size() / 5000.0 - c.data.drops.kill.chance) > 0.03:
		return "%d drops" % b.hero.finds.size()
	b.hero.finds.clear()
	b.cells[Hex.DIRS[E]].occupant = {"kind": "pickup", "id": "chest", "hp": 8}
	var quiet := Turn.preview(b, E, c).filter(func(e: Dictionary) -> bool: return e.type == "loot")
	if quiet.size() != 1 or not quiet[0].item.is_empty():
		return "a preview must not name the item"
	Turn.resolve(b, E, c)
	return "" if b.hero.finds.size() == 1 else "the chest was empty"


func test_bag() -> String:
	var c := Fixture.ctx()
	var hero := Fixture.open_board(c).hero
	if not (Bag.add(hero, _item("band"), c.data) and Bag.add(hero, _item("axe"), c.data) and Bag.add(hero, _item("cap"), c.data)):
		return "should fit"
	var cells := {}
	for e: Dictionary in hero.bag:
		var size := Bag.size_of(e.item, c.data)
		for x in size.x:
			for y in size.y:
				if cells.has(Vector2i(e.x + x, e.y + y)) or e.x + x > 3 or e.y + y > 2:
					return "overlap or off the grid"
				cells[Vector2i(e.x + x, e.y + y)] = true
	while Bag.add(hero, _item("signet"), c.data):
		pass
	var before: int = hero.bag.size()
	return "" if not Bag.has_room(hero, _item("band"), c.data) and hero.bag.size() == before and before == 7 else "%d in the bag" % before


func test_threat_marks() -> String:
	var c := Fixture.ctx()
	c.data.spawn[0].merge({"enemy_chance": 1.0, "enemy_share": 5.0}, true)
	var b := Fixture.open_board(c)
	b.cells[Vector2i(2, 0)] = HexGen.make_cell(b, Vector2i(2, 0), c)
	var old: int = b.cells[Vector2i(2, 0)].occupant.level
	b.threat = 2
	b.turn = int(c.tunables.round_turns * c.tunables.rounds_per_threat) - 1
	b.hero.hp = 999
	var ev := Turn.resolve(b, Hex.Dir.W, c)
	if Fixture.count(ev, "breakpoint") != 1:
		return "no breakpoint at 3"
	if Threat.total(2, "level", c.data) != 0.0 or Threat.total(3, "level", c.data) != float(c.data.threat.hardened.effects[0].amount) or Threat.total(21, "level", c.data) <= Threat.total(18, "level", c.data):
		return "levels %s" % Threat.total(21, "level", c.data)
	for h in b.cells:
		if b.cells[h].has_enemy() and b.cells[h].occupant.level > int(c.data.enemies[b.cells[h].occupant.id].level):
			return "an enemy already there changed"
	b.threat = 6
	var elites := 0
	for i in 600:
		var cell := HexGen.make_cell(b, Vector2i(3, 0), c)
		if cell.has_enemy() and cell.occupant.get("elite", false):
			elites += 1
			if cell.occupant.hp != Stats.max_hp(cell.occupant, c.data):
				return "an elite arrives hurt"
	return "" if elites > 5 and old > 0 else "%d elites" % elites
