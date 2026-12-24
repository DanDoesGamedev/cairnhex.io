# Words and numbers for the info panel: anything on the board becomes
# {title, sub, text, hp, max, stats: [tip], tags: [tip]}, where a tip feeds a Chip and its popup.
class_name Describe
extends RefCounted


static func cell(c: Cell, data: Dictionary) -> Dictionary:
	if c.occupant.get("kind") == "enemy":
		return unit(c.occupant, data)
	var s: Dictionary = data.strings.info
	if c.occupant.get("kind") == "pickup":
		var row: Dictionary = data.pickups[c.occupant.id]
		return {"title": row.name, "sub": s.item, "text": row.text + " " + s.item_hp.format({"hp": c.occupant.hp}), "stats": [], "tags": []}
	var ground: Dictionary = data.terrain[c.terrain]
	return {"title": ground.name, "sub": s.terrain, "text": ground.text, "stats": [], "tags": []}


static func unit(u: Dictionary, data: Dictionary) -> Dictionary:
	var row := Stats.row(u, data)
	var tags: Array[Dictionary] = []
	var stats: Array[Dictionary] = []
	for kind: String in ["melee", "ranged"]:
		if fights_with(u, kind, data):
			tags.append(damage(u, kind, data))
	for stat: Dictionary in data.stats.values():
		var value := Stats.value(u, stat.id, data)
		var tip := {"icon": stat.icon, "title": stat.name, "value": "%d%s" % [value, stat.get("suffix", "")], "text": stat.text, "detail": stat.detail}
		if stat.base:
			var none: bool = stat.id == "arcana" or (stat.id == "strength" and not Stats.can_melee(u, data)) # no spells yet
			tip.grey = none or (stat.id == "perception" and Stats.weapon(u, "ranged", data).is_empty())
			if none:
				tip.value = data.strings.info.none
			stats.append(tip)
		elif value > 0 and value != stat.get("normal", 0):
			if stat.id == "armour":
				tip.color = "armour"
			tags.append(tip)
	for id: String in row.traits:
		var t: Dictionary = data.traits[id]
		var x := {"x": int(row.traits[id])}
		tags.append({"icon": t.icon, "title": t.name.format(x), "value": t.name.format(x), "text": t.text.format(x), "detail": t.detail, "color": "ui_muted"})
	tags.append_array(conditions(u, data))
	return {
		"title": row.name, "sub": data.strings.info.level.format({"level": u.level}), "text": row.text,
		"hp": u.hp, "max": Stats.max_hp(u, data), "stats": stats, "tags": tags,
	}


static func fights_with(u: Dictionary, kind: String, data: Dictionary) -> bool:
	if kind == "ranged":
		return not Stats.weapon(u, kind, data).is_empty()
	return Stats.can_melee(u, data) and Stats.trait_value(u, "pacifist", data) == 0


static func damage(u: Dictionary, kind: String, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.info
	var w := Stats.weapon(u, kind, data)
	var mods := Stats.from_conditions(u, kind, data)
	var words := {
		"weapon": w.get("name", s.fists), "damage": int(w.get("damage", 0)), "power": Stats.power(u, kind, data),
		"stat": Stats.value(u, "strength" if kind == "melee" else "perception", data),
		"mods": s.mods.format({"mods": mods}) if mods != 0 else "",
	}
	return {"icon": "sword" if kind == "melee" else "bolt", "title": s[kind].format(words), "value": str(words.power),
		"text": s[kind + "_text"], "detail": s[kind + "_detail"].format(words), "color": "spark"}


static func conditions(u: Dictionary, data: Dictionary) -> Array[Dictionary]:
	var tips: Array[Dictionary] = []
	for c: Dictionary in u.conditions:
		var row: Dictionary = data.conditions[c.id]
		var left: String = data.strings.info.turns.format({"turns": c.turns})
		tips.append({"icon": row.icon, "title": row.name, "value": str(int(c.turns)), "text": "%s %s." % [row.text, left], "detail": "", "color": "heal" if row.good else "threat"})
	return tips


static func health(u: Dictionary, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.info
	var words := {"hp": u.hp, "max": Stats.max_hp(u, data), "vitality": Stats.value(u, "vitality", data), "level": u.level}
	return {"icon": "heart", "title": s.health, "value": "%d / %d" % [words.hp, words.max], "text": s.health_text.format(words),
		"detail": s["health_big" if u.kind == "hero" else "health_small"].format(words), "color": "hp"}
