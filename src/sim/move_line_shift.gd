# Model B: the hero steps one hex and the line it moved along shifts with it.
# Hexes behind the hero bring along whatever stands on them. Hexes ahead slide out from under it, so
# nothing is ever pushed off the board. The slide stops at the first hole ahead and fills it.
class_name MoveLineShift
extends RefCounted


static func target(board: Board, dir: int) -> Vector2i:
	return Hex.neighbor(board.hero_at, dir)


static func slide(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var from := board.hero_at
	var offset := Hex.DIRS[dir]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "line_shift"}]
	var line := Hex.line(from, dir, board.radius)
	for i in range(line.find(from) + 1, line.size()):
		if board.cells[line[i]].terrain == "hole":
			line = line.slice(0, i + 1)
			break
	var into_hole := board.cells[line[-1]].terrain == "hole"
	var stays := {} # hex ahead -> [uid of the ground that leaves it, occupant]
	for at in line.slice(line.find(from) + 1):
		var c := board.cells[at]
		if not c.occupant.is_empty():
			stays[at] = [c.uid, c.occupant]
			c.occupant = {}
	ev.append({"type": "despawn", "uid": board.cells[line[-1]].uid, "at": line[-1], "offset": Vector2i.ZERO if into_hole else offset})
	for i in range(line.size() - 1, 0, -1):
		var c := board.cells[line[i - 1]]
		board.cells[line[i]] = c
		ev.append({"type": "move", "uid": c.uid, "from": line[i - 1], "to": line[i]})
	board.hero_at = target(board, dir)
	for at: Vector2i in stays:
		board.cells[at].occupant = stays[at][1]
		ev.append({"type": "stay", "uid": stays[at][0], "to_uid": board.cells[at].uid, "at": at})
	var fresh: Cell = board.incoming[dir] if board.incoming.has(dir) else HexGen.make_cell(board, line[0], ctx)
	if fresh.has_enemy():
		fresh.occupant.acted = board.turn # it waits a turn
	board.cells[line[0]] = fresh
	ev.append(board.cells[line[0]].spawn_event(line[0], offset))
	ev.append({"type": "hero_move", "from": from, "to": board.hero_at})
	for at: Vector2i in stays:
		_settle(board, at, ctx, ev)

	# Optional: bring the hero back to the middle every N turns (0 = never).
	var every := int(ctx.tunables.recentre_every)
	if every > 0 and board.turn % every == 0 and board.hero_at != Vector2i.ZERO:
		var home := board.hero_at
		board.hero_at = Vector2i.ZERO
		ev.append({"type": "recentre", "offset": -home})
		ev.append_array(MoveSlideAll.slide_board(board, -home, ctx))
		ev.append({"type": "hero_move", "from": home, "to": Vector2i.ZERO})
	return ev


# What the ground does to whoever it slid under. A mountain breaks down, so nobody ends up inside one.
static func _settle(board: Board, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var cell := board.cells[at]
	if cell.occupant.is_empty(): # a bolt further up the line got there first
		return
	if ctx.data.terrain[cell.terrain].blocks:
		cell.terrain = ctx.data.terrain[cell.terrain].get("becomes", "floor")
		cell.cracks = 0
		ev.append({"type": "crumble", "uid": cell.uid, "at": at, "terrain": cell.terrain})
	Effects.trigger(board, at, "under", ctx, ev)
