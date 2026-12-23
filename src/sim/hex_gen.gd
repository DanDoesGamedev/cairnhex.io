# Builds each hex that enters the board, from the spawn table for the current threat.
class_name HexGen
extends RefCounted


static func make_cell(board: Board, ctx: Dictionary) -> Cell:
	var cell := board.new_cell(_pick(_weights(ctx.data.spawn, board.threat), ctx.rng.stream("spawn")))
	board.threat += int(ctx.tunables.threat_per_hex)
	return cell


# The row with the highest threat_min that the current threat has reached.
static func _weights(rows: Array, threat: int) -> Dictionary:
	var best: Dictionary = rows[0]
	for row: Dictionary in rows:
		if row.threat_min <= threat and row.threat_min >= best.threat_min:
			best = row
	return best.weights


static func _pick(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var keys := weights.keys()
	return keys[rng.rand_weighted(PackedFloat32Array(weights.values()))]
