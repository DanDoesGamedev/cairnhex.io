class_name Cell
extends RefCounted

var uid: int
var terrain: String
var modifier := ""
var occupant := {}


func _init(id: int, t := "floor") -> void:
	uid = id
	terrain = t


func blocks(data: Dictionary) -> bool:
	return not occupant.is_empty() or data.terrain[terrain].blocks


func snapshot() -> Dictionary:
	return {"uid": uid, "terrain": terrain, "modifier": modifier, "occupant": occupant.duplicate(true)}


static func from_snapshot(s: Dictionary) -> Cell:
	var c := Cell.new(s.uid, s.terrain)
	c.modifier = s.modifier
	c.occupant = s.occupant.duplicate(true)
	return c
