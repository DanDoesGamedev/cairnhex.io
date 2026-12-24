# Reads and checks every data/*.json plus art/art.json. No nodes, so tests can use it directly.
class_name DataLoader
extends RefCounted

const REQUIRED := {
	"terrain": ["id", "name", "text", "blocks", "enemy_mult", "art"],
	"spawn": ["threat_min", "weights", "enemy_chance", "enemy_share", "pickup_chance", "modifier_chance", "modifiers"],
	"heroes": ["id", "name", "text", "level", "stats", "traits", "art"],
	"enemies": ["id", "name", "text", "level", "stats", "traits", "gold", "xp", "min_threat", "weight", "terrain", "art"],
	"stats": ["id", "name", "base", "icon", "text", "detail"],
	"traits": ["id", "name", "icon", "text", "detail"],
	"weapons": ["id", "name", "kind", "damage"],
	"conditions": ["id", "name", "good", "icon", "turns", "text", "stats"],
	"modifiers": ["id", "name", "text", "detail", "cause", "rules", "art"],
	"abilities": ["id", "name", "text", "detail", "cause", "icon", "when", "effects"],
	"difficulties": ["id", "name", "enemy_mult"],
	"pickups": ["id", "name", "text", "hp", "min_threat", "weight", "effect", "art"],
	"slots": ["id", "name", "size", "shape"],
	"items": ["id", "name", "slot", "level_min", "weight", "stats", "art"],
	"affixes": ["id", "name", "kind", "slots", "level_min", "weight", "roll", "grow"],
	"drops": ["id", "chance", "rare"],
	"threat": ["id", "at", "name", "icon", "text", "effects"],
	"levels": ["level", "xp"],
	"perks": ["id", "path", "name", "icon", "value", "needs"],
	"dev_actions": ["id", "label", "type"],
}
const ART_REQUIRED := ["id", "painter", "palette", "params"]

var tables := {} # file stem -> Dictionary (rows keyed by id) or Array (rows without ids)
var art := {} # {palette, fonts, rows keyed by id}
var errors: PackedStringArray = []


func load_all(dir := "res://data", art_file := "res://art/art.json") -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".json"):
			var stem := f.get_basename()
			tables[stem] = _index(f, _parse(dir.path_join(f)), REQUIRED.get(stem, []))
	for stem: String in ["tunables", "strings"] + REQUIRED.keys():
		if not tables.has(stem):
			errors.append("%s.json: file is missing" % stem)
	var raw: Variant = _parse(art_file)
	if raw is Dictionary and raw.has_all(["palette", "fonts", "rows"]):
		art = raw
		art.rows = _index("art.json", raw.rows, ART_REQUIRED)
	else:
		errors.append("art.json: needs palette, fonts and rows")
	if errors.is_empty():
		_check_links()


func _parse(path: String) -> Variant:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		errors.append("%s line %d: %s" % [path.get_file(), json.get_error_line() + 1, json.get_error_message()])
		return null
	return json.data


# Rows with ids become a Dictionary keyed by id; anything else is returned as it is.
func _index(file: String, raw: Variant, required: Array) -> Variant:
	if not raw is Array:
		if raw != null and not required.is_empty():
			errors.append("%s: must be a list of rows" % file)
		return raw if raw != null else {}
	var by_id := {}
	for i: int in raw.size():
		var row: Variant = raw[i]
		if not row is Dictionary:
			errors.append("%s row %d: must be an object" % [file, i])
			continue
		for key: String in required:
			if not row.has(key):
				errors.append("%s row %d (%s): missing \"%s\"" % [file, i, row.get("id", "no id"), key])
		if row.has("id"):
			if by_id.has(row.id):
				errors.append("%s row %d: duplicate id \"%s\"" % [file, i, row.id])
			by_id[row.id] = row
	return raw if by_id.is_empty() else by_id


