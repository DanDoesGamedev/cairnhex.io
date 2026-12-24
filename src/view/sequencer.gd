# Splits a turn's events into beats: what plays together, and how long that takes at normal speed.
# A turn that would run past `turn_budget_ms` is played faster, so turns never feel slow.
class_name Sequencer
extends RefCounted

const SLIDE := ["move", "spawn", "despawn", "hero_move", "stay"]
# Shown at once; the beat then holds for `effect_ms` if anyone was hurt.
const BURST := ["trigger", "bolt", "hurt", "hero_hurt", "kill", "shatter", "drop", "paint", "flatten", "destroy", "gold", "condition", "regen", "fuse", "blast", "crumble", "loot", "plate", "level_up"]
const HARM := ["hurt", "hero_hurt", "destroy"]
const SINGLE := {"blocked": "nudge", "crack": "nudge", "nudge": "nudge", "bump": "blows", "enemy_attack": "blows", "pickup": "pickup", "round": "round", "breakpoint": "breakpoint", "match": "match"}
const FASTEST := 0.4 # share of normal length that a crowded turn may shrink to


# Each beat is {kind, events, ms}.
static func beats(events: Array[Dictionary], t: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var open := "" # the kind of beat the next event may still join
	for i in events.size():
		var e := events[i]
		if e.type == "grow": # always last: the rest of the events are the new ring
			out.append(_beat("grow", events.slice(i + 1), 0))
			break
		var kind := _kind(e, open)
		if kind == "":
			open = ""
			continue
		if kind != open:
			out.append(_beat(kind, [], 0))
		var beat := out[-1]
		beat.events.append(e)
		open = kind
		match kind:
			"slide":
				beat.ms = t.shift_ms
			"volley":
				if e.type == "shot":
					beat.ms = maxf(beat.ms, maxi(1, Hex.distance(e.at, e.to)) * t.shot_ms_per_hex)
			"burst":
				if e.type in HARM and not (i + 1 < events.size() and _same_blow(e, events[i + 1])):
					beat.ms = t.effect_ms
					open = ""
			_:
				beat.ms = {"nudge": t.blocked_ms, "blows": t.blocked_ms * e.get("swings", []).size(), "match": t.match_ms}.get(kind, 0)
				open = ""
	return out


# Milliseconds at normal speed. A growing board is rare and worth watching, so it doesn't count.
static func length(all: Array[Dictionary]) -> float:
	return all.reduce(func(sum: float, beat: Dictionary) -> float: return sum + beat.ms, 0.0)


# What to multiply every duration by. 0: skip the animation.
static func pace(all: Array[Dictionary], t: Dictionary) -> float:
	if t.anim_speed <= 0:
		return 0.0
	return clampf(t.turn_budget_ms / maxf(length(all), 1.0), FASTEST, 1.0) / t.anim_speed


static func _beat(kind: String, events: Array[Dictionary], ms: float) -> Dictionary:
	return {"kind": kind, "events": events, "ms": ms}


static func _kind(e: Dictionary, open: String) -> String:
	if e.type in SLIDE:
		return "slide"
	if e.type == "shot" or (open == "volley" and e.get("cause") == "shot" and e.type in BURST):
		return "volley" # shots in a row fly together, each with what it did to its target
	return "burst" if e.type in BURST else SINGLE.get(e.type, "")


# Harm from one cause lands together instead of queueing up.
static func _same_blow(e: Dictionary, next: Dictionary) -> bool:
	return next.type in HARM + ["kill", "shatter", "drop", "paint"] and next.get("cause", e.get("cause")) == e.get("cause")
