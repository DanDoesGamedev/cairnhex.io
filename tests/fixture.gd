# Shared by the tests: real data, a private copy of the tunables and a fixed seed.
class_name Fixture
extends RefCounted


static func ctx(overrides := {}, seed_value := 42) -> Dictionary:
	var loader := DataLoader.new()
	loader.load_all()
	var data: Dictionary = loader.tables
	data.tunables.merge(overrides, true)
	return {"data": data, "tunables": data.tunables, "rng": SeededRng.new(seed_value)}


# All floor, nobody home, and nothing arrives.
static func open_board(c: Dictionary, radius := 3) -> Board:
	c.tunables.min_filled = 0.0
	var b := Board.generate(radius, c)
	for h in b.cells:
		b.cells[h].terrain = "floor"
		b.cells[h].occupant = {}
	return b


static func put_enemy(b: Board, c: Dictionary, at: Vector2i, id := "walker") -> Cell:
	b.cells[at].occupant = {"kind": "enemy", "id": id, "hp": int(c.data.enemies[id].hp)}
	return b.cells[at]


static func count(events: Array[Dictionary], type: String) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type).size()


static func types(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e.type)
