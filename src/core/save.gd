# Autoload "Save": what outlives a run, in user://save.json (IndexedDB in a browser). Written on every change.
extends Node

const PATH := "user://save.json"

var data := SaveFile.fresh()


func _ready() -> void:
	if not Data.errors.is_empty() or not FileAccess.file_exists(PATH):
		return
	var text := FileAccess.get_file_as_string(PATH)
	if not restore(text):
		push_warning("The save could not be read; it is kept as save.bad.json")
		DirAccess.copy_absolute(PATH, "user://save.bad.json")


# Takes over a save given as text. False, changing nothing, if it isn't one.
func restore(text: String) -> bool:
	var found := SaveFile.parse(text, Data.tables)
	if found.is_empty():
		return false
	data = found
	return true


func write() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))


func wipe() -> void:
	data = SaveFile.fresh()
	write()


func stash_full() -> bool:
	return data.stash.size() >= int(Data.tunables.stash_size)


# An item kept at the reaper's becomes ancestral.
func keep(item: Dictionary) -> void:
	var kept := item.duplicate(true)
	kept.ancestral = true
	data.stash.append(kept)
	write()


func end_run(threat: int) -> bool:
	var best: bool = threat > data.meta.best_threat
	data.meta.runs += 1
	data.meta.best_threat = maxi(data.meta.best_threat, threat)
	write()
	return best
