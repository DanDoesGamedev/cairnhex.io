# One hex on screen. Draws itself once; sliding only moves the node.
class_name HexView
extends Node2D

var _uid: int
var _terrain: String
var _size: float
var _pointy: bool


func _init(uid: int, terrain: String, size: float, pointy: bool) -> void:
	_uid = uid
	_terrain = terrain
	_size = size
	_pointy = pointy


func _draw() -> void:
	HexPainter.draw_tile(self, _size, Data.art.rows[Data.tables.terrain[_terrain].art], _uid, _pointy)
