# Experience, levels and the perk flower. hero.picks counts perks still to be chosen; hero.flower is the
# offer on the table: {ids, rerolls}.
class_name Perks
extends RefCounted


# Experience still needed at this level; past the table's end the last row repeats.
static func needed(level: int, data: Dictionary) -> int:
	return int(data.levels[clampi(level - 1, 0, data.levels.size() - 1)].xp)


static func gain(board: Board, foe: Dictionary, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var hero := board.hero
	var row: Dictionary = ctx.data.enemies[foe.id]
	var worth: int = int(row.xp) * (3 if foe.get("elite", false) else 1)
	hero.xp += roundi(worth * ctx.tunables.xp_rate)
	while hero.xp >= needed(hero.level, ctx.data):
		hero.xp -= needed(hero.level, ctx.data)
		level_up(hero, ctx.data)
		ev.append({"type": "level_up", "level": hero.level})


# More health, by the usual formula, and a perk to pick.
static func level_up(hero: Dictionary, data: Dictionary) -> void:
	var before := Stats.max_hp(hero, data)
	hero.level += 1
	hero.hp += Stats.max_hp(hero, data) - before
	hero.picks += 1


# The offer for the next pick, dealing a new one if need be.
static func flower(hero: Dictionary, ctx: Dictionary) -> Array:
	if hero.flower.is_empty():
		hero.flower = {"ids": _deal(hero, _size(0, ctx), [], ctx), "rerolls": 0}
	return hero.flower.ids


static func can_reroll(hero: Dictionary, ctx: Dictionary) -> bool:
	return hero.flower.rerolls + 1 < ctx.tunables.perk_flower.size()


# A smaller flower, without the perks just turned down.
static func reroll(hero: Dictionary, ctx: Dictionary) -> void:
	var step: int = hero.flower.rerolls + 1
	hero.flower = {"ids": _deal(hero, _size(step, ctx), hero.flower.ids, ctx), "rerolls": step}


static func take(hero: Dictionary, id: String, data: Dictionary) -> void:
	hero.perks.append(id)
	hero.picks -= 1
	hero.flower = {}
	Gear.refresh(hero, data)


static func _size(step: int, ctx: Dictionary) -> int:
	return int(ctx.tunables.perk_flower[step])


# Perks whose needs are met, leaning towards paths already begun.
static func _deal(hero: Dictionary, size: int, not_these: Array, ctx: Dictionary) -> Array:
	var weights := {}
	for row: Dictionary in ctx.data.perks.values():
		var known: bool = row.id in hero.perks and not row.get("repeat", false)
		if not known and not row.id in not_these and row.needs.all(func(id: String) -> bool: return id in hero.perks):
			weights[row.id] = 1.0 if row.path == "" else ctx.tunables.perk_path_lean * (1.5 if not row.needs.is_empty() else 1.0)
	var out := []
	while out.size() < size and not weights.is_empty():
		out.append(HexGen.pick(weights, ctx.rng.stream("perks")))
		weights.erase(out[-1])
	return out
