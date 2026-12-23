# Builds each hex that enters the board, from the spawn table for the current threat.
class_name HexGen
extends RefCounted


static func make_cell(board: Board, at: Vector2i, ctx: Dictionary) -> Cell:
	var table := _table(ctx.data.spawn, board.threat)
	var cell := board.new_cell(_pick(table.weights, ctx.rng.stream("spawn")))
	var kind := _pick(table.occupants, ctx.rng.stream("occupant"))
	if kind != "none" and not cell.blocks(ctx.data) and _is_safe(board, at, kind, ctx):
		cell.occupant = make_occupant(kind, board.threat, ctx)
	board.threat += int(ctx.tunables.threat_per_hex)
	return cell


static func make_occupant(kind: String, threat: int, ctx: Dictionary) -> Dictionary:
	var rows: Dictionary = ctx.data.enemies if kind == "enemy" else ctx.data.pickups
	var weights := {}
	for row: Dictionary in rows.values():
		if row.min_threat <= threat:
			weights[row.id] = row.weight
	var id := _pick(weights, ctx.rng.stream("occupant"))
	return {"kind": kind, "id": id, "hp": int(rows[id].hp)} if kind == "enemy" else {"kind": kind, "id": id}


# Something wanders in at the rim when the board runs low, so there is always a way to go on:
# only kills and pickups bring in new hexes. Returns the event, or {} if nothing came.
static func top_up(board: Board, ctx: Dictionary) -> Dictionary:
	var filled := 0
	var rim: Array[Vector2i] = []
	var inside: Array[Vector2i] = []
	for h in board.cells:
		var c := board.cells[h]
		if not c.occupant.is_empty():
			filled += 1
		elif not c.blocks(ctx.data) and _is_safe(board, h, "enemy", ctx):
			(rim if Hex.distance(h, Vector2i.ZERO) == board.radius else inside).append(h)
	var free := rim if not rim.is_empty() else inside
	if filled >= ceili(board.cells.size() * ctx.tunables.min_filled) or free.is_empty():
		return {}
	var rng: RandomNumberGenerator = ctx.rng.stream("occupant")
	var at := free[rng.randi() % free.size()]
	var kinds: Dictionary = _table(ctx.data.spawn, board.threat).occupants.duplicate()
	kinds.erase("none")
	var cell := board.cells[at]
	cell.occupant = make_occupant(_pick(kinds, rng), board.threat, ctx)
	return {"type": "arrive", "uid": cell.uid, "at": at, "occupant": cell.occupant.duplicate()}


# Enemies never appear next to the hero.
static func _is_safe(board: Board, at: Vector2i, kind: String, ctx: Dictionary) -> bool:
	return at != board.hero_at and (kind != "enemy" or Hex.distance(at, board.hero_at) > ctx.tunables.safe_spawn_radius)


# The row with the highest threat_min that the current threat has reached.
static func _table(rows: Array, threat: int) -> Dictionary:
	var best: Dictionary = rows[0]
	for row: Dictionary in rows:
		if row.threat_min <= threat and row.threat_min >= best.threat_min:
			best = row
	return best


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var keys := weights.keys()
	return keys[rng.rand_weighted(PackedFloat32Array(weights.values()))]
