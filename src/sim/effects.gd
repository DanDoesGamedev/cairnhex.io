# What hexes, conditions and abilities do. Rows in data/ name an `op` from OPS and its numbers; a new
# modifier or ability is a new row, and only a new op needs code here.
# Every harm to a unit or item goes through this file, so deaths, drops and events are always the same.
class_name Effects
extends RefCounted

const OPS := {
	"condition": ["condition", "turns"], # whoever is on the hex gains it
	"damage": ["amount"], # everything next to the hex
	"bolt": ["amount", "reach", "jumps"], # the nearest enemy, then on to others
	"gold": ["amount"], # [least, most], for the hero
	"paint": ["modifier"], # changes the hex's modifier
	"destroy": [], # leaves a hole; whatever stood there is lost
}
# When a modifier acts. enter: the hero steps on. under: it slides under an enemy or item. bump: the
# hero bumps it or whoever stands on it. turn_end: every turn. Stage 3 adds match.
const MOMENTS := ["enter", "under", "bump", "turn_end"]


# Runs the modifier on a hex, if it has something to do now. `hero_here`: the hero is the one on it.
static func trigger(board: Board, at: Vector2i, moment: String, ctx: Dictionary, ev: Array[Dictionary], hero_here := false) -> void:
	var cell := board.cells[at]
	if cell.modifier == "":
		return
	var row: Dictionary = ctx.data.modifiers[cell.modifier]
	for rule: Dictionary in row.rules:
		if not moment in rule.on or board.hero.hp <= 0:
			continue
		ev.append({"type": "trigger", "uid": cell.uid, "at": at, "modifier": row.id})
		var before := ev.size()
		for effect: Dictionary in rule.effects:
			run(effect, board, at, row.id, ctx, ev, hero_here)
		if ev.size() == before:
			ev.pop_back() # nobody was there to feel it
		elif row.get("spent", false):
			paint(board, at, "", ev)


static func run(effect: Dictionary, board: Board, at: Vector2i, cause: String, ctx: Dictionary, ev: Array[Dictionary], hero_here := false) -> void:
	if board.hero.hp <= 0:
		return
	match String(effect.op):
		"condition":
			if hero_here or board.cells[at].has_enemy():
				afflict(board, board.hero_at if hero_here else at, effect.condition, int(effect.turns), ctx, ev)
		"damage":
			for dir in 6:
				harm(board, Hex.neighbor(at, dir), int(effect.amount), cause, ctx, ev)
		"bolt":
			_bolt(effect, board, at, cause, ctx, ev)
		"gold":
			var amount: int = ctx.rng.stream("gold").randi_range(int(effect.amount[0]), int(effect.amount[1]))
			board.hero.gold += amount
			ev.append({"type": "gold", "uid": board.cells[at].uid, "at": at, "amount": amount})
		"paint":
			paint(board, at, effect.modifier, ev)
		"destroy":
			destroy(board, at, cause, ctx, ev)


