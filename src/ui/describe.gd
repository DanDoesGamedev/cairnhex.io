# Words and numbers for the info panel: anything on the board becomes
# {title, sub, text, hp, max, stats: [tip], tags: [tip]}, where a tip feeds a Chip and its popup.
class_name Describe
extends RefCounted


static func cell(c: Cell, data: Dictionary) -> Dictionary:
	if c.occupant.get("kind") == "enemy":
		var info := unit(c.occupant, data)
		info.tags.append_array(ground_tags(c, data))
		return info
	var s: Dictionary = data.strings.info
	if c.occupant.get("kind") == "pickup":
		var row: Dictionary = data.pickups[c.occupant.id]
		var title: String = s.coins.format(c.occupant) if c.occupant.has("amount") else row.name
		return {"title": title, "sub": s.item, "text": row.text + " " + s.item_hp.format({"hp": c.occupant.hp}), "stats": [], "tags": ground_tags(c, data)}
	var ground: Dictionary = data.terrain[c.terrain]
	if c.modifier != "":
		var mod: Dictionary = data.modifiers[c.modifier]
		return {"title": mod.name, "sub": ground.name, "text": "%s %s" % [mod.text, modifier_detail(mod, data)], "stats": [], "tags": []}
	return {"title": ground.name, "sub": s.terrain, "text": ground.text, "stats": [], "tags": []}


# The modifier under whoever stands there.
static func ground_tags(c: Cell, data: Dictionary) -> Array[Dictionary]:
	if c.modifier == "":
		return []
	var mod: Dictionary = data.modifiers[c.modifier]
	return [{"icon": mod.id, "title": mod.name, "value": mod.name, "text": mod.text, "detail": modifier_detail(mod, data), "color": mod.id}]


# What it does, then what a match of it does under the current match rule.
static func modifier_detail(mod: Dictionary, data: Dictionary) -> String:
	if not mod.has("match"):
		return mod.detail
	var shape: String = data.strings.match_shapes[data.tunables.match_shape].format({"n": int(data.tunables.match_min)})
	return mod.detail + " " + data.strings.match_rule.format({"shape": shape, "effect": mod.match})


static func gold(hero: Dictionary, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.info
	return {"icon": "coin", "title": s.gold, "value": str(hero.gold), "text": s.gold_text.format(hero), "detail": s.gold_detail, "color": "treasure"}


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
	for id: String in row.get("abilities", []):
		var a: Dictionary = data.abilities[id]
		tags.append({"icon": a.icon, "title": a.name, "value": a.name, "text": a.text, "detail": a.detail, "color": "threat"})
	for id: String in u.get("perks", []):
		var k: Dictionary = data.perks[id]
		tags.append({"icon": k.icon, "title": k.name, "value": k.name, "text": perk(k, data), "detail": "", "color": "path_" + (k.path if k.path != "" else "none")})
	tags.append_array(conditions(u, data))
	return {
		"title": data.strings.info.elite.format(row) if u.get("elite", false) else row.name, "sub": data.strings.info.level.format({"level": u.level}), "text": row.text,
		"hp": u.hp, "max": Stats.max_hp(u, data), "stats": stats, "tags": tags,
	}


# {title, sub, rarity, lines: [{text, icon, special}]}; special lines change how the board works.
static func item(it: Dictionary, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.loot
	var base: Dictionary = data.items[it.base]
	var lines: Array[Dictionary] = []
	if base.has("weapon"):
		lines.append({"text": s.damage.format({"damage": int(data.weapons[base.weapon].damage)}), "icon": "sword", "special": false})
	var stats: Dictionary = base.stats.duplicate()
	var special: Array[Dictionary] = []
	for a: Dictionary in it.affixes:
		var row: Dictionary = data.affixes[a.id]
		if row.has("stat"):
			stats[row.stat] = stats.get(row.stat, 0) + a.value
		else:
			special.append({"text": String(row.text).format({"x": int(a.value)}), "icon": "star", "special": true})
	for stat: String in stats:
		lines.append(_stat_line(stat, int(stats[stat]), data))
	lines.append_array(special)
	var rarity := Items.rarity(it, data)
	var sub: String = s.sub.format({"rarity": s[rarity], "slot": data.slots[base.slot].name.to_lower(), "level": it.level})
	return {"title": Items.title(it, data), "sub": sub + (" · " + s.ancestral if it.ancestral else ""), "rarity": rarity, "lines": lines}


static func _stat_line(stat: String, amount: int, data: Dictionary) -> Dictionary:
	var words := stat_words(stat, data)
	return {"text": "%+d%s %s%s" % [amount, words.suffix, words.name, data.strings.loot.each_round if stat == "armour" else ""], "icon": words.icon, "special": false}


# For a row of stats.json, or "damage" or "health".
static func stat_words(id: String, data: Dictionary) -> Dictionary:
	if id == "damage":
		return {"name": data.strings.loot.damage_name, "suffix": "", "icon": "sword"}
	if id == "health":
		return {"name": data.strings.info.health, "suffix": "", "icon": "heart"}
	var row: Dictionary = data.stats[id]
	return {"name": row.name, "suffix": row.get("suffix", ""), "icon": row.icon}


static func perk(row: Dictionary, data: Dictionary) -> String:
	if row.has("stat"):
		return _stat_line(row.stat, int(row.value), data).text + "."
	return String(row.text).format({"x": int(row.value)})


static func level(hero: Dictionary, row: Dictionary, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.info
	var words := {"level": hero.level, "xp": hero.xp, "need": Perks.needed(hero.level, data)}
	return {"icon": "star", "title": row.name, "text": s.level_text.format(words), "detail": "%s %s" % [row.text, s.level_detail]}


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
		tips.append({"id": c.id, "icon": row.icon, "title": row.name, "value": str(int(c.turns)), "text": "%s %s." % [row.text, left], "detail": "", "color": row.get("color", "heal" if row.good else "threat")})
	return tips


static func health(u: Dictionary, data: Dictionary) -> Dictionary:
	var s: Dictionary = data.strings.info
	var words := {"hp": u.hp, "max": Stats.max_hp(u, data), "vitality": Stats.value(u, "vitality", data), "level": u.level}
	return {"icon": "heart", "title": s.health, "value": "%d / %d" % [words.hp, words.max], "text": s.health_text.format(words),
		"detail": s["health_big" if u.kind == "hero" else "health_small"].format(words), "color": "hp"}
