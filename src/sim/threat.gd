# Threat breakpoints (threat.json): each row reached adds its effects to whatever spawns from then on.
# A row with `every` comes round again each time threat climbs that far past it.
class_name Threat
extends RefCounted

const OPS := ["level", "elite", "enemies", "modifiers"]


# The sum of one effect over every breakpoint reached.
static func total(threat: int, op: String, data: Dictionary) -> float:
	var sum := 0.0
	for row: Dictionary in data.threat.values():
		for effect: Dictionary in row.effects:
			if effect.op == op:
				sum += effect.amount * _times(row, threat)
	return sum


# The row crossed on arriving at exactly this threat, or {}.
static func crossed(threat: int, data: Dictionary) -> Dictionary:
	for row: Dictionary in data.threat.values():
		if _times(row, threat) > _times(row, threat - 1):
			return row
	return {}


# [threat, row] of the next one.
static func upcoming(threat: int, data: Dictionary) -> Array:
	for at in range(threat + 1, threat + 100):
		if not crossed(at, data).is_empty():
			return [at, crossed(at, data)]
	return []


static func _times(row: Dictionary, threat: int) -> int:
	if threat < row.at:
		return 0
	return 1 + (threat - int(row.at)) / int(row.every) if row.has("every") else 1
