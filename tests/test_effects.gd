extends RefCounted

const E := Hex.Dir.E
const AT := Vector2i(1, 0)
const NEXT := Vector2i(2, 0)
const FAR := Vector2i(3, 0)


# Every hit lands and nothing but floor slides in.
func _ctx() -> Dictionary:
	var c := Fixture.ctx()
	c.expect = true
	c.data.spawn = [{"threat_min": 0, "weights": {"floor": 1}, "enemy_chance": 0.0, "enemy_share": 0.1, "pickup_chance": 0.0, "modifier_chance": 0.0, "modifiers": {"fire": 1}}]
	return c


func test_poison_ticks_down_and_caps() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	var foe := Fixture.put_enemy(b, c, Vector2i(0, -3), "grub").occupant # off the line the hero walks
	foe.hp = 30
	Stats.add_condition(foe, "poisoned", c.data, 3)
	var seen := []
	for i in 5:
		Turn.resolve(b, E if i % 2 == 0 else Hex.Dir.W, c)
		seen.append(foe.hp)
	if seen != [30, 27, 25, 24, 24]:
		return "poison 3 should deal 3, 2, 1 after a turn: %s" % [seen]
	for i in 6:
		Stats.add_condition(foe, "poisoned", c.data, 3)
	return "" if foe.conditions[0].turns == 10 else "cap: %s" % [foe.conditions]


func test_topping_up_does_not_delay_poison() -> String:
	var c := _ctx()
	var unit := Stats.new_unit("hero", c.data.heroes.bladebound)
	Stats.add_condition(unit, "poisoned", c.data, 2)
	Stats.tick(unit, c.data)
	Stats.add_condition(unit, "poisoned", c.data, 2)
	return "" if Stats.condition_damage(unit, c.data) == [["poisoned", 4]] else "got %s" % unit


# Stepping on it poisons the hero, and pushes it under whoever is next in line.
func test_poison_hex() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.cells[AT].modifier = "poison"
	var foe := Fixture.put_enemy(b, c, NEXT, "grub").occupant
	Turn.resolve(b, E, c)
	if b.hero.conditions.is_empty() or b.hero.conditions[0].id != "poisoned" or foe.conditions.is_empty():
		return "hero %s, enemy %s" % [b.hero, foe]
	if b.cells[NEXT].modifier != "poison":
		return "poison should stay on its hex"
	b = Fixture.open_board(c)
	foe = Fixture.put_enemy(b, c, AT).occupant
	b.cells[AT].modifier = "poison"
	Turn.resolve(b, E, c)
	return "" if b.hero.conditions.is_empty() and foe.conditions.size() == 1 else "bump: hero %s, enemy %s" % [b.hero, foe]


func test_fire_hex() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.hero_at = Vector2i(-3, 0)
	b.cells[Vector2i(1, -2)].modifier = "fire"
	var near := Fixture.put_enemy(b, c, Vector2i(2, -2)).occupant
	var on := Fixture.put_enemy(b, c, Vector2i(1, -2)).occupant
	b.cells[Vector2i(0, -2)].occupant = {"kind": "pickup", "id": "herbs", "hp": 1}
	var ev := Turn.resolve(b, E, c)
	if near.hp != 9 or on.hp != 10 or Fixture.count(ev, "shatter") != 1 or b.hero.hp != 20:
		return "near %d, on %d, hero %d: %s" % [near.hp, on.hp, b.hero.hp, ev]
	b = Fixture.open_board(c)
	b.cells[AT].modifier = "fire"
	Turn.resolve(b, E, c) # it is next to the hero now
	return "" if b.hero.hp == 19 and b.hero.conditions[0].id == "burning" else "hero %s" % b.hero


func test_lightning_hex() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.cells[AT].modifier = "lightning"
	var first := Fixture.put_enemy(b, c, Vector2i(2, -1)).occupant
	var second := Fixture.put_enemy(b, c, Vector2i(3, -2)).occupant
	var third := Fixture.put_enemy(b, c, Vector2i(-3, 0)).occupant
	Turn.resolve(b, E, c)
	if [first.hp, second.hp, third.hp, b.hero.hp] != [7, 7, 10, 20]:
		return "one jump: %s" % [[first.hp, second.hp, third.hp, b.hero.hp]]
	if b.cells[NEXT].modifier != "":
		return "lightning should work once"
	b = Fixture.open_board(c)
	b.cells[AT].modifier = "lightning"
	Turn.resolve(b, E, c)
	return "" if b.cells[NEXT].modifier == "lightning" else "spent on nobody"


