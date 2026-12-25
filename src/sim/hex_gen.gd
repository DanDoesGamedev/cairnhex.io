# Builds each hex that enters the board, from the spawn table for the current threat. Enemies and
# modifiers never appear next to the hero.
class_name HexGen
extends RefCounted


# Rolls the hex waiting behind the board for every step the hero could take from here.
static func roll_incoming(board: Board, ctx: Dictionary) -> void:
	board.incoming.clear()
	if ctx.tunables.movement_model != "line_shift":
		return
	for dir in 6:
		var to := Hex.neighbor(board.hero_at, dir)
		if Hex.in_board(to, board.radius):
			board.incoming[dir] = make_cell(board, MoveLineShift.followers(board.hero_at, dir, board.radius, ctx.tunables)[0], ctx, to)


# `hero_at`: where the hero will be when this hex arrives, if not where they are now.
static func make_cell(board: Board, at: Vector2i, ctx: Dictionary, hero_at := board.hero_at) -> Cell:
	var table := _table(ctx.data.spawn, board.threat)
	var cell := board.new_cell(pick(table.weights, ctx.rng.stream("spawn")))
	var near: bool = Hex.distance(at, hero_at) <= ctx.tunables.safe_spawn_radius
	var mods: RandomNumberGenerator = ctx.rng.stream("modifier")
	if mods.randf() < _modifier_chance(board, table, ctx):
		var id := pick(_modifiers(board, table), mods)
		if not near and not cell.blocks(ctx.data):
			cell.modifier = id
	var rng: RandomNumberGenerator = ctx.rng.stream("occupant")
	var roll := rng.randf()
	var enemy := enemy_chance(board, cell.terrain, ctx)
	var kind := "enemy" if roll < enemy else "pickup" if roll < enemy + table.pickup_chance else ""
	if kind != "" and not cell.blocks(ctx.data) and at != hero_at and not (near and kind == "enemy"):
		cell.occupant = _make_occupant(kind, cell.terrain, board.threat, ctx)
	if cell.has_enemy():
		cell.occupant.acted = board.turn # it waits a turn
		for id: String in ctx.data.conditions:
			var turns := Gear.rule(board.hero, "arrive:" + id)
			if turns > 0:
				Stats.add_condition(cell.occupant, id, ctx.data, turns)
	return cell


# A new modifier for a hex whose old one was used up in a match, or "". Never next to the hero, nor
# under anyone, just like hexes that slide in.
static func regrow(board: Board, at: Vector2i, ctx: Dictionary) -> String:
	var table := _table(ctx.data.spawn, board.threat)
	var mods: RandomNumberGenerator = ctx.rng.stream("modifier")
	if mods.randf() >= _modifier_chance(board, table, ctx):
		return ""
	var id := pick(_modifiers(board, table), mods)
	var cell := board.cells[at]
	var free: bool = cell.occupant.is_empty() and not cell.blocks(ctx.data) and cell.terrain != "hole"
	return id if free and Hex.distance(at, board.hero_at) > ctx.tunables.safe_spawn_radius else ""


static func _modifier_chance(board: Board, table: Dictionary, ctx: Dictionary) -> float:
	return table.modifier_chance * ctx.tunables.modifier_rate * (1.0 + Threat.total(board.threat, "modifiers", ctx.data))


# Some gear makes a kind more common.
static func _modifiers(board: Board, table: Dictionary) -> Dictionary:
	var weights: Dictionary = table.modifiers.duplicate()
	for id: String in weights:
		weights[id] *= 1.0 + Gear.rule(board.hero, "spawn:" + id) / 100.0
	return weights


# Base chance for the current threat, scaled by terrain, difficulty and how crowded the board is.
# "Crowded" compares the enemies on the board with the share this board size should hold, so an
# emptier board fills faster.
static func enemy_chance(board: Board, terrain: String, ctx: Dictionary) -> float:
	var table := _table(ctx.data.spawn, board.threat)
	var enemies := 0
	for h in board.cells:
		if board.cells[h].has_enemy():
			enemies += 1
	var hexes := 3 * board.radius * (board.radius + 1) + 1
	var crowd := clampf(hexes * table.enemy_share / maxf(enemies, 0.5), ctx.tunables.crowd_min, ctx.tunables.crowd_max)
	return table.enemy_chance * ctx.data.terrain[terrain].enemy_mult * ctx.data.difficulties[ctx.tunables.difficulty].enemy_mult * crowd * (1.0 + Threat.total(board.threat, "enemies", ctx.data))


static func _make_occupant(kind: String, terrain: String, threat: int, ctx: Dictionary) -> Dictionary:
	var rows: Dictionary = ctx.data.enemies if kind == "enemy" else ctx.data.pickups
	var weights := {}
	for row: Dictionary in rows.values():
		if row.min_threat <= threat:
			weights[row.id] = row.weight * row.get("terrain", {}).get(terrain, 1.0)
	var rng: RandomNumberGenerator = ctx.rng.stream("occupant")
	var id := pick(weights, rng)
	if kind == "pickup":
		return {"kind": kind, "id": id, "hp": int(rows[id].hp)}
	var elite := Threat.total(threat, "elite", ctx.data)
	if elite > 0.0 and (not Stats.may_be_elite(rows[id]) or rng.randf() >= elite):
		elite = 0.0
	var what := Stats.new_unit(kind, rows[id], int(Threat.total(threat, "level", ctx.data)), ctx.tunables.elite_bonus if elite > 0.0 else 0.0)
	if rows[id].traits.has("ranged"):
		what.dir = rng.randi() % 6
	return what


# The row with the highest threat_min that the current threat has reached.
static func _table(rows: Array, threat: int) -> Dictionary:
	var best: Dictionary = rows[0]
	for row: Dictionary in rows:
		if row.threat_min <= threat and row.threat_min >= best.threat_min:
			best = row
	return best


static func pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var keys := weights.keys()
	return keys[rng.rand_weighted(PackedFloat32Array(weights.values()))]
