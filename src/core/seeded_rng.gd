# Seeded randomness. Each named stream is independent, so extra loot rolls never change
# what spawns.
class_name SeededRng
extends RefCounted

var seed_value: int
var _streams: Dictionary[String, RandomNumberGenerator] = {}


func _init(value: int) -> void:
	seed_value = value


func stream(stream_name: String) -> RandomNumberGenerator:
	if not _streams.has(stream_name):
		var r := RandomNumberGenerator.new()
		r.seed = hash(str(seed_value) + ":" + stream_name)
		_streams[stream_name] = r
	return _streams[stream_name]
