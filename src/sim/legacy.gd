# What a run leaves behind: the reaper's offer. Ancestral gear isn't part of it: it never left the stash
# (`ancestral_returns`), and what was worn was a copy.
class_name Legacy
extends RefCounted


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
