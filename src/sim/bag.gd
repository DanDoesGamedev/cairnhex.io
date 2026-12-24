# The small grid carried during a run: hero.bag = [{item, x, y}]. Items take up room by slot (slots.json).
# Nobody has to tidy it: a new item goes in the first gap, or everything is packed again to make one.
class_name Bag
extends RefCounted


static func size_of(item: Dictionary, data: Dictionary) -> Vector2i:
	var s: Array = data.slots[data.items[item.base].slot].size
	return Vector2i(int(s[0]), int(s[1]))


static func has_room(hero: Dictionary, item: Dictionary, data: Dictionary) -> bool:
	return not _placed(hero.bag, item, data).is_empty()


# False, changing nothing, when it can't fit.
static func add(hero: Dictionary, item: Dictionary, data: Dictionary) -> bool:
	var placed := _placed(hero.bag, item, data)
	if placed.is_empty():
		return false
	hero.bag = placed
	return true


static func take(hero: Dictionary, index: int) -> Dictionary:
	return hero.bag.pop_at(index).item


static func _placed(bag: Array, item: Dictionary, data: Dictionary) -> Array:
	var all := bag.duplicate()
	if _put(all, item, data):
		return all
	var items: Array = bag.map(func(entry: Dictionary) -> Dictionary: return entry.item) + [item]
	var area := func(i: Dictionary) -> int: return size_of(i, data).x * size_of(i, data).y
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return area.call(a) > area.call(b))
	all = []
	for i: Dictionary in items:
		if not _put(all, i, data):
			return []
	return all


static func _put(bag: Array, item: Dictionary, data: Dictionary) -> bool:
	var size := size_of(item, data)
	var grid := Vector2i(int(data.tunables.bag_size[0]), int(data.tunables.bag_size[1]))
	for x in grid.x - size.x + 1: # column by column keeps weapons upright at the left
		for y in grid.y - size.y + 1:
			var room := Rect2i(x, y, size.x, size.y)
			if not bag.any(func(e: Dictionary) -> bool: return room.intersects(Rect2i(Vector2i(e.x, e.y), size_of(e.item, data)))):
				bag.append({"item": item, "x": x, "y": y})
				return true
	return false
