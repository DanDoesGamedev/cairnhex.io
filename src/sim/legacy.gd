# What a run leaves behind: the reaper's offer. Gear brought from the stash is at stake like the rest,
# unless `ancestral_returns` is on: then it never left the stash, and what was worn was a copy.
class_name Legacy
extends RefCounted


# {items, gold}: a few random worn items, and part of the gold.
static func offer(hero: Dictionary, ctx: Dictionary) -> Dictionary:
	var rng: RandomNumberGenerator = ctx.rng.stream("reaper")
	var worn: Array = hero.worn.values().filter(func(item: Dictionary) -> bool: return not (item.ancestral and ctx.tunables.ancestral_returns))
	var items := []
	while items.size() < int(ctx.tunables.reaper_items) and not worn.is_empty():
		items.append(worn.pop_at(rng.randi() % worn.size()))
	var share := rng.randi_range(int(ctx.tunables.reaper_gold[0]), int(ctx.tunables.reaper_gold[1]))
	return {"items": items, "gold": int(hero.gold) * share / 100}
