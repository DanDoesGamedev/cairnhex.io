# Pure board state: no nodes. Views follow cells by uid.
class_name Board
extends RefCounted

var radius: int
var cells: Dictionary[Vector2i, Cell] = {}
var hero_at := Vector2i.ZERO # stays at ZERO in slide_all
var steps := Vector2i.ZERO # sum of directions taken; drives the 4-direction zig-zag
var hero := {} # a Stats unit, plus kills
var turn := 0
var grow_at := {} # radius: the threat at which it grows by one. Only the marks open to this run
var threat := 1 # goes up by one each round
# The hex that slides in next for each direction, so the player can be shown it. line_shift only.
var incoming: Dictionary[int, Cell] = {}
# Owned by the board (not static) so the same seed and inputs always give the same events.
var next_uid := 1


# `worn`: items brought along. They set the threat it starts at, and so how far the board has grown.
# `best_threat`: the deepest earlier run, which decides how far the board may grow.
static func generate(board_radius: int, ctx: Dictionary, worn: Array = [], best_threat := 0) -> Board:
	var b := Board.new()
	b.radius = board_radius
	b.threat = Items.start_threat(worn, ctx)
	b.grow_at = Legacy.grow_marks(best_threat, ctx)
	while b.threat >= b.grow_at.get(str(b.radius), INF):
		b.radius += 1
	b.hero = Stats.new_unit("hero", ctx.data.heroes.bladebound)
	b.hero.kills = 0
	b.hero.gold = 0
	b.hero.merge({"matches": 0, "combo": 0, "best_combo": 0, "match_turn": 0})
	b.hero.merge({"worn": {}, "bag": [], "finds": [], "perks": [], "picks": 0, "flower": {}, "xp": 0, "reacting": false})
	for item: Dictionary in worn:
		b.hero.worn[ctx.data.items[item.base].slot] = item.duplicate(true)
	Gear.refresh(b.hero, ctx.data)
	b.hero.hp = Stats.max_hp(b.hero, ctx.data)
	b.hero.armour += Gear.stat(b.hero, "armour")
	var all := Hex.all_in_radius(b.radius)
	for h in all:
		b.cells[h] = b.new_cell("floor") if h == Vector2i.ZERO else HexGen.make_cell(b, h, ctx)
	Matches.break_up(b, all, ctx)
	HexGen.roll_incoming(b, ctx)
	return b


func new_cell(terrain: String) -> Cell:
	var c := Cell.new(next_uid, terrain)
	next_uid += 1
	return c


func snapshot() -> Dictionary:
	var cs := {}
	for h in cells:
		cs[h] = cells[h].snapshot()
	var next := {}
	for dir in incoming:
		next[dir] = incoming[dir].snapshot()
	return {
		"radius": radius, "cells": cs, "hero_at": hero_at, "steps": steps, "hero": hero.duplicate(true),
		"turn": turn, "threat": threat, "next_uid": next_uid, "incoming": next, "grow_at": grow_at.duplicate(),
	}


static func from_snapshot(s: Dictionary) -> Board:
	var b := Board.new()
	b.radius = s.radius
	b.hero_at = s.hero_at
	b.steps = s.steps
	b.hero = s.hero.duplicate(true)
	b.turn = s.turn
	b.threat = s.threat
	b.next_uid = s.next_uid
	b.grow_at = s.grow_at.duplicate()
	for h: Vector2i in s.cells:
		b.cells[h] = Cell.from_snapshot(s.cells[h])
	for dir: int in s.incoming:
		b.incoming[dir] = Cell.from_snapshot(s.incoming[dir])
	return b
