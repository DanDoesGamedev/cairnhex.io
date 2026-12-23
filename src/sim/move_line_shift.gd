# Model B: the hero steps one hex and the line it moved along shifts with it.
class_name MoveLineShift
extends RefCounted


static func target(board: Board, dir: int) -> Vector2i:
	return Hex.neighbor(board.hero_at, dir)


static func slide(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var from := board.hero_at
	var offset := Hex.DIRS[dir]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "line_shift"}]
	var line := Hex.line(from, dir, board.radius)
	ev.append({"type": "despawn", "uid": board.cells[line[-1]].uid, "at": line[-1], "offset": offset})
	for i in range(line.size() - 1, 0, -1):
		var c := board.cells[line[i - 1]]
		board.cells[line[i]] = c
		ev.append({"type": "move", "uid": c.uid, "from": line[i - 1], "to": line[i]})
	board.hero_at = target(board, dir)
	board.cells[line[0]] = HexGen.make_cell(board, line[0], ctx)
	ev.append(board.cells[line[0]].spawn_event(line[0], offset))
	ev.append({"type": "hero_move", "from": from, "to": board.hero_at})

	# Optional: bring the hero back to the middle every N turns (0 = never).
	var every := int(ctx.tunables.recentre_every)
	if every > 0 and (board.turn + 1) % every == 0 and board.hero_at != Vector2i.ZERO:
		var home := board.hero_at
		board.hero_at = Vector2i.ZERO
		ev.append({"type": "recentre", "offset": -home})
		ev.append_array(MoveSlideAll.slide_board(board, -home, ctx))
		ev.append({"type": "hero_move", "from": home, "to": Vector2i.ZERO})
	return ev
