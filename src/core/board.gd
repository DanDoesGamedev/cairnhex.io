# Pure board state: no nodes. Views follow cells by uid.
class_name Board
extends RefCounted

var radius: int
var cells: Dictionary[Vector2i, Cell] = {}
var hero_at := Vector2i.ZERO # stays at ZERO in slide_all
var steps := Vector2i.ZERO # sum of directions taken; drives the 4-direction zig-zag
var hero := {} # hp, max_hp, atk, armor, kills
var turn := 0
var threat := 0
# Owned by the board (not static) so the same seed and inputs always give the same events.
var next_uid := 1


static func generate(board_radius: int, ctx: Dictionary) -> Board:
	var b := Board.new()
	b.radius = board_radius
	var row: Dictionary = ctx.data.heroes.bladebound
	b.hero = {"hp": int(row.hp), "max_hp": int(row.hp), "atk": int(row.atk), "armor": int(row.armor), "kills": 0}
	for h in Hex.all_in_radius(board_radius):
		b.cells[h] = b.new_cell("floor") if h == Vector2i.ZERO else HexGen.make_cell(b, h, ctx)
	b.threat = 0 # only hexes that enter during play count
	return b


func new_cell(terrain: String) -> Cell:
	var c := Cell.new(next_uid, terrain)
	next_uid += 1
	return c


# Nobody and nothing on it but the hero.
func is_empty() -> bool:
	for h in cells:
		if not cells[h].occupant.is_empty():
			return false
	return true


func snapshot() -> Dictionary:
	var cs := {}
	for h in cells:
		cs[h] = cells[h].snapshot()
	return {
		"radius": radius, "cells": cs, "hero_at": hero_at, "steps": steps, "hero": hero.duplicate(),
		"turn": turn, "threat": threat, "next_uid": next_uid,
	}


static func from_snapshot(s: Dictionary) -> Board:
	var b := Board.new()
	b.radius = s.radius
	b.hero_at = s.hero_at
	b.steps = s.steps
	b.hero = s.hero.duplicate()
	b.turn = s.turn
	b.threat = s.threat
	b.next_uid = s.next_uid
	for h: Vector2i in s.cells:
		b.cells[h] = Cell.from_snapshot(s.cells[h])
	return b
