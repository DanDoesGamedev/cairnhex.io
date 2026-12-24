# Everything a stat can tell you about a unit. The hero and enemies are the same kind of dictionary:
# {kind, id, level, hp, armour, regen, conditions, bonus}, with base values in their data row.
class_name Stats
extends RefCounted


# Each extra level adds a health point (through the health formula), a Strength and a Perception.
static func new_unit(kind: String, row: Dictionary, extra := 0, elite := 0.0) -> Dictionary:
	var level := int(row.level) + extra
	var unit := {
		"kind": kind, "id": row.id, "level": level, "hp": hp_for(int(row.stats.vitality), level, kind == "hero" or row.get("boss", false)), "armour": int(row.stats.get("armour", 0)),
		"regen": 0, # tenths of a health point saved up
		"conditions": [], # {id, turns, fresh}
		"bonus": {"strength": extra, "perception": extra} if extra > 0 else {}, # stat -> amount gained during the run
	}
	if elite > 0.0: # `elite`: the share added to its fighting stats
		unit.elite = true
		for stat: String in ["strength", "perception", "vitality"]:
			unit.bonus[stat] = int(unit.bonus.get(stat, 0)) + ceili(int(row.stats.get(stat, 0)) * elite)
		unit.hp += unit.bonus.vitality * (level if row.get("boss", false) else 1)
	return unit


# Pacifists stay humble.
static func may_be_elite(row: Dictionary) -> bool:
	return not row.traits.has("pacifist")


static func row(unit: Dictionary, data: Dictionary) -> Dictionary:
	return data["heroes" if unit.kind == "hero" else "enemies"][unit.id]


static func value(unit: Dictionary, stat: String, data: Dictionary) -> int:
	if stat == "armour":
		return unit.armour
	if stat == "strength" and not can_melee(unit, data):
		return 0
	var normal: float = data.stats[stat].get("normal", 0)
	var total := int(row(unit, data).stats.get(stat, normal)) + int(unit.bonus.get(stat, 0)) + from_conditions(unit, stat, data) + Gear.stat(unit, stat)
	return maxi(1 if stat in ["strength", "speed"] else 0, total)


static func from_conditions(unit: Dictionary, key: String, data: Dictionary) -> int:
	var total := 0
	for c: Dictionary in unit.conditions:
		total += int(data.conditions[c.id].stats.get(key, 0))
	return total


static func hp_for(vitality: int, level: int, big: bool) -> int:
	return 10 + vitality * level if big else vitality + level


static func max_hp(unit: Dictionary, data: Dictionary) -> int:
	return hp_for(value(unit, "vitality", data), unit.level, unit.kind == "hero" or row(unit, data).get("boss", false)) + Gear.stat(unit, "health")


# Without a Strength of its own, a unit can't bump or hit back.
static func can_melee(unit: Dictionary, data: Dictionary) -> bool:
	return row(unit, data).stats.has("strength")


# The weapon row for "melee" or "ranged"; empty for bare hands or no bow.
static func weapon(unit: Dictionary, kind: String, data: Dictionary) -> Dictionary:
	if kind == "melee" and unit.has("gear") and unit.gear.weapon != "":
		return data.weapons[unit.gear.weapon]
	return data.weapons.get(row(unit, data).get(kind, ""), {})


# Damage before the target's block. 0 for ranged without a weapon.
static func power(unit: Dictionary, kind: String, data: Dictionary) -> int:
	var w := weapon(unit, kind, data)
	if w.is_empty() if kind == "ranged" else not can_melee(unit, data):
		return 0
	return value(unit, "strength" if kind == "melee" else "perception", data) + int(w.get("damage", 0)) + from_conditions(unit, kind, data)


# The trait's number (1 for plain ones), or 0 without it.
static func trait_value(unit: Dictionary, id: String, data: Dictionary) -> int:
	return int(row(unit, data).traits.get(id, 0))


# Most conditions start again; those with `stacks` add up instead. turns -1: the row's own number.
static func add_condition(unit: Dictionary, id: String, data: Dictionary, turns := -1) -> void:
	var row: Dictionary = data.conditions[id]
	if turns < 0:
		turns = int(row.turns)
	for c: Dictionary in unit.conditions:
		if c.id == id:
			c.turns = mini(int(row.max), c.turns + turns) if row.get("stacks", false) else turns
			c.fresh = c.fresh or not row.has("damage") # topping up must not put off the damage
			return
	unit.conditions.append({"id": id, "turns": turns, "fresh": true})


# [condition, damage] for each that hurts this turn. Stacking ones hurt more the longer they have left.
static func condition_damage(unit: Dictionary, data: Dictionary) -> Array[Array]:
	var hits: Array[Array] = []
	for c: Dictionary in unit.conditions:
		var row: Dictionary = data.conditions[c.id]
		if row.has("damage") and not c.fresh:
			hits.append([c.id, int(row.damage) * (int(c.turns) if row.get("stacks", false) else 1)])
	return hits


# End of a turn: regen, then conditions run down. Returns the health gained.
static func tick(unit: Dictionary, data: Dictionary) -> int:
	unit.regen += value(unit, "regen", data)
	var gained := clampi(unit.regen / 10, 0, maxi(0, max_hp(unit, data) - unit.hp))
	unit.regen %= 10
	unit.hp += gained
	for c: Dictionary in unit.conditions:
		if not c.fresh:
			c.turns -= 1
		c.fresh = false
	unit.conditions = unit.conditions.filter(func(c: Dictionary) -> bool: return c.turns > 0)
	return gained
