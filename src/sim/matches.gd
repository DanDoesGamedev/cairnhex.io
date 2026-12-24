# Finds hexes that match and sets them off, one group at a time, until nothing matches any more.
# What counts as a match is `match_shape` in data/tunables.json; what it does is the `match` rule on the
# modifier's row (or the terrain's, when `match_scope` lets plain ground match too).
class_name Matches
extends RefCounted

# trio: any `match_min` or more touching. triangle: three that all touch each other. line: `match_min`
# or more in a straight row. flower: one hex and all six around it. either: line or flower.
const SHAPES := ["trio", "triangle", "line", "flower", "either"]


# Every group on the board, as {id, terrain, cells}. Groups of one kind that touch count as one.
static func find(board: Board, ctx: Dictionary) -> Array[Dictionary]:
	var kinds := {} # hex -> [id, is it terrain]
	var all := Hex.all_in_radius(board.radius)
	var wild := {} # hexes that count as any kind
	for at in all:
		var kind := _kind(board.cells[at], ctx)
		if not kind.is_empty():
			kinds[at] = kind
			if not kind[1] and Gear.rule(board.hero, "wild:" + kind[0]) > 0:
				wild[at] = kind
	if wild.is_empty():
		return _groups(all, kinds, ctx)
	var out: Array[Dictionary] = []
	var seen := []
	for kind: Array in kinds.values():
		if kind in seen:
			continue
		seen.append(kind)
		var as_kind := {}
		for at: Vector2i in kinds:
			if kinds[at] == kind or wild.has(at):
				as_kind[at] = kind
		for group in _groups(all, as_kind, ctx):
			if group.cells.any(func(at: Vector2i) -> bool: return kinds[at] == kind):
				out.append(group)
	return out


static func _groups(all: Array[Vector2i], kinds: Dictionary, ctx: Dictionary) -> Array[Dictionary]:
	var least := maxi(2, int(ctx.tunables.match_min))
	var part := {} # hexes that belong to the shape
	for at in all:
		if kinds.has(at) and _fits(String(ctx.tunables.match_shape), at, kinds, least):
			part[at] = true
	var groups: Array[Dictionary] = []
	for at in all:
		if not part.has(at):
			continue
		var cells: Array[Vector2i] = [at]
		part.erase(at)
		for cell in cells: # grows as neighbours join
			for dir in 6:
				var next := Hex.neighbor(cell, dir)
				if part.has(next) and kinds[next] == kinds[at]:
					part.erase(next)
					cells.append(next)
		if cells.size() >= (least if ctx.tunables.match_shape == "trio" else 3):
			groups.append({"id": kinds[at][0], "terrain": kinds[at][1], "cells": cells})
	return groups


