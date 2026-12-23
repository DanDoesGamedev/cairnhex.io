# Model A: the hero stays at the centre and the whole board slides one step.
class_name MoveSlideAll
extends RefCounted


# "walk": the hero heads towards dir, so hexes slide the other way. "push": hexes slide along dir.
static func _slide_dir(dir: int, ctx: Dictionary) -> int:
	return dir if ctx.tunables.input_sense == "push" else Hex.opposite(dir)


# The hex that lands on the hero.
static func target(dir: int, ctx: Dictionary) -> Vector2i:
	return Hex.neighbor(Vector2i.ZERO, Hex.opposite(_slide_dir(dir, ctx)))


static func slide(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "slide_all"}]
	ev.append_array(slide_board(board, Hex.DIRS[_slide_dir(dir, ctx)], ctx))
	return ev


# Moves every cell by offset, drops the ones that leave and fills the gaps.
static func slide_board(board: Board, offset: Vector2i, ctx: Dictionary) -> Array[Dictionary]:
	var ev: Array[Dictionary] = []
	var next: Dictionary[Vector2i, Cell] = {}
	for h in board.cells:
		var c := board.cells[h]
		var to := h + offset
		if Hex.in_board(to, board.radius):
			next[to] = c
			ev.append({"type": "move", "uid": c.uid, "from": h, "to": to})
		else:
			ev.append({"type": "despawn", "uid": c.uid, "at": h, "offset": offset})
	for h in Hex.all_in_radius(board.radius):
		if not next.has(h):
			next[h] = HexGen.make_cell(board, h, ctx)
			ev.append(next[h].spawn_event(h, offset))
	board.cells = next
	return ev
