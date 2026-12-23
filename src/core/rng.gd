# Autoload "Rng": the run's seeded randomness. Seed: ?seed= in the URL, then --seed=, then random.
extends Node

var current: SeededRng


func _init() -> void:
	var q := UrlFlags.read("seed")
	reseed(q.to_int() if q.is_valid_int() else new_seed())


func reseed(value: int) -> void:
	current = SeededRng.new(value)


# Short enough to read out in a bug report.
func new_seed() -> int:
	return randi_range(1, 999999)
