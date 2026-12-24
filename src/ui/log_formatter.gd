# Turns a turn's events into one readable line, from the templates in data/strings.json.
class_name LogFormatter
extends RefCounted

const SILENT := ["shift", "move", "spawn", "despawn", "hero_move", "recentre", "hurt", "regen", "stay"]


# "" when nothing worth telling happened.
static func line(events: Array[Dictionary], data: Dictionary) -> String:
	var strings: Dictionary = data.strings
	var parts: PackedStringArray = []
	var hits := events.filter(func(e: Dictionary) -> bool: return e.type == "enemy_attack")
	var shots := events.filter(func(e: Dictionary) -> bool: return e.type == "shot" and e.dealt > 0 and e.hit == "hero")
	for e in events:
		if e.type in SILENT:
			continue
		if e.type == "round" and not e.rose:
			continue
		if e.type == "blocked":
			parts.append(strings["blocked_" + e.reason])
			continue
		var key: String = e.type
		match key:
			"bump":
				if e.hp > 0: # otherwise the kill line says it
					parts.append(_bump(e, data))
				continue
			"enemy_attack":
				if e != hits[0]:
					continue
				if hits.size() > 1:
					key = "enemy_attack_many"
				if hits.all(func(hit: Dictionary) -> bool: return hit.dealt == 0):
					key += "_miss"
			"shot":
				if e.hit != "hero":
					continue
				if e.miss:
					key = "shot_hero_miss"
				elif e != shots[0]:
					continue
				else:
					key = "shot_hero_many" if shots.size() > 1 else "shot_hero"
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
		if e.has("condition"):
			words.condition = data.conditions[e.condition].name.to_lower()
		if "_many" in key:
			var all := shots if e.type == "shot" else hits
			words.count = all.size()
			words.dealt = all.reduce(func(sum: int, hit: Dictionary) -> int: return sum + hit.dealt, 0)
		parts.append(String(strings.events[key]).format(words))
	return " ".join(parts)


static func _bump(e: Dictionary, data: Dictionary) -> String:
	var text: Dictionary = data.strings.events
	var words := {"enemy": data.enemies[e.enemy].name, "dealt": e.dealt, "taken": e.taken}
	var line: String = text.bump if e.dealt > 0 else text.bump_miss
	if e.taken > 0:
		line += " " + text.bump_back
	elif e.swings.any(func(blow: Dictionary) -> bool: return blow.by == "enemy"):
		line += " " + text.bump_back_miss
	return line.format(words)
