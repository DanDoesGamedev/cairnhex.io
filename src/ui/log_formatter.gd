# Turns a turn's events into one readable line, from the templates in data/strings.json.
class_name LogFormatter
extends RefCounted

const SILENT := ["shift", "move", "spawn", "despawn", "hero_move", "recentre", "hurt", "regen", "stay", "trigger", "paint", "drop", "bolt", "nudge", "flatten", "plate"]


# "" when nothing worth telling happened.
static func line(events: Array[Dictionary], data: Dictionary) -> String:
	var strings: Dictionary = data.strings
	var parts: PackedStringArray = []
	var hits := events.filter(func(e: Dictionary) -> bool: return e.type == "enemy_attack")
	var shots := events.filter(func(e: Dictionary) -> bool: return e.type == "shot" and e.dealt > 0 and e.hit == "hero")
	var blasts := {} # uid of a hex that blew up: its own death and hole go without saying
	for e in events:
		if e.type == "blast":
			blasts[e.uid] = true
		if e.type in SILENT or (e.type in ["kill", "destroy"] and blasts.has(e.uid)):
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
				if e.cause != "hero":
					key = {"shot": "kill_shot", "hole": "kill_hole"}.get(e.cause, "kill_other")
			"match":
				if e.combo > 1:
					key = "match_combo"
			"fuse":
				if e.left == 0: # the blast says it
					continue
			"condition":
				if e.uid >= 0:
					key = "condition_enemy"
			"crack":
				if e.cleared:
					key = "crack_cleared"
			"gear":
				key = "gear_" + e.op
			"loot":
				if not e.item.is_empty():
					key = "loot_named"
			"pickup":
				key = "pickup_" + e.op
		if not strings.events.has(key):
			push_error("strings.json: no text for event \"%s\"" % key)
			continue
		var words := e.duplicate()
		if e.has("enemy"):
			words.enemy = data.enemies[e.enemy].name
		if e.type == "match":
			words.name = data["terrain" if e.terrain else "modifiers"][e.id].name
		if e.type == "loot" and not e.item.is_empty():
			words.name = Items.title(e.item, data)
		if e.type == "breakpoint":
			words.merge(data.threat[e.id], true)
		if e.has("cause"):
			words.cause = cause(e.cause, data)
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


# How to name whatever hurt someone: "the Skeleton", "poison".
static func cause(id: String, data: Dictionary) -> String:
	if id == "gear":
		return data.strings.your_gear
	if data.enemies.has(id):
		return "the " + data.enemies[id].name
	for table: String in ["modifiers", "conditions", "abilities", "terrain"]:
		if data[table].has(id):
			return data[table][id].cause
	return id


static func _bump(e: Dictionary, data: Dictionary) -> String:
	var text: Dictionary = data.strings.events
	var words := {"enemy": data.enemies[e.enemy].name, "dealt": e.dealt, "taken": e.taken}
	var line: String = text.bump if e.dealt > 0 else text.bump_miss
	if e.taken > 0:
		line += " " + text.bump_back
	elif e.swings.any(func(blow: Dictionary) -> bool: return blow.by == "enemy"):
		line += " " + text.bump_back_miss
	return line.format(words)
