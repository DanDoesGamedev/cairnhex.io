# Resolves one player action into a list of events. Views animate the events; tests assert on them.
# Actions: {type: "shift", dir} or {type: "hold", dir}, where dir -1 lets Hold pick the target.
# Order: player action, threat, enemies beside the hero attack, arrivals, board growth.
class_name Turn
extends RefCounted

const PICKUP_OPS := ["heal", "stat"]


static func resolve(board: Board, action: Dictionary, ctx: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if board.hero.hp <= 0:
		return ev
	var threat_before := board.threat
	if action.type == "hold":
		_hold(board, action.dir, ctx, ev)
	else:
		_shift(board, action.dir, ctx, ev)
		if ev[0].type == "blocked":
			return ev
	board.turn += 1
	if board.threat != threat_before:
		ev.append({"type": "threat", "delta": board.threat - threat_before, "total": board.threat})
	# An enemy that was bumped has already hit back this turn.
	_enemy_phase(board, ev[0].uid if ev[0].type == "bump" else -1, ctx, ev)
	if board.hero.hp <= 0:
		return ev
	var arrival := HexGen.top_up(board, ctx)
	if not arrival.is_empty():
		ev.append(arrival)
	_grow(board, ctx, ev)
	return ev


# What an action would do, worked out on a copy. New hexes and arrivals in it are the real ones,
# so callers must not show them.
static func preview(board: Board, action: Dictionary, ctx: Dictionary) -> Array[Dictionary]:
	var copy := ctx.duplicate()
	copy.rng = ctx.rng.copy()
	return resolve(Board.from_snapshot(board.snapshot()), action, copy)


static func _shift(board: Board, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var steps_through: bool = ctx.tunables.movement_model == "line_shift"
	var at := MoveLineShift.target(board, dir) if steps_through else MoveSlideAll.target(dir, ctx)
	if not Hex.in_board(at, board.radius):
		ev.append({"type": "blocked", "at": at, "dir": dir, "reason": "edge"})
		return
	var cell := board.cells[at]
	if cell.blocks(ctx.data):
		_hit_terrain(cell, at, dir, ctx, ev)
		return
	var was_empty := cell.occupant.is_empty()
	if cell.has_enemy():
		if not _strike(board, "bump", dir, at, 1.0, ctx, ev):
			return
	elif not was_empty:
		_take(board, cell, at, ctx, ev)
	board.steps += Hex.DIRS[dir]
	if not steps_through:
		ev.append_array(MoveSlideAll.slide(board, dir, ctx))
	elif was_empty and ctx.tunables.slide_on == "occupied":
		ev.append({"type": "step", "dir": dir})
		ev.append({"type": "hero_move", "from": board.hero_at, "to": at})
		board.hero_at = at
	else:
		ev.append_array(MoveLineShift.slide(board, dir, ctx))


# Breakable terrain cracks, then gives way. Either hit uses the turn.
static func _hit_terrain(cell: Cell, at: Vector2i, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var row: Dictionary = ctx.data.terrain[cell.terrain]
	if not row.has("hits"):
		ev.append({"type": "blocked", "at": at, "dir": dir, "reason": "terrain"})
		return
	cell.cracks += 1
	var cleared: bool = cell.cracks >= row.hits
	ev.append({"type": "crack", "uid": cell.uid, "at": at, "dir": dir, "terrain": row.id, "cleared": cleared})
	if cleared:
		cell.terrain = row.becomes
		cell.cracks = 0


# Stand still and hit one enemy beside the hero: the chosen one, or the weakest.
static func _hold(board: Board, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	if dir < 0:
		var lowest := INF
		for d: int in [0, 5, 4, 3, 2, 1]: # clockwise from E, so ties are predictable
			var c: Cell = board.cells.get(Hex.neighbor(board.hero_at, d))
			if c and c.has_enemy() and c.occupant.hp < lowest:
				lowest = c.occupant.hp
				dir = d
	var at := Hex.neighbor(board.hero_at, dir) if dir >= 0 else board.hero_at
	if board.cells.has(at) and board.cells[at].has_enemy():
		_strike(board, "hold", dir, at, ctx.tunables.hold_mult, ctx, ev)
	else:
		ev.append({"type": "wait"})


# The hero hits an enemy. A bumped survivor hits back at once. Returns true if it died.
static func _strike(board: Board, type: String, dir: int, at: Vector2i, mult: float, ctx: Dictionary, ev: Array[Dictionary]) -> bool:
	var cell := board.cells[at]
	var foe := cell.occupant
	var row: Dictionary = ctx.data.enemies[foe.id]
	var dealt := Combat.damage(board.hero.atk, row.armor, mult)
	foe.hp = maxi(0, foe.hp - dealt)
	var killed: bool = foe.hp == 0
	var taken := 0 if killed or type == "hold" else Combat.damage(row.atk, board.hero.armor)
	ev.append({"type": type, "dir": dir, "uid": cell.uid, "at": at, "enemy": foe.id, "dealt": dealt, "taken": taken, "hp": foe.hp})
	if killed:
		cell.occupant = {}
		board.hero.kills += 1
		ev.append({"type": "kill", "uid": cell.uid, "at": at, "enemy": foe.id})
	_hurt(board, taken, foe.id, ev)
	return killed


static func _take(board: Board, cell: Cell, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var id: String = cell.occupant.id
	var effect: Dictionary = ctx.data.pickups[id].effect
	var amount := int(effect.amount)
	if effect.op == "heal":
		amount = mini(amount, board.hero.max_hp - board.hero.hp)
		board.hero.hp += amount
	else:
		board.hero[effect.stat] += amount
	cell.occupant = {}
	ev.append({"type": "pickup", "uid": cell.uid, "at": at, "pickup": id, "op": effect.op, "amount": amount})


static func _enemy_phase(board: Board, bumped: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	for dir in 6:
		var at := Hex.neighbor(board.hero_at, dir)
		var cell: Cell = board.cells.get(at)
		if board.hero.hp <= 0 or cell == null or not cell.has_enemy() or cell.uid == bumped:
			continue
		var dealt := Combat.damage(ctx.data.enemies[cell.occupant.id].atk, board.hero.armor)
		ev.append({"type": "enemy_attack", "uid": cell.uid, "at": at, "enemy": cell.occupant.id, "dealt": dealt})
		_hurt(board, dealt, cell.occupant.id, ev)


static func _hurt(board: Board, amount: int, by: String, ev: Array[Dictionary]) -> void:
	if amount <= 0:
		return
	board.hero.hp = maxi(0, board.hero.hp - amount)
	if board.hero.hp == 0:
		ev.append({"type": "hero_died", "cause": by})


# The board gains a ring at each threat mark. These hexes don't add threat, or growth would
# set off more growth.
static func _grow(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var mark: Variant = ctx.tunables.grow_at.get(str(board.radius))
	if mark == null or board.threat < mark:
		return
	board.radius += 1
	ev.append({"type": "grow", "radius": board.radius})
	var threat := board.threat
	for h in Hex.ring(board.radius):
		board.cells[h] = HexGen.make_cell(board, h, ctx)
		ev.append(board.cells[h].spawn_event(h, Vector2i.ZERO))
	board.threat = threat
