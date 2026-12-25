# Model B: the hero steps one hex and only the line behind them follows, with whatever stands on it.
# Nothing ahead ever moves. The hex the hero leaves is used up: the one behind it takes its place.
# Stepping into a hole, the hero's own hex comes along and fills it instead.
class_name MoveLineShift
extends RefCounted


static func target(board: Board, dir: int) -> Vector2i:
	return Hex.neighbor(board.hero_at, dir)


static func slide(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var from := board.hero_at
	var to := target(board, dir)
	var offset := Hex.DIRS[dir]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "line_shift"}]
	var end := to if board.cells[to].terrain == "hole" else from # the hex that goes
	var line := Hex.line(from, dir, board.radius)
	line = line.slice(0, line.find(end) + 1)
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
