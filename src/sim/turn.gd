# Resolves one player action into a list of events. Views animate the events; tests assert on them.
# Actions: {type:"shift", dir} or {type:"hold"} (does nothing until Stage 1).
class_name Turn
extends RefCounted


static func resolve(board: Board, action: Dictionary, ctx: Dictionary) -> Array[Dictionary]:
	if action.type != "shift":
		return []
	var threat_before := board.threat
	var ev: Array[Dictionary]
	if ctx.tunables.movement_model == "line_shift":
		ev = MoveLineShift.resolve(board, action.dir, ctx)
	else:
		ev = MoveSlideAll.resolve(board, action.dir, ctx)
	if ev[0].type == "blocked":
		return ev
	board.turn += 1
	board.steps += Hex.DIRS[action.dir]
	if board.threat != threat_before:
		ev.append({"type": "threat", "delta": board.threat - threat_before, "total": board.threat})
	return ev
