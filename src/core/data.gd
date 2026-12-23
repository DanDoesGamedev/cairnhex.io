# Autoload "Data": the checked content tables. Views read this; sim code gets ctx instead.
extends Node

var tables := {}
var art := {}
var errors: PackedStringArray = []
var tunables: Dictionary:
	get: return tables.tunables


func _init() -> void:
	var loader := DataLoader.new()
	loader.load_all()
	tables = loader.tables
	art = loader.art
	errors = loader.errors


# What the sim needs, passed in explicitly so it never touches an autoload.
func ctx(rng: SeededRng) -> Dictionary:
	return {"data": tables, "tunables": tables.tunables, "rng": rng}
