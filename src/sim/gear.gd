# What worn items and perks add up to. Both kinds of row carry one of:
#   stat: a row in stats.json, plus an amount; or "health", which is flat, because Vitality is multiplied
#         by the level. Armour from gear is topped up every round.
#   rule: changes how the board works (RULES), read where it matters through Gear.rule().
#   hook: {on, id, op}: does something when a moment (MOMENTS) comes up.
# The sums sit in hero.gear, so nothing is worked out twice and previews copy them with the hero.
class_name Gear
extends RefCounted

const MOMENTS := ["match", "hit", "struck", "kill", "crack", "round"]
const OPS := ["heal", "armour", "strike", "burst", "bolt", "condition"]
# gold: % more. The rest name what they are about, as in "wild:lightning".
const RULES := {"gold": "", "wild": "modifiers", "repeat": "modifiers", "spawn": "modifiers", "arrive": "conditions", "extend": "conditions"}


# Call after anything worn or learned changes.
static func refresh(hero: Dictionary, data: Dictionary) -> void:
	var sum := {"stats": {}, "rules": {}, "hooks": [], "weapon": ""}
	for slot: String in hero.worn:
		var item: Dictionary = hero.worn[slot]
		var base: Dictionary = data.items[item.base]
		sum.weapon = base.get("weapon", sum.weapon)
		for stat: String in base.stats:
			_count(sum.stats, stat, int(base.stats[stat]))
		for affix: Dictionary in item.affixes:
			_add(sum, data.affixes[affix.id], int(affix.value), Items.title(item, data))
	for id: String in hero.perks:
		_add(sum, data.perks[id], int(data.perks[id].value), data.perks[id].name)
	hero.gear = sum
	hero.hp = mini(hero.hp, Stats.max_hp(hero, data))


static func _add(sum: Dictionary, row: Dictionary, value: int, from: String) -> void:
	if row.has("stat"):
		_count(sum.stats, row.stat, value)
	elif row.has("rule"):
		_count(sum.rules, row.rule, value)
	else:
		sum.hooks.append(row.hook.merged({"amount": value, "from": from}))


static func _count(into: Dictionary, key: String, value: int) -> void:
	into[key] = into.get(key, 0) + value


static func stat(unit: Dictionary, id: String) -> int:
	return unit.gear.stats.get(id, 0) if unit.has("gear") else 0


static func rule(hero: Dictionary, id: String) -> int:
	return hero.gear.rules.get(id, 0) if hero.has("gear") else 0


static func more_gold(hero: Dictionary, amount: int) -> int:
	return roundi(amount * (1.0 + rule(hero, "gold") / 100.0))


# Puts an item on and returns what it replaces ({} for nothing).
static func wear(hero: Dictionary, item: Dictionary, data: Dictionary) -> Dictionary:
	var slot: String = data.items[item.base].slot
	var old: Dictionary = hero.worn.get(slot, {})
	hero.worn[slot] = item
	refresh(hero, data)
	return old


# How the hero's numbers would change: [[stat id or "damage" or "health", change]].
static func compare(hero: Dictionary, item: Dictionary, data: Dictionary) -> Array[Array]:
	var after := hero.duplicate(true)
	wear(after, item, data)
	var out: Array[Array] = []
	var change := Stats.power(after, "melee", data) - Stats.power(hero, "melee", data)
	if change != 0:
		out.append(["damage", change])
	change = Stats.max_hp(after, data) - Stats.max_hp(hero, data)
	if change != 0:
		out.append(["health", change])
	for id: String in data.stats:
		if id in ["strength", "vitality"]: # shown as damage and health
			continue
		change = stat(after, id) - stat(hero, id)
		if change != 0:
			out.append([id, change])
	return out


# Runs every hook waiting for `moment`. `at`: the hex it is about; `id`: which modifier matched.
# What a hook does never sets off another hook, so they can't chase each other for ever.
static func react(board: Board, moment: String, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary], id := "") -> void:
	var hero := board.hero
	if not hero.has("gear") or hero.reacting:
		return
	hero.reacting = true
	for hook: Dictionary in hero.gear.hooks:
		if hero.hp > 0 and hook.on == moment and hook.get("id", id) == id:
			_run(hook, board, at, ctx, ev)
	hero.reacting = false


static func _run(hook: Dictionary, board: Board, at: Vector2i, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var hero := board.hero
	var amount: int = hook.amount
	var told := {"type": "gear", "from": hook.from, "op": hook.op, "amount": amount}
	var foe: bool = board.cells[at].has_enemy() and board.cells[at].occupant.hp > 0
	match String(hook.op):
		"heal":
			told.amount = mini(amount, Stats.max_hp(hero, ctx.data) - hero.hp)
			if told.amount > 0:
				hero.hp += told.amount
				ev.append(told)
				ev.append({"type": "regen", "uid": -1, "amount": told.amount, "hp": hero.hp})
		"armour":
			ev.append(told)
			plate(hero, amount, ev)
		"strike":
			if foe:
				ev.append(told)
				Effects.harm(board, at, amount, "gear", ctx, ev)
		"condition":
			if foe:
				Effects.afflict(board, at, hook.condition, amount, ctx, ev)
		"burst":
			ev.append(told)
			for dir in 6:
				var next := Hex.neighbor(board.hero_at, dir)
				if board.cells.has(next) and board.cells[next].has_enemy():
					Effects.harm(board, next, amount, "gear", ctx, ev)
			if ev[-1] == told: # nobody there
				ev.pop_back()
		"bolt":
			ev.append(told)
			Effects.bolt([board.hero_at], 1, amount, 9, {}, board, "gear", ctx, ev)
			if ev[-1] == told:
				ev.pop_back()


static func plate(hero: Dictionary, amount: int, ev: Array[Dictionary]) -> void:
	hero.armour += amount
	ev.append({"type": "plate", "amount": amount, "armour": hero.armour})


# Each round, armour is brought back up to what the gear gives.
static func new_round(board: Board, ctx: Dictionary, ev: Array[Dictionary]) -> void:
	var short := stat(board.hero, "armour") - int(board.hero.armour)
	if short > 0:
		plate(board.hero, short, ev)
	react(board, "round", board.hero_at, ctx, ev)