static func afflict(board: Board, at: Vector2i, id: String, turns: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var hero := at == board.hero_at
	var unit: Dictionary = board.hero if hero else board.cells[at].occupant
	Stats.add_condition(unit, id, ctx.data, turns)
	var e := {"type": "condition", "uid": -1 if hero else board.cells[at].uid, "at": at, "condition": id}
	if not hero:
		e.enemy = unit.id
	ev.append(e)


# Plain damage to whatever stands on a hex: the hero, an enemy or an item.
static func harm(board: Board, at: Vector2i, amount: int, cause: String, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	if board.hero.hp <= 0 or not board.cells.has(at):
		return
	var hero := at == board.hero_at
	var what: Dictionary = board.hero if hero else board.cells[at].occupant
	if what.is_empty():
		return
	var soaked := Combat.hurt(what, amount)
	if not hero:
		report_harm(board, at, amount, soaked, cause, ctx, ev)
		return
	ev.append({"type": "hero_hurt", "dealt": amount, "soaked": soaked, "hp": what.hp, "armour": what.armour, "cause": cause})
	check_hero(board, cause, ev)


# After damage has been dealt to an enemy or item.
static func report_harm(board: Board, at: Vector2i, dealt: int, soaked: int, cause: String, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var what := board.cells[at].occupant
	ev.append({"type": "hurt", "uid": board.cells[at].uid, "at": at, "dealt": dealt, "soaked": soaked, "hp": what.hp, "armour": what.get("armour", 0), "cause": cause})
	if what.hp == 0:
		die(board, at, cause, ctx, ev)


static func check_hero(board: Board, cause: String, ev: Array[Dictionary]) -> void:
	if board.hero.hp == 0:
		ev.append({"type": "hero_died", "cause": cause})


# Items shatter and their effect is lost. Enemies count as the hero's kill unless a stray shot did it;
# they leave gold behind and may have one last trick. Nothing is left of whoever falls (`lost`).
static func die(board: Board, at: Vector2i, cause: String, ctx: Dictionary, ev: Array[Dictionary], lost := false) -> void:
	var cell := board.cells[at]
	var what := cell.occupant
	cell.occupant = {}
	if what.kind == "pickup":
		ev.append({"type": "shatter", "uid": cell.uid, "at": at, "pickup": what.id, "cause": cause})
		return
	ev.append({"type": "kill", "uid": cell.uid, "at": at, "enemy": what.id, "cause": cause})
	if cause != "shot":
		board.hero.kills += 1
	if lost:
		return
	var row: Dictionary = ctx.data.enemies[what.id]
	for ability in abilities(what, "death", ctx.data):
		for effect: Dictionary in ability.effects:
			run(effect, board, at, ability.id, ctx, ev)
	var amount: int = ctx.rng.stream("gold").randi_range(int(row.gold[0]), int(row.gold[1]))
	if amount > 0 and cell.terrain != "hole":
		cell.occupant = {"kind": "pickup", "id": "coins", "hp": int(ctx.data.pickups.coins.hp), "amount": amount}
		ev.append({"type": "drop", "uid": cell.uid, "at": at, "occupant": cell.occupant.duplicate(), "cause": cause})


static func paint(board: Board, at: Vector2i, modifier: String, ev: Array[Dictionary]) -> void:
	var cell := board.cells[at]
	if cell.terrain != "hole" and cell.modifier != modifier:
		cell.modifier = modifier
		ev.append({"type": "paint", "uid": cell.uid, "at": at, "modifier": modifier})


# The hex under the hero never goes.
static func destroy(board: Board, at: Vector2i, cause: String, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var cell := board.cells[at]
	if at == board.hero_at or cell.terrain == "hole":
		return
	if not cell.occupant.is_empty():
		die(board, at, cause if cell.occupant.get("fuse") == 0 else "hole", ctx, ev, true)
	cell.terrain = "hole"
	cell.modifier = ""
	cell.cracks = 0
	ev.append({"type": "destroy", "uid": cell.uid, "at": at})


static func abilities(unit: Dictionary, when: String, data: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id: String in Stats.row(unit, data).get("abilities", []):
		if data.abilities[id].when == when:
			out.append(data.abilities[id])
	return out


# End of a turn, in this order: hexes, lit fuses, then conditions on the hero and on everyone else.
static func end_turn(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var all := Hex.all_in_radius(board.radius)
	for at in all:
		trigger(board, at, "turn_end", ctx, ev)
	for at in all:
		if board.cells[at].has_enemy():
			_burn_fuse(board, at, ctx, ev)
	_conditions(board, board.hero_at, ctx, ev)
	for at in all:
		if at != board.hero_at and board.cells[at].has_enemy():
			_conditions(board, at, ctx, ev)


# Lights when the hero comes close and never goes out.
static func _burn_fuse(board: Board, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var foe := board.cells[at].occupant
	for ability in abilities(foe, "fuse", ctx.data):
		if foe.has("fuse"):
			foe.fuse -= 1
		elif Hex.distance(at, board.hero_at) <= ability.reach:
			foe.fuse = int(ability.turns)
		else:
			continue
		ev.append({"type": "fuse", "uid": board.cells[at].uid, "at": at, "enemy": foe.id, "left": foe.fuse})
		if foe.fuse == 0:
			ev.append({"type": "blast", "uid": board.cells[at].uid, "at": at, "enemy": foe.id})
			for effect: Dictionary in ability.effects:
				run(effect, board, at, ability.id, ctx, ev)


static func _conditions(board: Board, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var hero := at == board.hero_at
	var unit: Dictionary = board.hero if hero else board.cells[at].occupant
	for hit in Stats.condition_damage(unit, ctx.data):
		if unit.hp > 0:
			harm(board, at, hit[1], hit[0], ctx, ev)
	if unit.hp <= 0 or board.hero.hp <= 0:
		return
	var healed := Stats.tick(unit, ctx.data)
	if healed > 0:
		ev.append({"type": "regen", "uid": -1 if hero else board.cells[at].uid, "amount": healed, "hp": unit.hp})


# Strikes the nearest enemy, the one on the hex first, then jumps on from there.
static func _bolt(effect: Dictionary, board: Board, at: Vector2i, cause: String, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var from := at
	var struck := {}
	for jump in int(effect.jumps) + 1:
		var best := Vector2i.MAX
		for h in Hex.all_in_radius(board.radius):
			if board.cells[h].has_enemy() and not struck.has(h) and Hex.distance(from, h) <= effect.reach:
				if best == Vector2i.MAX or Hex.distance(from, h) < Hex.distance(from, best):
					best = h
		if best == Vector2i.MAX:
			return
		struck[best] = true
		ev.append({"type": "bolt", "at": from, "to": best})
		harm(board, best, int(effect.amount), cause, ctx, ev)
		from = best
