# Shared by the tests: real data, a private copy of the tunables and a fixed seed.
class_name Fixture
extends RefCounted


static func ctx(overrides := {}, seed_value := 42) -> Dictionary:
	var loader := DataLoader.new()
	loader.load_all()
	var data: Dictionary = loader.tables
	data.tunables.merge(overrides, true)
	return {"data": data, "tunables": data.tunables, "rng": SeededRng.new(seed_value)}


static func open_board(c: Dictionary, radius := 3) -> Board:
	var b := Board.generate(radius, c)
	for h in b.cells:
		b.cells[h].terrain = "floor"
	return b


static func count(events: Array[Dictionary], type: String) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type).size()
