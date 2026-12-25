# Resolves one turn (one move) into a list of events. Views animate the events; tests assert on them.
# Order: faster enemies act, the hero moves (bump, pickup, the hex stepped on, the slide, what slid
# under whom), matches go off, the other enemies act, Effects.end_turn, then the round, threat, growth and new incoming hexes.
class_name Turn
extends RefCounted

const PICKUP_OPS := ["heal", "stat", "armour", "gold", "loot"]


static func resolve(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	if board.hero.hp <= 0:
		return ev
	var at := _target(board, dir, ctx)
	if not Hex.in_board(at, board.radius):
		return [{"type": "blocked", "at": at, "dir": dir, "reason": "edge"}]
	if board.cells[at].has_enemy() and not Stats.can_melee(board.hero, ctx.data):
		return [{"type": "blocked", "at": at, "dir": dir, "reason": "no_strength"}]
	if board.cells[at].blocks(ctx.data) and not _breaks(board.cells[at], ctx):
		return [{"type": "blocked", "at": at, "dir": dir, "reason": "terrain"}]
	board.turn += 1
	var was := [board.hero_at, board.radius]
	_note_reach(board, ctx)
	_enemies_act(board, true, ctx, ev)
	if board.hero.hp > 0:
		_move(board, at, dir, ctx, ev)
	Matches.resolve(board, ctx, ev)
	if board.hero.hp > 0:
		_enemies_act(board, false, ctx, ev)
	if board.hero.hp > 0:
		_end_turn(board, ctx, ev)
	if was != [board.hero_at, board.radius]: # until the hero moves, the same hexes stay in line
		HexGen.roll_incoming(board, ctx)
	return ev


# What a move would do, worked out on a copy, with every possible hit landing. In line_shift the hex it
# brings in is the real one, from board.incoming. A new ring is real too: callers must not show that.
static func preview(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var copy := ctx.duplicate()
	copy.rng = ctx.rng.copy()
	copy.expect = true
	return resolve(Board.from_snapshot(board.snapshot()), dir, copy)


# What an enemy will do to the hero if nothing changes: {} or {kind: "melee"} or
# {kind: "ranged", dir, to}, where `to` is the hero's hex.
static func intent(board: Board, at: Vector2i, ctx: Dictionary) -> Dictionary:
	var foe := board.cells[at].occupant
	if foe.get("kind") != "enemy":
		return {}
	var aggressive := Stats.trait_value(foe, "aggressive", ctx.data) > 0
	var reach := Stats.trait_value(foe, "ranged", ctx.data)
	if reach == 0:
		return {"kind": "melee"} if aggressive and Stats.can_melee(foe, ctx.data) and Hex.distance(at, board.hero_at) == 1 else {}
	for dir: int in range(6) if aggressive else [foe.dir]:
		if shot_end(board, at, dir, reach, ctx) == board.hero_at:
			return {"kind": "ranged", "dir": dir, "to": board.hero_at}
	return {}


# The first hex along dir that stops a shot, or the last one in reach if nothing does.
static func shot_end(board: Board, from: Vector2i, dir: int, reach: int, ctx: Dictionary) -> Vector2i:
	var at := from
	for i in reach:
		if not Hex.in_board(Hex.neighbor(at, dir), board.radius):
			break
		at = Hex.neighbor(at, dir)
		if at == board.hero_at or not board.cells[at].occupant.is_empty() or board.cells[at].blocks(ctx.data):
			break
	return at


# Marks every enemy that could already hit the hero. Only those may do so this turn: walking up to an
# enemy, or into its line of fire, is free. Marks live on the unit, because its hex can slide away.
static func _note_reach(board: Board, ctx: Dictionary) -> void:
	for at in board.cells:
		if not intent(board, at, ctx).is_empty():
			board.cells[at].occupant.ready = board.turn


static func _may_hit(board: Board, foe: Dictionary, ctx: Dictionary) -> bool:
	return not ctx.tunables.arrival_grace or foe.get("ready") == board.turn


# Nobody attacks twice in a turn, hitting back included, and whoever slid in this turn waits.
static func _has_acted(board: Board, foe: Dictionary) -> bool:
	return foe.get("acted") == board.turn


static func _target(board: Board, dir: int, ctx: Dictionary) -> Vector2i:
	return MoveLineShift.target(board, dir) if ctx.tunables.movement_model == "line_shift" else MoveSlideAll.target(dir, ctx)


static func _move(board: Board, at: Vector2i, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var cell := board.cells[at]
	if cell.blocks(ctx.data):
		_hit_terrain(board, at, dir, ctx, ev)
		return
	if cell.has_enemy():
		if not _strike(board, dir, at, ctx, ev):
			return
	if not cell.occupant.is_empty(): # gold from the enemy that just died, too
		_take(board, cell, at, ctx, ev)
	Effects.trigger(board, at, "enter", ctx, ev, true)
	if board.hero.hp <= 0:
		return
	board.steps += Hex.DIRS[dir]
	if ctx.tunables.movement_model == "line_shift":
		ev.append_array(MoveLineShift.slide(board, dir, ctx))
	else:
		ev.append_array(MoveSlideAll.slide(board, dir, ctx))


# Whether a hex in the way gives in to bumping.
static func _breaks(cell: Cell, ctx: Dictionary) -> bool:
	if ctx.data.terrain[cell.terrain].blocks:
		return ctx.data.terrain[cell.terrain].has("hits")
	return ctx.data.modifiers[cell.modifier].rules.any(func(rule: Dictionary) -> bool: return "bump" in rule.on)


# Breakable terrain cracks, then gives way; a blocking modifier does its own thing. Either uses the turn.
static func _hit_terrain(board: Board, at: Vector2i, dir: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var cell := board.cells[at]
	var row: Dictionary = ctx.data.terrain[cell.terrain]
	if not row.blocks:
		ev.append({"type": "nudge", "at": at, "dir": dir})
		Effects.trigger(board, at, "bump", ctx, ev)
		Gear.react(board, "crack", at, ctx, ev)
		return
	cell.cracks += 1
	var cleared: bool = cell.cracks >= row.hits
	ev.append({"type": "crack", "uid": cell.uid, "at": at, "dir": dir, "terrain": row.id, "cleared": cleared})
	if cleared:
		cell.terrain = row.becomes
		cell.cracks = 0
	Gear.react(board, "crack", at, ctx, ev)


# The hero hits first and a survivor hits back; whoever is twice as fast goes again.
# Then the hex under the enemy has its say. Returns true if the enemy died.
static func _strike(board: Board, dir: int, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> bool:
	var cell := board.cells[at]
	var foe := cell.occupant
	var hero := board.hero
	var bump := {"type": "bump", "dir": dir, "uid": cell.uid, "at": at, "enemy": foe.id, "dealt": 0, "taken": 0, "hp": foe.hp, "swings": []}
	ev.append(bump)
	var fights := Stats.can_melee(foe, ctx.data) and Stats.trait_value(foe, "pacifist", ctx.data) == 0
	var answers := 0 if _has_acted(board, foe) or not fights else Combat.swings(foe, hero, ctx.data)
	if answers > 0:
		foe.acted = board.turn
	for i in 2:
		if i < Combat.swings(hero, foe, ctx.data) and hero.hp > 0 and foe.hp > 0:
			var blow := Combat.swing(hero, foe, Stats.power(hero, "melee", ctx.data), ctx)
			bump.swings.append(blow)
			bump.dealt += blow.dealt
			bump.hp = foe.hp
		if i < answers and foe.hp > 0 and hero.hp > 0:
			bump.swings.append(_swing_at_hero(board, foe, "melee", ctx, ev))
			bump.taken += bump.swings[-1].dealt
	if foe.hp == 0:
		Effects.die(board, at, "hero", ctx, ev)
	Effects.check_hero(board, foe.id, ev)
	if foe.hp > 0 and bump.dealt > 0:
		Gear.react(board, "hit", at, ctx, ev)
	if foe.hp > 0 and bump.taken > 0:
		Gear.react(board, "struck", at, ctx, ev)
	if foe.hp > 0 and hero.hp > 0:
		Effects.trigger(board, at, "bump", ctx, ev)
	return foe.hp == 0


static func _swing_at_hero(board: Board, foe: Dictionary, kind: String, ctx: Dictionary, ev: Array[Dictionary]) -> Dictionary:
	var blow := Combat.swing(foe, board.hero, Stats.power(foe, kind, ctx.data), ctx)
	var inflicts: String = Stats.weapon(foe, kind, ctx.data).get("inflicts", "")
	if inflicts != "" and not blow.miss and board.hero.hp > 0:
		Effects.afflict(board, board.hero_at, inflicts, -1, ctx, ev)
	return blow


static func _take(board: Board, cell: Cell, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var id: String = cell.occupant.id
	var effect: Dictionary = ctx.data.pickups[id].effect
	var amount := int(cell.occupant.get("amount", effect.amount))
	var hero := board.hero
	match String(effect.op):
		"heal":
			amount = mini(amount, Stats.max_hp(hero, ctx.data) - hero.hp)
			hero.hp += amount
		"armour":
			hero.armour += amount
		"gold":
			amount = Gear.more_gold(hero, amount)
			hero.gold += amount
		"stat":
			hero.bonus[effect.stat] = int(hero.bonus.get(effect.stat, 0)) + amount
	cell.occupant = {}
	ev.append({"type": "pickup", "uid": cell.uid, "at": at, "pickup": id, "op": effect.op, "amount": amount})
	if effect.op == "loot":
		Items.drop(id, board, at, ctx, ev)
	if effect.has("condition"):
		Effects.afflict(board, board.hero_at, effect.condition, -1, ctx, ev)


# Fastest first. `early` picks the enemies faster than the hero, who act before the move.
static func _enemies_act(board: Board, early: bool, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var pace := Stats.value(board.hero, "speed", ctx.data)
	var order: Array[Array] = []
	for at in Hex.all_in_radius(board.radius):
		var cell := board.cells[at]
		if cell.has_enemy() and not _has_acted(board, cell.occupant):
			var speed := Stats.value(cell.occupant, "speed", ctx.data)
			if (speed > pace) == early:
				order.append([-speed, order.size(), at])
	order.sort()
	for entry in order:
		var at: Vector2i = entry[2]
		var cell := board.cells[at]
		if board.hero.hp <= 0 or not cell.has_enemy(): # a stray shot may have killed it
			continue
		var foe := cell.occupant
		var plan := intent(board, at, ctx)
		var reach := Stats.trait_value(foe, "ranged", ctx.data)
		if plan.get("kind") == "melee":
			if not _may_hit(board, foe, ctx):
				continue
			foe.acted = board.turn
			_attack(board, cell, at, ctx, ev)
		elif reach > 0:
			if not plan.is_empty() and not _may_hit(board, foe, ctx):
				continue
			if Stats.trait_value(foe, "aggressive", ctx.data) > 0 and not _hero_in_line(board, at, reach, foe):
				continue
			foe.acted = board.turn
			_shoot(board, at, reach, ctx, ev)


# Turns an aiming shooter to face the hero. False when the hero is out of line or out of reach.
static func _hero_in_line(board: Board, at: Vector2i, reach: int, foe: Dictionary) -> bool:
	for dir in 6:
		for i in range(1, reach + 1):
			if at + Hex.DIRS[dir] * i == board.hero_at:
				foe.dir = dir
				return true
	return false


static func _attack(board: Board, cell: Cell, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var foe := cell.occupant
	var attack := {"type": "enemy_attack", "uid": cell.uid, "at": at, "enemy": foe.id, "dealt": 0, "swings": []}
	ev.append(attack)
	for i in Combat.swings(foe, board.hero, ctx.data):
		if board.hero.hp > 0:
			attack.swings.append(_swing_at_hero(board, foe, "melee", ctx, ev))
			attack.dealt += attack.swings[-1].dealt
	Effects.check_hero(board, foe.id, ev)
	if attack.dealt > 0:
		Gear.react(board, "struck", at, ctx, ev)


# Shots fly straight and hit whatever comes first: hero, enemy, item or mountain.
static func _shoot(board: Board, from: Vector2i, reach: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var shooter := board.cells[from]
	var foe := shooter.occupant
	var at := shot_end(board, from, foe.dir, reach, ctx)
	var shot := {"type": "shot", "uid": shooter.uid, "at": from, "to": at, "dir": foe.dir, "enemy": foe.id, "hit": "", "target": -1, "dealt": 0, "miss": false}
	ev.append(shot)
	if at == from:
		return
	var cell := board.cells[at]
	if at == board.hero_at:
		shot.hit = "hero"
		var blow := _swing_at_hero(board, foe, "ranged", ctx, ev)
		shot.merge({"dealt": blow.dealt, "soaked": blow.soaked, "armour": blow.armour, "miss": blow.miss}, true)
		Effects.check_hero(board, foe.id, ev)
		if blow.dealt > 0:
			Gear.react(board, "struck", from, ctx, ev)
	elif not cell.occupant.is_empty():
		shot.hit = cell.occupant.kind
		shot.target = cell.uid
		if cell.has_enemy():
			var blow := Combat.swing(foe, cell.occupant, Stats.power(foe, "ranged", ctx.data), ctx)
			shot.merge({"dealt": blow.dealt, "miss": blow.miss}, true)
			if not blow.miss:
				Effects.report_harm(board, at, blow.dealt, blow.soaked, "shot", ctx, ev)
		else:
			shot.dealt = Stats.power(foe, "ranged", ctx.data)
			Effects.harm(board, at, shot.dealt, "shot", ctx, ev)
	elif cell.blocks(ctx.data):
		shot.hit = "terrain"


static func _end_turn(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	Effects.end_turn(board, ctx, ev)
	if board.hero.hp <= 0:
		return
	if board.turn % int(ctx.tunables.round_turns) == 0:
		var done := board.turn / int(ctx.tunables.round_turns)
		var rose := done % int(ctx.tunables.rounds_per_threat) == 0
		if rose:
			board.threat += 1
		ev.append({"type": "round", "round": done + 1, "threat": board.threat, "rose": rose})
		var mark := Threat.crossed(board.threat, ctx.data) if rose else {}
		if not mark.is_empty():
			ev.append({"type": "breakpoint", "id": mark.id, "threat": board.threat})
		Gear.new_round(board, ctx, ev)
	_grow(board, ctx, ev)


# The board gains a ring at each threat mark open to this run.
static func _grow(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var mark: Variant = board.grow_at.get(str(board.radius))
	if mark == null or board.threat < mark:
		return
	board.radius += 1
	ev.append({"type": "grow", "radius": board.radius})
	var ring := Hex.ring(board.radius)
	for h in ring:
		board.cells[h] = HexGen.make_cell(board, h, ctx)
	Matches.break_up(board, ring, ctx)
	for h in ring:
		ev.append(board.cells[h].spawn_event(h, Vector2i.ZERO))