func _check_links() -> void:
	for stem: String in ["terrain", "heroes", "enemies", "pickups", "modifiers", "items"]:
		for row: Dictionary in tables[stem].values():
			if not art.rows.has(row.art):
				errors.append("%s.json (%s): art \"%s\" is not in art.json" % [stem, row.id, row.art])
	for stem: String in ["heroes", "enemies"]:
		for row: Dictionary in tables[stem].values():
			_check_unit(stem, row)
	for stem: String in ["modifiers", "terrain"]:
		for row: Dictionary in tables[stem].values():
			for rule: Dictionary in row.get("rules", []):
				for moment: String in rule.on:
					if not moment in Effects.MOMENTS:
						errors.append("%s.json (%s): \"on\" must be one of %s" % [stem, row.id, ", ".join(Effects.MOMENTS)])
				_check_effects(stem, row.id, rule.effects)
	if not tables.tunables.get("match_shape") in Matches.SHAPES:
		errors.append("tunables.json: match_shape must be one of %s" % ", ".join(Matches.SHAPES))
	for row: Dictionary in tables.abilities.values():
		_check_effects("abilities", row.id, row.effects)
	for row: Dictionary in tables.weapons.values():
		if row.has("inflicts") and not tables.conditions.has(row.inflicts):
			errors.append("weapons.json (%s): condition \"%s\" is not in conditions.json" % [row.id, row.inflicts])
	for row: Dictionary in tables.terrain.values():
		if row.has("hits") and not tables.terrain.has(row.get("becomes")):
			errors.append("terrain.json (%s): \"becomes\" must name a terrain" % row.id)
	for row: Dictionary in tables.pickups.values():
		if not row.effect.get("op") in Turn.PICKUP_OPS:
			errors.append("pickups.json (%s): effect op must be one of %s" % [row.id, ", ".join(Turn.PICKUP_OPS)])
		if row.effect.has("condition") and not tables.conditions.has(row.effect.condition):
			errors.append("pickups.json (%s): condition \"%s\" is not in conditions.json" % [row.id, row.effect.condition])
	_check_gear()
	for i: int in tables.spawn.size():
		for id: String in tables.spawn[i].weights:
			if not tables.terrain.has(id):
				errors.append("spawn.json row %d: terrain \"%s\" is not in terrain.json" % [i, id])
		for id: String in tables.spawn[i].modifiers:
			if not tables.modifiers.has(id):
				errors.append("spawn.json row %d: modifier \"%s\" is not in modifiers.json" % [i, id])


func _check_gear() -> void:
	for row: Dictionary in tables.items.values():
		if not tables.slots.has(row.slot):
			errors.append("items.json (%s): slot \"%s\" is not in slots.json" % [row.id, row.slot])
		if row.slot == "weapon" and tables.weapons.get(row.get("weapon"), {}).get("kind") != "melee":
			errors.append("items.json (%s): \"weapon\" must be a melee row in weapons.json" % row.id)
		for id: String in row.stats:
			if id != "health" and not tables.stats.has(id):
				errors.append("items.json (%s): stat \"%s\" is not in stats.json" % [row.id, id])
	for row: Dictionary in tables.affixes.values():
		_check_boon("affixes", row)
		if not row.kind in ["prefix", "suffix"]:
			errors.append("affixes.json (%s): kind must be prefix or suffix" % row.id)
		for id: String in row.slots:
			if not tables.slots.has(id):
				errors.append("affixes.json (%s): slot \"%s\" is not in slots.json" % [row.id, id])
	for row: Dictionary in tables.perks.values():
		_check_boon("perks", row)
		for id: String in row.needs:
			if not tables.perks.has(id):
				errors.append("perks.json (%s): needs \"%s\", which is not a perk" % [row.id, id])
	for id: String in ["kill", "elite", "chest"]:
		if not tables.drops.has(id):
			errors.append("drops.json: needs a \"%s\" row" % id)
	for row: Dictionary in tables.threat.values():
		for effect: Dictionary in row.effects:
			if not effect.get("op") in Threat.OPS:
				errors.append("threat.json (%s): effect op must be one of %s" % [row.id, ", ".join(Threat.OPS)])


