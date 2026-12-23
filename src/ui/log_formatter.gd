# Turns a turn's events into one readable line, from the templates in data/strings.json.
class_name LogFormatter
extends RefCounted

const SILENT := ["step", "shift", "move", "spawn", "despawn", "hero_move", "recentre", "threat", "hurt"]


# "" when nothing worth telling happened.
static func line(events: Array[Dictionary], data: Dictionary) -> String:
	var strings: Dictionary = data.strings
	var parts: PackedStringArray = []
	var hits := events.filter(func(e: Dictionary) -> bool: return e.type == "enemy_attack")
	for e in events:
		if e.type in SILENT:
			continue
		if e.type == "blocked":
			parts.append(strings["blocked_" + e.reason])
			continue
		var key: String = e.type
		match key:
			"bump":
				if e.hp == 0:
					continue # the kill line says it
			"enemy_attack":
				if e != hits[0]:
					continue
				if hits.size() > 1:
					key = "enemy_attack_many"
			"shot":
				if e.hit != "hero":
					continue
				key = "shot_hero"
			"kill":
				if e.by == "shot":
					key = "kill_shot"
			"crack":
				if e.cleared:
					key = "crack_cleared"
			"pickup":
				key = "pickup_" + e.op
		if not strings.events.has(key):
			push_error("strings.json: no text for event \"%s\"" % key)
			continue
		var words := e.duplicate()
		if e.has("enemy"):
			words.enemy = data.enemies[e.enemy].name
		if e.has("pickup"):
			words.pickup = data.pickups[e.pickup].name
		if key == "enemy_attack_many":
			words.count = hits.size()
			words.dealt = hits.reduce(func(sum: int, hit: Dictionary) -> int: return sum + hit.dealt, 0)
		parts.append(String(strings.events[key]).format(words))
	return " ".join(parts)
