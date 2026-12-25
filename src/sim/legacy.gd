# What a run leaves behind: how far later boards grow, and the reaper's offer. Ancestral gear isn't part of it: it never left the stash
# (`ancestral_returns`), and what was worn was a copy.
class_name Legacy
extends RefCounted


# The part of `grow_at` a run may use. The first `grow_open` marks are open to everyone; a later one
# opens once an earlier run has reached its threat.
static func grow_marks(best_threat: int, ctx: Dictionary) -> Dictionary:
	var open := {}
	var all: Dictionary = ctx.tunables.grow_at
	for radius: String in all:
		if open.size() < int(ctx.tunables.grow_open) or (ctx.tunables.grow_open > 0 and best_threat >= all[radius]):
			open[radius] = all[radius]
	return open


# {items, gold}: a few random worn items that aren't ancestral yet, and part of the gold. If any were
# bought at the smith (`bought`), at least one of those is among them.
static func offer(hero: Dictionary, ctx: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = ctx.rng.stream("reaper")
	var worn: Array = hero.worn.values().filter(func(item: Dictionary) -> bool: return not (item.ancestral and ctx.tunables.ancestral_returns))
	var items := []
	var bought := worn.filter(func(item: Dictionary) -> bool: return item.get("bought", false))
	if not bought.is_empty():
		items.append(bought[rng.randi() % bought.size()])
		worn = worn.filter(func(item: Dictionary) -> bool: return not is_same(item, items[0]))
	while items.size() < int(ctx.tunables.reaper_items) and not worn.is_empty():
		items.append(worn.pop_at(rng.randi() % worn.size()))
	var share := rng.randi_range(int(ctx.tunables.reaper_gold[0]), int(ctx.tunables.reaper_gold[1]))
	return {"items": items, "gold": int(hero.gold) * share / 100}
