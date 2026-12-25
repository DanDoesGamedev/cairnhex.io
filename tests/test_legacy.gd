# Levels, perks, what death leaves, the start of the next run, and the save.
extends RefCounted


func _hero(c: Dictionary) -> Dictionary:
	return Fixture.open_board(c).hero


func test_levels() -> String:
	var c := Fixture.ctx()
	c.data.levels = [{"level": 2, "xp": 5}, {"level": 3, "xp": 9}]
	var b := Fixture.open_board(c)
	var hp: int = b.hero.hp
	var ev: Array[Dictionary] = []
	for i in 3:
		Perks.gain(b, Stats.new_unit("enemy", c.data.enemies.walker), c, ev) # 2 each
	if b.hero.level != 2 or b.hero.xp != 1 or b.hero.picks != 1 or b.hero.hp != hp + 10:
		return "level %d, xp %d, hp %d" % [b.hero.level, b.hero.xp, b.hero.hp]
	return "" if Perks.needed(2, c.data) == 9 and Perks.needed(40, c.data) == 9 else "thresholds"


func test_flower() -> String:
	var c := Fixture.ctx()
	for run in 60:
		var hero := _hero(c)
		for pick in 8:
			hero.picks += 1
			var before: Array = []
			for size: int in [7, 5, 3, 1]:
				var ids := Perks.flower(hero, c)
				if ids.size() != size:
					return "%d perks, wanted %d (pick %d)" % [ids.size(), size, pick]
				for id: String in ids:
					if id in before or ids.count(id) > 1:
						return "%s came straight back" % id
					if not c.data.perks[id].needs.all(func(n: String) -> bool: return n in hero.perks):
						return "%s without its needs" % id
				before = ids
				if size > 1:
					Perks.reroll(hero, c)
			if Perks.can_reroll(hero, c):
				return "the last perk must be taken"
			Perks.take(hero, before[0], c.data)
	return ""


func test_reaper() -> String:
	var c := Fixture.ctx()
	var hero := _hero(c)
	if Legacy.offer(hero, c) != {"items": [], "gold": 0}:
		return "an empty blanket"
	for base: String in ["axe", "cap", "greaves", "band", "charm"]:
		hero.worn[c.data.items[base].slot] = Items.plain(base)
	hero.worn.ring.ancestral = true
	hero.gold = 100
	c.tunables.ancestral_returns = true
	for i in 200:
		var offer := Legacy.offer(hero, c)
		if offer.items.size() != 3 or offer.items.any(func(item: Dictionary) -> bool: return item.ancestral):
			return "offered %s" % [offer.items]
		if offer.gold < 25 or offer.gold > 50:
			return "offered %d gold" % offer.gold
	hero.worn[c.data.items.cap.slot].bought = true
	for i in 100:
		var items: Array = Legacy.offer(hero, c).items
		if items.size() != 3 or items.filter(func(item: Dictionary) -> bool: return item.get("bought", false)).size() != 1:
			return "the bought cap must be on offer, once"
	c.tunables.ancestral_returns = false # now even the ring is at stake
	hero.worn = {"ring": hero.worn.ring}
	return "" if Legacy.offer(hero, c).items.size() == 1 else "the ring should be on offer"


func test_start_threat() -> String:
	var c := Fixture.ctx()
	var item := Items.roll(9, 0.0, c, "rare")
	var ring := Items.plain("signet")
	var start := Items.start_threat([item, ring], c)
	var marks: Array = c.tunables.grow_at.values()
	var b := Board.generate(2, c, [item, ring], int(marks[-1]))
	if start < 3 or b.threat != start:
		return "said %d, was %d" % [start, b.threat]
	if b.radius != 2 + marks.filter(func(at: float) -> bool: return start >= at).size():
		return "radius %d at threat %d" % [b.radius, start]
	if b.hero.hp != Stats.max_hp(b.hero, c.data) or b.hero.worn.size() != 2:
		return "not dressed and healthy"
	return "" if Board.generate(2, c).threat == 1 else "bare runs start at 1"


# One ring is open to all; the others open once an earlier run got as deep as their mark.
func test_growth_unlocks() -> String:
	var c := Fixture.ctx({"grow_at": {"2": 4.0, "3": 8.0, "4": 12.0}, "grow_open": 1.0})
	for row: Array in [[0, 3], [7, 3], [8, 4], [11, 4], [12, 5], [40, 5]]:
		var b := Board.generate(2, c, [], row[0])
		if b.radius != 2:
			return "a run should start small, not at %d" % b.radius
		b.threat = 30
		for i in 5:
			b.hero.hp = 20
			b.turn = 30 * i
			Turn._grow(b, c, [] as Array[Dictionary])
		if b.radius != row[1]:
			return "best threat %d: grew to %d, not %d" % [row[0], b.radius, row[1]]
		if Board.from_snapshot(b.snapshot()).grow_at != b.grow_at:
			return "a copy forgets the marks"
	c.tunables.grow_open = 0.0
	return "" if Legacy.grow_marks(40, c).is_empty() else "0 should switch growth off"


func test_save() -> String:
	var c := Fixture.ctx()
	var item := Items.roll(6, 0.0, c, "rare")
	item.ancestral = true
	var data := SaveFile.fresh()
	data.stash.append(item)
	data.meta.gold = 12
	var back := SaveFile.parse(JSON.stringify(data), c.data)
	if back.stash != [item] or back.meta.gold != 12:
		return "round trip: %s" % [back]
	var old := {"version": 0, "items": [{"base": "axe", "affixes": [{"id": "heavy", "value": 1.0}, {"id": "gone", "value": 2}]}, {"base": "gone"}], "gold": 5}
	back = SaveFile.parse(JSON.stringify(old), c.data)
	if back.version != SaveFile.VERSION or back.stash.size() != 1 or back.stash[0].affixes != [{"id": "heavy", "value": 1}] or back.meta.gold != 5:
		return "old save: %s" % [back]
	return "" if SaveFile.parse("not json", c.data).is_empty() else "nonsense should give nothing"


func test_run_stats() -> String:
	var s := RunStats.new()
	s.add([{"type": "bump", "dealt": 5, "taken": 2}, {"type": "kill", "cause": "hero"}, {"type": "kill", "cause": "shot"},
		{"type": "hurt", "foe": true, "dealt": 3, "cause": "fire"}, {"type": "hurt", "foe": false, "dealt": 3, "cause": "fire"},
		{"type": "match", "size": 4, "combo": 2}, {"type": "hero_hurt", "dealt": 1}, {"type": "loot"}, {"type": "hero_died", "cause": "fire"}] as Array[Dictionary])
	return "" if [s.dealt, s.taken, s.kills, s.hexes, s.best_combo, s.items, s.killer] == [8, 3, 1, 4, 2, 1, "fire"] else "miscounted"
