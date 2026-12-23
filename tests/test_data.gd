extends RefCounted


func test_shipped_data_is_valid() -> String:
	var l := DataLoader.new()
	l.load_all()
	return "\n".join(l.errors)


func test_bad_files_are_named() -> String:
	var dir := "user://bad_data"
	DirAccess.make_dir_recursive_absolute(dir)
	_write(dir + "/terrain.json", '[{ "id": "lava", "name": "Lava" }]')
	_write(dir + "/spawn.json", '[{ "threat_min": 0, ]')
	var l := DataLoader.new()
	l.load_all(dir)
	var text := "\n".join(l.errors)
	for want: String in ['terrain.json row 0 (lava): missing "blocks"', "spawn.json line 1", "tunables.json: file is missing"]:
		if not want in text:
			return "no error containing: %s\ngot: %s" % [want, text]
	return ""


func test_seeded_streams() -> String:
	var a := SeededRng.new(7)
	var b := SeededRng.new(7)
	for i in 100: # extra loot rolls must not disturb the spawn stream
		b.stream("loot").randi()
	for i in 100:
		if a.stream("spawn").randi() != b.stream("spawn").randi():
			return "roll %d differs" % i
	return "" if a.stream("spawn").seed != a.stream("loot").seed else "streams share a seed"


func _write(path: String, text: String) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(text)
