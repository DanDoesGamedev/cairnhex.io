class_name Cell
extends RefCounted

var uid: int
var terrain: String
var cracks := 0 # hits taken by breakable terrain
var modifier := ""
var occupant := {} # a Stats unit (plus dir for shooters) or {kind: "pickup", id, hp}; moves with its cell


func _init(id: int, t := "floor") -> void:
	uid = id
	terrain = t


func blocks(data: Dictionary) -> bool:
	return data.terrain[terrain].blocks or (modifier != "" and data.modifiers[modifier].get("blocks", false))


func has_enemy() -> bool:
	return occupant.get("kind") == "enemy"


func spawn_event(at: Vector2i, offset: Vector2i) -> Dictionary:
	return {"type": "spawn", "uid": uid, "at": at, "offset": offset, "terrain": terrain, "modifier": modifier, "occupant": occupant.duplicate(true)}


func snapshot() -> Dictionary:
	return {"uid": uid, "terrain": terrain, "cracks": cracks, "modifier": modifier, "occupant": occupant.duplicate(true)}


static func from_snapshot(s: Dictionary) -> Cell:
	var c := Cell.new(s.uid, s.terrain)
	c.cracks = s.cracks
	c.modifier = s.modifier
	c.occupant = s.occupant.duplicate(true)
	return c