func test_treasure_and_gold() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.cells[AT].modifier = "treasure"
	Fixture.put_enemy(b, c, NEXT, "grub")
	Turn.resolve(b, E, c)
	if b.hero.gold < 3 or b.hero.gold > 6 or b.cells[NEXT].modifier != "":
		return "treasure gave %d" % b.hero.gold
	for i in 200:
		b = Fixture.open_board(c)
		Fixture.put_enemy(b, c, AT).occupant.hp = 1
		var ev := Turn.resolve(b, E, c)
		if b.hero.gold < 1 or b.hero.gold > 2 or Fixture.count(ev, "drop") != 1 or not b.cells[NEXT].occupant.is_empty():
			return "a killing bump should pick up 1 to 2 gold: %d" % b.hero.gold
	b = Fixture.open_board(c)
	Fixture.put_enemy(b, c, FAR, "brute").occupant.hp = 1
	Stats.add_condition(b.cells[FAR].occupant, "burning", c.data)
	b.cells[FAR].occupant.conditions[0].fresh = false
	Turn.resolve(b, E, c)
	var left := b.cells[FAR].occupant
	return "" if left.get("id") == "coins" and left.amount >= 3 and left.amount <= 5 and b.hero.kills == 1 else "left behind: %s" % left


func test_stone_caves_in() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	b.cells[AT].modifier = "stone"
	var ev := Turn.resolve(b, E, c)
	if b.hero_at != Vector2i.ZERO or b.cells[AT].terrain != "hole" or b.cells[AT].modifier != "" or b.turn != 1:
		return "bump: %s" % [ev]
	b = Fixture.open_board(c)
	b.cells[NEXT].modifier = "stone"
	Fixture.put_enemy(b, c, FAR, "brute")
	ev = Turn.resolve(b, E, c)
	return "" if b.cells[FAR].terrain == "hole" and b.cells[FAR].occupant.is_empty() and Fixture.count(ev, "drop") == 0 and b.hero.kills == 1 else "under: %s" % [ev]


# The slide stops at the first hole ahead and fills it; what lies beyond doesn't move.
func test_holes_close() -> String:
	for gap: Vector2i in [AT, NEXT]:
		var c := _ctx()
		var b := Fixture.open_board(c)
		b.cells[gap].terrain = "hole"
		var hole := b.cells[gap].uid
		var beyond := b.cells[FAR].uid
		var ev := Turn.resolve(b, E, c)
		var uids := {}
		for h in b.cells:
			uids[b.cells[h].uid] = true
			if b.cells[h].terrain == "hole":
				return "%s: still open" % gap
		if uids.has(hole) or uids.size() != 37 or b.cells[FAR].uid != beyond or b.hero_at != AT:
			return "%s: %d hexes, hero %s" % [gap, uids.size(), b.hero_at]
		if Fixture.count(ev, "spawn") != 1 or Fixture.count(ev, "despawn") != 1:
			return "%s: one hex in, the hole out: %s" % [gap, ev]
	var c := _ctx()
	c.tunables.arrival_grace = false
	var b := Fixture.open_board(c)
	b.cells[Vector2i(1, -1)].terrain = "hole"
	Fixture.put_enemy(b, c, Vector2i(1, -2), "archer")
	return "" if Turn.shot_end(b, Vector2i(1, -2), Hex.Dir.SE, 3, c) == Vector2i(1, 1) else "a shot should fly over a hole"


func test_rotling_leaves_poison() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	Fixture.put_enemy(b, c, AT, "rotling").occupant.hp = 1
	Turn.resolve(b, E, c)
	return "" if b.cells[NEXT].modifier == "poison" and b.hero.conditions[0].id == "poisoned" else "hero %s" % b.hero


# Lit on arrival, then two turns' warning.
func test_ember_explodes() -> String:
	var c := _ctx()
	var b := Fixture.open_board(c)
	var at := Vector2i(1, -1)
	Fixture.put_enemy(b, c, at, "ember")
	var friend := Fixture.put_enemy(b, c, Vector2i(2, -2)).occupant
	b.cells[AT].terrain = "mountain"
	c.data.terrain.mountain.hits = 9
	var left := []
	for i in 3:
		for e in Turn.resolve(b, E, c):
			if e.type == "fuse":
				left.append(e.left)
	if left != [2, 1, 0] or b.hero.hp != 16 or friend.hp != 6:
		return "fuse %s, hero %d, friend %d" % [left, b.hero.hp, friend.hp]
	if b.cells[at].terrain != "hole" or not b.cells[at].occupant.is_empty():
		return "it should leave a hole"
	b = Fixture.open_board(c)
	b.hero.hp = 4
	Fixture.put_enemy(b, c, at, "ember").occupant.fuse = 1
	b.cells[AT].terrain = "mountain"
	var ev := Turn.resolve(b, E, c)
	return "" if ev[-1] == {"type": "hero_died", "cause": "blast"} else "death must come last: %s" % [ev]


# A new modifier is a row in modifiers.json and one in art.json, nothing else.
func test_sixth_modifier_is_data() -> String:
	var c := _ctx()
	c.data.modifiers.geyser = {"id": "geyser", "name": "Geyser", "cause": "steam", "spent": true, "text": "", "detail": "", "art": "mod_fire",
		"rules": [{"on": ["enter"], "effects": [{"op": "damage", "amount": 2}, {"op": "paint", "modifier": "poison"}]}]}
	var b := Fixture.open_board(c)
	b.cells[AT].modifier = "geyser"
	var foe := Fixture.put_enemy(b, c, Vector2i(2, -1)).occupant
	Turn.resolve(b, E, c)
	return "" if foe.hp == 8 and b.hero.hp == 18 else "enemy %d, hero %d" % [foe.hp, b.hero.hp]