# After each match the board is searched again, as its effects may have changed it. Every further match
# in the same turn raises the combo, and so does one within `combo_window` turns of the last.
static func resolve(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var hero := board.hero
	if board.turn - hero.match_turn > ctx.tunables.combo_window:
		hero.combo = 0
	for i in int(ctx.tunables.cascade_max):
		if hero.hp <= 0:
			return
		var groups := find(board, ctx)
		if groups.is_empty():
			return
		hero.combo = mini(hero.combo + 1, int(ctx.tunables.cascade_max))
		hero.match_turn = board.turn
		hero.matches += 1
		hero.best_combo = maxi(hero.best_combo, hero.combo)
		_set_off(board, groups[0], hero.combo, ctx, ev)


# Keeps matches the player had no hand in off a new board or ring. Only `fresh` hexes change.
static func break_up(board: Board, fresh: Array[Vector2i], ctx: Dictionary) -> void:
	var changed := true
	while changed:
		changed = false
		for group in find(board, ctx):
			for at: Vector2i in group.cells:
				if at in fresh:
					_clear(board.cells[at], group.terrain)
					changed = true
					break


static func _kind(cell: Cell, ctx: Dictionary) -> Array:
	if cell.modifier != "":
		return [cell.modifier, false] if _rule(ctx.data.modifiers[cell.modifier]) else []
	if ctx.tunables.match_scope == "terrain_too" and _rule(ctx.data.terrain[cell.terrain]):
		return [cell.terrain, true]
	return []


static func _rule(row: Dictionary) -> bool:
	return row.get("rules", []).any(func(rule: Dictionary) -> bool: return "match" in rule.on)


static func _fits(shape: String, at: Vector2i, kinds: Dictionary, least: int) -> bool:
	match shape:
		"triangle":
			return range(6).any(func(dir: int) -> bool:
				return _same(at, Hex.neighbor(at, dir), kinds) and _same(at, Hex.neighbor(at, (dir + 1) % 6), kinds))
		"line":
			return range(3).any(func(dir: int) -> bool:
				return 1 + _run(at, dir, kinds) + _run(at, Hex.opposite(dir), kinds) >= least)
		"flower":
			return _is_centre(at, kinds) or range(6).any(func(dir: int) -> bool:
				return _same(at, Hex.neighbor(at, dir), kinds) and _is_centre(Hex.neighbor(at, dir), kinds))
		"either":
			return _fits("line", at, kinds, least) or _fits("flower", at, kinds, least)
	return true # trio: size is checked once the group is known


static func _same(a: Vector2i, b: Vector2i, kinds: Dictionary) -> bool:
	return kinds.has(b) and kinds[a] == kinds[b]


static func _run(at: Vector2i, dir: int, kinds: Dictionary) -> int:
	var n := 0
	while _same(at, at + Hex.DIRS[dir] * (n + 1), kinds):
		n += 1
	return n


static func _is_centre(at: Vector2i, kinds: Dictionary) -> bool:
	return range(6).all(func(dir: int) -> bool: return _same(at, Hex.neighbor(at, dir), kinds))


static func _set_off(board: Board, group: Dictionary, combo: int, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var t: Dictionary = ctx.tunables
	var cells: Array[Vector2i] = group.cells
	ev.append({"type": "match", "id": group.id, "terrain": group.terrain, "cells": cells, "size": cells.size(), "combo": combo})
	_use_up(board, group, ctx, ev)
	var over := cells.size() - maxi(2, int(t.match_min))
	var scale: float = (1.0 + t.match_size_bonus * maxi(0, over)) * (1.0 + t.combo_step * (combo - 1))
	var row: Dictionary = ctx.data["terrain" if group.terrain else "modifiers"][group.id]
	for again in 1 + Gear.rule(board.hero, "repeat:" + group.id):
		for rule: Dictionary in row.rules:
			if "match" in rule.on:
				for effect: Dictionary in rule.effects:
					Effects.run_match(effect, board, cells, group.id, scale, ctx, ev)
	Gear.react(board, "match", cells[0], ctx, ev, group.id)
	if t.match_refill == "regrow" and board.hero.hp > 0:
		for at in cells:
			var id := HexGen.regrow(board, at, ctx)
			if id != "":
				Effects.paint(board, at, id, ev)


# With `match_leaves` on "one", the matched hex nearest the hero stays as it is.
static func _use_up(board: Board, group: Dictionary, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var gone: Array[Vector2i] = group.cells.duplicate()
	if ctx.tunables.match_leaves == "one":
		var near := gone[0]
		for at in gone:
			if Hex.distance(at, board.hero_at) < Hex.distance(near, board.hero_at):
				near = at
		gone.erase(near)
	for at in gone:
		var cell := board.cells[at]
		_clear(cell, group.terrain)
		if group.terrain:
			ev.append({"type": "flatten", "uid": cell.uid, "at": at, "terrain": cell.terrain})
		else:
			ev.append({"type": "paint", "uid": cell.uid, "at": at, "modifier": ""})


static func _clear(cell: Cell, terrain: bool) -> void:
	if terrain:
		cell.terrain = "floor"
	else:
		cell.modifier = ""
