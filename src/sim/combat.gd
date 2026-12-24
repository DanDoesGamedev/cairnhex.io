# The only place hits are rolled and damage is worked out.
class_name Combat
extends RefCounted


# Percent. A d100 plus the target's dodge must not beat the attacker's accuracy.
static func chance(attacker: Dictionary, target: Dictionary, data: Dictionary) -> int:
	return clampi(Stats.value(attacker, "accuracy", data) - Stats.value(target, "dodge", data), 0, 100)


# One blow. With ctx.expect (previews) it lands unless it can't, so a preview never gives away a roll.
static func swing(attacker: Dictionary, target: Dictionary, power: int, ctx: Dictionary) -> Dictionary:
	var odds := chance(attacker, target, ctx.data)
	var miss: bool = odds == 0 if ctx.get("expect", false) else ctx.rng.stream("combat").randi_range(1, 100) > odds
	var dealt := 0 if miss else maxi(1, power - Stats.value(target, "block", ctx.data))
	var soaked := hurt(target, dealt)
	return {"by": attacker.kind, "chance": odds, "miss": miss, "dealt": dealt, "soaked": soaked, "hp": target.hp, "armour": target.armour}


# Armour goes before health. Returns how much of the damage it took.
static func hurt(target: Dictionary, amount: int) -> int:
	var soaked := mini(target.get("armour", 0), amount)
	if soaked > 0:
		target.armour -= soaked
	target.hp = maxi(0, target.hp - amount + soaked)
	return soaked


# Twice as fast as the opponent: attack twice.
static func swings(attacker: Dictionary, target: Dictionary, data: Dictionary) -> int:
	return 2 if Stats.value(attacker, "speed", data) >= 2 * Stats.value(target, "speed", data) else 1
