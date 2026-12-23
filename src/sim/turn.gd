# Resolves one move into a list of events. Views animate the events; tests assert on them.
# The board is paused between slides: enemies act only when it slides (tunable enemies_act_on).
# Order: the move, threat, enemies act, board growth.
class_name Turn
extends RefCounted

const PICKUP_OPS := ["heal", "stat"]


static func resolve(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if board.hero.hp <= 0:
		return ev
	var threat_before := board.threat
	_move(board, dir, ctx, ev)
	if ev[0].type == "blocked":
		return ev
	board.turn += 1
	if board.threat != threat_before:
		ev.append({"type": "threat", "delta": board.threat - threat_before, "total": board.threat})
	if board.hero.hp > 0 and (ctx.tunables.enemies_act_on == "move" or ev.any(func(e: Dictionary) -> bool: return e.type == "shift")):
		_enemies_act(board, ctx, ev)
	if board.hero.hp > 0:
		_grow(board, ctx, ev)
	return ev


# What a move would do, worked out on a copy. New hexes in it are the real ones, so callers
# must not show them.
static func preview(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var copy := ctx.duplicate()
	copy.rng = ctx.rng.copy()
	return resolve(Board.from_snapshot(board.snapshot()), dir, copy)


static func _move(board: Board, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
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
		if not _strike(board, dir, at, ctx, ev):
			return
	elif not was_empty:
		_take(board, cell, at, ctx, ev)
	board.steps += Hex.DIRS[dir]
	if not steps_through:
		ev.append_array(MoveSlideAll.slide(board, dir, ctx))
	elif was_empty and ctx.tunables.slide_on == "occupied" and not board.is_empty():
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


# The hero hits an enemy, and a survivor hits back at once. Returns true if it died.
static func _strike(board: Board, dir: int, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> bool:
	var cell := board.cells[at]
	var foe := cell.occupant
	var row: Dictionary = ctx.data.enemies[foe.id]
	var dealt := Combat.damage(board.hero.atk, row.armor)
	foe.hp = maxi(0, foe.hp - dealt)
	var killed: bool = foe.hp == 0
	var taken := 0 if killed else Combat.damage(row.atk, board.hero.armor)
	ev.append({"type": "bump", "dir": dir, "uid": cell.uid, "at": at, "enemy": foe.id, "dealt": dealt, "taken": taken, "hp": foe.hp})
	if killed:
		cell.occupant = {}
		board.hero.kills += 1
		ev.append({"type": "kill", "uid": cell.uid, "at": at, "enemy": foe.id, "by": "hero"})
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


# Every enemy that was already on the board acts once: melee beside the hero, shooters always.
static func _enemies_act(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var fresh := {}
	for e in ev:
		if e.type == "spawn":
			fresh[e.uid] = true
	for at in Hex.all_in_radius(board.radius):
		var cell := board.cells[at]
		if board.hero.hp <= 0 or not cell.has_enemy() or fresh.has(cell.uid):
			continue
		var row: Dictionary = ctx.data.enemies[cell.occupant.id]
		if row.attack == "shot":
			_shoot(board, at, row, ctx, ev)
		elif Hex.distance(at, board.hero_at) == 1:
			var dealt := Combat.damage(row.atk, board.hero.armor)
			ev.append({"type": "enemy_attack", "uid": cell.uid, "at": at, "enemy": row.id, "dealt": dealt})
			_hurt(board, dealt, row.id, ev)


# The first hex along dir that stops a shot, or the last hex on the board if nothing does.
static func shot_end(board: Board, from: Vector2i, dir: int, ctx: Dictionary) -> Vector2i:
	var at := from
	while Hex.in_board(Hex.neighbor(at, dir), board.radius):
		at = Hex.neighbor(at, dir)
		if at == board.hero_at or not board.cells[at].occupant.is_empty() or board.cells[at].blocks(ctx.data):
			break
	return at


# Shots fly straight and hit whatever comes first: hero, enemy, item or mountain. Nobody aims.
static func _shoot(board: Board, from: Vector2i, row: Dictionary, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var shooter := board.cells[from]
	var at := shot_end(board, from, shooter.occupant.dir, ctx)
	var shot := {"type": "shot", "uid": shooter.uid, "at": from, "to": at, "enemy": row.id, "hit": "", "target": -1, "dealt": 0}
	ev.append(shot)
	if at == from:
		return
	var cell := board.cells[at]
	if at == board.hero_at:
		shot.hit = "hero"
		shot.dealt = Combat.damage(row.atk, board.hero.armor)
		_hurt(board, shot.dealt, row.id, ev)
	elif not cell.occupant.is_empty():
		shot.hit = cell.occupant.kind
		shot.target = cell.uid
		shot.dealt = damage_occupant(cell, at, row.atk, ctx, ev)
	elif cell.blocks(ctx.data):
		shot.hit = "terrain"


# Harm from anything but the hero's own blow. Works on enemies and items alike; an item that
# runs out of hp shatters and its effect is lost.
static func damage_occupant(cell: Cell, at: Vector2i, atk: float, ctx: Dictionary, ev: Array[Dictionary]) -> int:
	var what := cell.occupant
	var enemy := cell.has_enemy()
	var dealt := Combat.damage(atk, ctx.data.enemies[what.id].armor if enemy else 0)
	what.hp = maxi(0, what.hp - dealt)
	ev.append({"type": "hurt", "uid": cell.uid, "at": at, "dealt": dealt, "hp": what.hp})
	if what.hp == 0:
		cell.occupant = {}
		ev.append({"type": "kill", "uid": cell.uid, "at": at, "enemy": what.id, "by": "shot"} if enemy
				else {"type": "shatter", "uid": cell.uid, "at": at, "pickup": what.id})
	return dealt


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
