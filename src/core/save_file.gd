# The save as plain data: what a new one holds, and how to read an old or damaged one.
class_name SaveFile
extends RefCounted

const VERSION := 1
# One step for each old version, run in order: static func _from_0(d) turns a version 0 save into 1.


static func fresh() -> Dictionary:
	return {
		"version": VERSION, "stash": [], "loadout": [], # loadout: places in the stash
		"settings": {}, "meta": {"runs": 0, "best_threat": 0, "gold": 0},
	}


# {} when the text isn't a save. Items a data change removed are dropped; anything missing gets its default.
static func parse(text: String, data: Dictionary) -> Dictionary:
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary or not json.data.has("version"):
		return {}
	var raw: Dictionary = json.data
	if int(raw.version) < 1:
		raw = _from_0(raw)
	var out := fresh()
	for item: Variant in raw.get("stash", []):
		var good := Items.clean(item, data)
		if not good.is_empty():
			out.stash.append(good)
	for key: String in out.meta:
		out.meta[key] = int(raw.get("meta", {}).get(key, out.meta[key]))
	out.settings = raw.get("settings", {})
	return out


# Never released: it kept `items` and `gold` at the top.
static func _from_0(d: Dictionary) -> Dictionary:
	return {"version": 1, "stash": d.get("items", []), "meta": {"gold": d.get("gold", 0)}}