# An affix or perk: exactly one of stat, rule and hook, and words for all but stats.
func _check_boon(stem: String, row: Dictionary) -> void:
	var kinds := ["stat", "rule", "hook"].filter(func(k: String) -> bool: return row.has(k))
	var wrong := ""
	if kinds.size() != 1:
		wrong = "needs one of stat, rule or hook"
	elif row.has("stat"):
		wrong = "" if row.stat == "health" or tables.stats.has(row.stat) else "stat \"%s\" is not in stats.json" % row.stat
	elif not row.has("text"):
		wrong = "needs text"
	elif row.has("rule"):
		var parts: PackedStringArray = row.rule.split(":")
		if not Gear.RULES.has(parts[0]) or (parts.size() > 1 and not tables[Gear.RULES[parts[0]]].has(parts[1])):
			wrong = "rule \"%s\" is not known" % row.rule
	elif not row.hook.get("on") in Gear.MOMENTS or not row.hook.get("op") in Gear.OPS:
		wrong = "hook needs \"on\" from %s and \"op\" from %s" % [", ".join(Gear.MOMENTS), ", ".join(Gear.OPS)]
	elif row.hook.op == "condition" and not tables.conditions.has(row.hook.get("condition")):
		wrong = "hook needs a condition from conditions.json"
	elif row.hook.has("id") and not tables.modifiers.has(row.hook.id):
		wrong = "hook id \"%s\" is not in modifiers.json" % row.hook.id
	if wrong != "":
		errors.append("%s.json (%s): %s" % [stem, row.id, wrong])


func _check_effects(stem: String, id: String, effects: Array) -> void:
	for effect: Dictionary in effects:
		var op := str(effect.get("op"))
		if not Effects.OPS.has(op):
			errors.append("%s.json (%s): effect op must be one of %s" % [stem, id, ", ".join(Effects.OPS.keys())])
			continue
		for key: String in Effects.OPS[op]:
			if not effect.has(key):
				errors.append("%s.json (%s): %s needs \"%s\"" % [stem, id, op, key])
		if op == "condition" and not tables.conditions.has(effect.get("condition")):
			errors.append("%s.json (%s): condition \"%s\" is not in conditions.json" % [stem, id, effect.get("condition")])
		if op == "loot" and not tables.drops.has(effect.get("source")):
			errors.append("%s.json (%s): source \"%s\" is not in drops.json" % [stem, id, effect.get("source")])
		if op == "paint" and not tables.modifiers.has(effect.get("modifier")):
			errors.append("%s.json (%s): modifier \"%s\" is not in modifiers.json" % [stem, id, effect.get("modifier")])


func _check_unit(stem: String, row: Dictionary) -> void:
	for id: String in row.stats:
		if not tables.stats.has(id):
			errors.append("%s.json (%s): stat \"%s\" is not in stats.json" % [stem, row.id, id])
	for id: String in tables.stats:
		if tables.stats[id].base and id != "strength" and not row.stats.has(id):
			errors.append("%s.json (%s): missing stat \"%s\"" % [stem, row.id, id])
	if not row.stats.has("strength") and (row.has("melee") or (row.traits.has("aggressive") and not row.traits.has("ranged"))):
		errors.append("%s.json (%s): needs Strength to fight hand to hand" % [stem, row.id])
	for id: String in row.traits:
		if not tables.traits.has(id):
			errors.append("%s.json (%s): trait \"%s\" is not in traits.json" % [stem, row.id, id])
	for id: String in row.get("abilities", []):
		if not tables.abilities.has(id):
			errors.append("%s.json (%s): ability \"%s\" is not in abilities.json" % [stem, row.id, id])
	for kind: String in ["melee", "ranged"]:
		if row.has(kind) and tables.weapons.get(row[kind], {}).get("kind") != kind:
			errors.append("%s.json (%s): \"%s\" is not a %s weapon in weapons.json" % [stem, row.id, row[kind], kind])
