# Items: {base, level, affixes: [{id, value}], ancestral}. Bases are rows in items.json and affixes rows
# in affixes.json; only ids and rolled values are kept, so old items follow a rebalance.
class_name Items
extends RefCounted

const MOST := 2 # prefixes, and suffixes


static func plain(base: String, level := 1) -> Dictionary:
	return {"base": base, "level": level, "affixes": [], "ancestral": false}


# A found item: magic or rare (`rarity` forces one). Everything comes from the "loot" stream.
static func roll(level: int, extra_rare: float, ctx: Dictionary, rarity := "") -> Dictionary:
	var rng: RandomNumberGenerator = ctx.rng.stream("loot")
	var t: Dictionary = ctx.tunables
	var weights := {}
	for row: Dictionary in ctx.data.items.values():
		if row.level_min <= level:
			weights[row.id] = row.weight
	var item := plain(HexGen.pick(weights, rng), level)
	var rare: bool = rng.randf() < t.rare_chance + t.rare_per_level * level + extra_rare
	if rarity != "":
		rare = rarity == "rare"
	var kinds: Array = ["prefix", "suffix"]
	if rng.randi() % 2 == 0:
		kinds.reverse()
	var plan: Array = kinds.slice(0, 2 if rng.randf() < t.two_affix_chance else 1)
	if rare: # three or four
		plan = kinds + [kinds[0]] + (kinds.slice(1) if rng.randf() < t.two_affix_chance else [])
	for kind: String in plan:
		add_affix(item, kind, ctx)
	return item


# One more random prefix or suffix. False when nothing fits.
static func add_affix(item: Dictionary, kind: String, ctx: Dictionary) -> bool:
	if count(item, kind, ctx.data) >= MOST:
		return false
	var rng: RandomNumberGenerator = ctx.rng.stream("loot")
	var taken: Array = item.affixes.map(func(a: Dictionary) -> String: return a.id)
	var weights := {}
	for row: Dictionary in ctx.data.affixes.values():
		if row.kind == kind and row.level_min <= item.level and ctx.data.items[item.base].slot in row.slots and not row.id in taken:
			weights[row.id] = row.weight
	if weights.is_empty():
		return false
	var row: Dictionary = ctx.data.affixes[HexGen.pick(weights, rng)]
	var value := rng.randi_range(int(row.roll[0]), int(row.roll[1]))
	if row.grow > 0:
		value += item.level / int(row.grow)
	item.affixes.append({"id": row.id, "value": value})
	return true


static func count(item: Dictionary, kind: String, data: Dictionary) -> int:
	return item.affixes.filter(func(a: Dictionary) -> bool: return data.affixes[a.id].kind == kind).size()


# plain: no affixes. magic: up to one of each kind. rare: more.
static func rarity(item: Dictionary, data: Dictionary) -> String:
	if item.affixes.is_empty():
		return "plain"
	return "rare" if maxi(count(item, "prefix", data), count(item, "suffix", data)) > 1 else "magic"


# The first prefix and suffix name it.
static func title(item: Dictionary, data: Dictionary) -> String:
	var words := {"prefix": "", "suffix": ""}
	for a: Dictionary in item.affixes:
		var row: Dictionary = data.affixes[a.id]
		if words[row.kind] == "":
			words[row.kind] = row.name
	return " ".join([words.prefix, data.items[item.base].name, words.suffix]).strip_edges()


# How much it raises the threat a run starts at.
static func power(item: Dictionary, data: Dictionary) -> int:
	return item.affixes.size() + item.level / 5 + (1 if rarity(item, data) == "rare" else 0)


# The first threat of a run that starts with these on.
static func start_threat(items: Array, ctx: Dictionary) -> int:
	var sum := 0
	for item: Dictionary in items:
		sum += power(item, ctx.data)
	return clampi(1 + floori(sum * ctx.tunables.threat_per_power), 1, int(ctx.tunables.start_threat_max))


# From a save: whole numbers again, unknown affixes dropped. {} if the base is gone.
static func clean(raw: Variant, data: Dictionary) -> Dictionary:
	if not raw is Dictionary or not data.items.has(raw.get("base")):
		return {}
	var item := plain(raw.base, int(raw.get("level", 1)))
	item.ancestral = bool(raw.get("ancestral", false))
	for a: Variant in raw.get("affixes", []):
		if a is Dictionary and data.affixes.has(a.get("id")):
			item.affixes.append({"id": a.id, "value": int(a.get("value", 1))})
	return item


# Whether something drops, by its row in drops.json. Finds wait in hero.finds for the player to choose.
# Previews only tell of certain ones, and never what they are.
static func drop(source: String, board: Board, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var row: Dictionary = ctx.data.drops[source]
	var item := {}
	if ctx.get("expect", false):
		if row.chance < 1.0:
			return
	else:
		if ctx.rng.stream("loot").randf() >= row.chance * (ctx.tunables.drop_rate if row.chance < 1.0 else 1.0):
			return
		item = roll(board.threat, row.rare, ctx)
		board.hero.finds.append(item)
	ev.append({"type": "loot", "uid": board.cells[at].uid, "at": at, "item": item})
