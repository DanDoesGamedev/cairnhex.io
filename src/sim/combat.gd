# The only place damage is worked out. Gear and statuses will change `mult`, not the callers.
class_name Combat
extends RefCounted


static func damage(atk: float, armor: float, mult := 1.0) -> int:
	return maxi(1, roundi(atk * mult) - int(armor))
