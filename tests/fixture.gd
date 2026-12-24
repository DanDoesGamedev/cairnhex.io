# Shared by the tests: real data, a private copy of the tunables and a fixed seed. Health is pinned here,
# so balancing the game doesn't change what the tests expect.
class_name Fixture
extends RefCounted

const VITALITY := {"walker": 9, "crawler": 5, "spitter": 5, "grub": 3, "archer": 6, "brute": 16}


static func ctx(overrides := {}, seed_value := 42) -> Dictionary:
	var loader := DataLoader.new()
	loader.load_all()
	var data: Dictionary = loader.tables
	data.heroes.bladebound.stats.vitality = 10
	for id: String in VITALITY:
		data.enemies[id].stats.vitality = VITALITY[id]
	data.levels = [{"level": 2, "xp": 9999}] # nobody levels up by accident
	data.tunables.merge(overrides, true)
	return {"data": data, "tunables": data.tunables, "rng": SeededRng.new(seed_value)}


# All floor and nobody home.
static func open_board(c: Dictionary, radius := 3) -> Board:
	var b := Board.generate(radius, c)
	for h in b.cells:
		b.cells[h].terrain = "floor"
		b.cells[h].occupant = {}
		b.cells[h].modifier = ""
	b.incoming.clear()
	return b


static func put_enemy(b: Board, c: Dictionary, at: Vector2i, id := "walker") -> Cell:
	b.cells[at].occupant = Stats.new_unit("enemy", c.data.enemies[id])
	if c.data.enemies[id].traits.has("ranged"):
		b.cells[at].occupant.dir = 0
	return b.cells[at]


static func count(events: Array[Dictionary], type: String) -> int:
	return events.filter(func(e: Dictionary) -> bool: return e.type == type).size()


static func types(events: Array[Dictionary]) -> Array:
	return events.map(func(e: Dictionary) -> String: return e.type)
