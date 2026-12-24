# The title: a cairn of three hexes with the hero on top.
class_name TitleScreen
extends Screen

var _art := Control.new()
var _word := Label.new()
var _line: Label
var _play: Button
var _stash: Button


func _init() -> void:
	super(0.25)
	width = 320.0
	var s: Dictionary = Data.tables.strings.title
	_art.size_flags_vertical = SIZE_EXPAND_FILL
	_art.custom_minimum_size.y = 170
	_art.draw.connect(_draw_cairn)
	box.add_child(_art)
	_word.text = "CAIRNHEX"
	_word.theme_type_variation = "Header"
	_word.add_theme_font_size_override("font_size", 50)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gilt := ShaderMaterial.new()
	gilt.shader = load("res://src/art/gilt.gdshader")
	gilt.set_shader_parameter("top", Color(Data.art.palette.select))
	gilt.set_shader_parameter("bottom", Color(Data.art.palette.ui_gold).darkened(0.25))
	_word.material = gilt
	box.add_child(_word)
	label(s.tagline, "ui_text")
	var gap := Control.new()
	gap.custom_minimum_size.y = 14
	box.add_child(gap)
	_play = button(s.play, func() -> void: go.emit("hub" if not Save.data.stash.is_empty() else "run", {}))
	_stash = button(s.stash, func() -> void: go.emit("hub", {}))
	_line = label("", "ui_muted", "Muted")
	var foot := Control.new()
	foot.size_flags_vertical = SIZE_EXPAND_FILL
	foot.size_flags_stretch_ratio = 0.35
	box.add_child(foot)


func open(_params: Dictionary) -> void:
	var s: Dictionary = Data.tables.strings.title
	_stash.visible = not Save.data.stash.is_empty()
	_line.text = s.best.format(Save.data.meta) if Save.data.meta.runs > 0 else s.first
	ready_for_enter(_play)


func back() -> String:
	return ""


func _draw_cairn() -> void:
	var r := minf(58.0, _art.size.y * 0.2)
	var c := Vector2(_art.size.x / 2.0, _art.size.y - r * 1.25)
	var w := Hex.hex_width(r, true)
	var rows: Dictionary = Data.art.rows
	var p: Dictionary = Data.art.palette
	var glow := TriBatch.new()
	glow.ellipse(c - Vector2(0, r * 0.7), Vector2(r, r) * 3.6, Color(Color(p.ui_gold), 0.0), Color(Color(p.ui_gold), 0.2), 40)
	glow.draw(_art)
	for tile: Array in [[Vector2(0, -r * 1.5), "terrain_floor", 1, ""], [Vector2(-w / 2.0, 0), "terrain_forest", 2, "mod_lightning"], [Vector2(w / 2.0, 0), "terrain_rock", 3, "mod_fire"]]:
		_art.draw_set_transform(c + tile[0])
		HexPainter.draw_tile(_art, r * 0.97, rows[tile[1]], tile[2], true)
		if tile[3] != "":
			HexPainter.draw_modifier(_art, r * 0.97, rows[tile[3]], true)
	_art.draw_set_transform(c + Vector2(0, -r * 1.7))
	TokenPainter.draw_ring(_art, r, rows.hero_bladebound)
	TokenPainter.draw_hero(_art, r * 1.25, rows.hero_bladebound)
	_art.draw_set_transform(Vector2.ZERO)
