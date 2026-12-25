# Model B: the hero steps one hex and only the line behind them follows, with whatever stands on it.
# Nothing ahead ever moves. The hex the hero leaves is used up: the one behind it takes its place.
# Stepping into a hole, the hero's own hex comes along and fills it instead.
# With the board's edge right behind the hero, the line along that edge follows instead.
class_name MoveLineShift
extends RefCounted


static func target(board: Board, dir: int) -> Vector2i:
	return Hex.neighbor(board.hero_at, dir)


# Which way hexes slide on a step from `from`: along `dir`, or along the edge if nothing is behind (`edge_slide`).
# Stepping straight out of a corner both edges lie ahead, so neither moves.
static func pull(from: Vector2i, dir: int, radius: int, tunables: Dictionary) -> int:
	for side: int in [dir, (dir + 1) % 6, (dir + 5) % 6] if tunables.edge_slide else [dir]:
		if Hex.in_board(Hex.neighbor(from, Hex.opposite(side)), radius):
			return side
	return dir


# The hexes that follow the hero, from the edge up to the one the hero leaves. A new hex enters at the first.
static func followers(from: Vector2i, dir: int, radius: int, tunables: Dictionary) -> Array[Vector2i]:
	var line := Hex.line(from, pull(from, dir, radius, tunables), radius)
	return line.slice(0, line.find(from) + 1)


static func slide(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var from := board.hero_at
	var to := target(board, dir)
	var offset := Hex.DIRS[pull(from, dir, board.radius, ctx.tunables)]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "line_shift"}]
	var line := followers(from, dir, board.radius, ctx.tunables)
	if board.cells[to].terrain == "hole":
		line.append(to)
	var end := line[-1] # the hex that goes
	ev.append({"type": "despawn", "uid": board.cells[end].uid, "at": end, "offset": Vector2i.ZERO})
	for i in range(line.size() - 1, 0, -1):
		var c := board.cells[line[i - 1]]
		board.cells[line[i]] = c
		ev.append({"type": "move", "uid": c.uid, "from": line[i - 1], "to": line[i]})
	board.hero_at = to
	var fresh: Cell = board.incoming[dir] if board.incoming.has(dir) else HexGen.make_cell(board, line[0], ctx)
	if fresh.has_enemy():
		fresh.occupant.acted = board.turn # it waits a turn
	board.cells[line[0]] = fresh
	ev.append(fresh.spawn_event(line[0], offset))
	ev.append({"type": "hero_move", "from": from, "to": to})

	# Optional: bring the hero back to the middle every N turns (0 = never).
	var every := int(ctx.tunables.recentre_every)
	if every > 0 and board.turn % every == 0 and board.hero_at != Vector2i.ZERO:
		var home := board.hero_at
		board.hero_at = Vector2i.ZERO
		ev.append({"type": "recentre", "offset": -home})
		ev.append_array(MoveSlideAll.slide_board(board, -home, ctx))
		ev.append({"type": "hero_move", "from": home, "to": Vector2i.ZERO})
	return ev
