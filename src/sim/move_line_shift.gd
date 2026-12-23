# Model B: the hero steps one hex and only the line it moved along shifts with it.
class_name MoveLineShift
extends RefCounted


static func resolve(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var target := Hex.neighbor(board.hero_at, dir)
	if not Hex.in_board(target, board.radius):
		return [{"type": "blocked", "at": target, "dir": dir, "reason": "edge"}]
	if board.cells[target].blocks(ctx.data):
		return [{"type": "blocked", "at": target, "dir": dir, "reason": "terrain"}]

	var offset := Hex.DIRS[dir]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "line_shift"}]
	var line := Hex.line(board.hero_at, dir, board.radius)
	var front := board.cells[line[-1]]
	ev.append({"type": "despawn", "uid": front.uid, "at": line[-1], "offset": offset})
	for i in range(line.size() - 1, 0, -1):
		var c := board.cells[line[i - 1]]
		board.cells[line[i]] = c
		ev.append({"type": "move", "uid": c.uid, "from": line[i - 1], "to": line[i]})
	var fresh := HexGen.make_cell(board, ctx)
	board.cells[line[0]] = fresh
	ev.append({"type": "spawn", "uid": fresh.uid, "at": line[0], "offset": offset, "terrain": fresh.terrain})
	ev.append({"type": "hero_move", "from": board.hero_at, "to": target})
	board.hero_at = target

	# Optional: bring the hero back to the middle every N moves (0 = never).
	var every := int(ctx.tunables.recentre_every)
	if every > 0 and (board.turn + 1) % every == 0 and board.hero_at != Vector2i.ZERO:
		ev.append({"type": "recentre", "offset": -board.hero_at})
		ev.append_array(MoveSlideAll.slide_board(board, -board.hero_at, ctx))
		ev.append({"type": "hero_move", "from": board.hero_at, "to": Vector2i.ZERO})
		board.hero_at = Vector2i.ZERO
	return ev
