# What you have selected: portrait, health, stats, traits and conditions. Docked under the board on
# wide screens, where it starts on the hero; laid over the bottom of the board on phones.
class_name InfoPanel
extends Control

signal details_pressed(info: Dictionary)
signal closed

const HERO := -1
const NOTHING := -2

var docked := false
var _board: Board
var _uid := NOTHING # the selected hex, HERO or NOTHING
var _was := "" # what stood on it, so a dead enemy doesn't leave its hex selected
var _info := {}
var _panel := PanelContainer.new()
var _box := BoxContainer.new()
var _portrait := Control.new()
var _name := Label.new()
var _sub := Label.new()
var _hp := StatBar.new("heart", Color(Data.art.palette.hp), Color(Data.art.palette.hp_back))
var _text := Label.new()
var _stats := HBoxContainer.new()
var _tags := HFlowContainer.new()
var _details := Button.new()
var _close := Button.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	visibility_changed.connect(func() -> void: _fit.call_deferred())
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	_name.theme_type_variation = "Header"
	_sub.theme_type_variation = "Muted"
	_hp.custom_minimum_size = Vector2(130, 20)
	for n: Control in [_name, _sub, _hp]:
		words.add_child(n)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	_portrait.custom_minimum_size = Vector2(60, 64)
	_portrait.draw.connect(_draw_portrait)
	_portrait.size_flags_vertical = SIZE_SHRINK_BEGIN
	head.add_child(_portrait)
	head.add_child(words)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = SIZE_EXPAND_FILL
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.theme_type_variation = "Muted"
	_stats.add_theme_constant_override("separation", 16)
	_tags.add_theme_constant_override("h_separation", 14)
	_tags.add_theme_constant_override("v_separation", 2)
	for n: Control in [_stats, _tags, _text]:
		facts.add_child(n)
	_box.add_theme_constant_override("separation", 8)
	_box.add_child(head)
	_box.add_child(facts)
	_panel.add_child(_box)
	add_child(_panel)
	for n: Control in [_panel, _box, head, words, facts, _portrait, _name, _sub, _hp, _text, _stats, _tags]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
	Tips.put(self, {})
	for b: Button in [_details, _close]:
		b.flat = true
		b.focus_mode = FOCUS_NONE
		b.size = Vector2(44, 44)
		var icon := Icon.new("info" if b == _details else "close", Color(Data.art.palette.ui_gold), 20)
		icon.position = Vector2(12, 12)
		b.add_child(icon)
		add_child(b)
	_details.tooltip_text = Data.tables.strings.info.details
	_details.pressed.connect(func() -> void: details_pressed.emit(_info))
	_close.tooltip_text = Data.tables.strings.info.close
	_close.pressed.connect(closed.emit)


# uid of a hex, HERO or NOTHING.
func select(uid: int) -> void:
	_uid = uid
	_was = ""
	var c := _cell()
	if c:
		_was = c.occupant.get("id", "")
	refresh()


func selected() -> int:
	return _uid


# The ground slid out from under what is selected: follow it, not the hex.
func follow(events: Array[Dictionary]) -> void:
	for e in events:
		if e.type == "stay" and e.uid == _uid:
			_uid = e.to_uid
			return


# After every turn, and on a new board.
func update(board: Board) -> void:
	if board != _board:
		_board = board
		_uid = HERO if docked else NOTHING
	var c := _cell()
	if _uid >= 0 and (c == null or c.occupant.get("id", "") != _was):
		_uid = HERO if docked else NOTHING
	refresh()


func refresh() -> void:
	visible = _uid != NOTHING and _board != null
	if not visible:
		return
	var c := _cell()
	_info = Describe.unit(_board.hero, Data.tables) if c == null else Describe.cell(c, Data.tables)
	_name.text = _info.title
	_sub.text = _info.sub
	_hp.visible = _info.has("hp")
	if _hp.visible:
		_hp.set_values(_info.hp, _info.max, (_board.hero if c == null else c.occupant).armour)
		Tips.put(_hp, Describe.health(_board.hero if c == null else c.occupant, Data.tables))
	_text.text = _info.text
	_text.visible = docked or _info.stats.is_empty() # phones keep it for the details sheet
	for pair: Array in [[_stats, _info.stats], [_tags, _info.tags]]:
		for old: Node in pair[0].get_children():
			old.free()
		for tip: Dictionary in pair[1]:
			pair[0].add_child(Chip.new(tip))
		pair[0].visible = not pair[1].is_empty()
	_portrait.queue_redraw()
	_fit.call_deferred()


# `area` is the space it may use; it sits on the bottom edge.
func place(area: Rect2, dock: bool) -> void:
	if dock != docked:
		docked = dock
		if _uid == NOTHING and dock:
			_uid = HERO
		elif _uid == HERO and not dock:
			_uid = NOTHING
	_box.vertical = not dock
	set_meta("area", area)
	refresh()


func _fit() -> void:
	if not is_visible_in_tree() or not has_meta("area"): # nothing is laid out while hidden
		return
	var area: Rect2 = get_meta("area")
	var beside: float = 300.0 if _info.stats.is_empty() else 230.0 # at the top, it keeps clear of the buttons
	_text.custom_minimum_size.x = area.size.x - (beside if docked else 30.0)
	_text.size_flags_horizontal = SIZE_SHRINK_BEGIN
	_panel.size = Vector2(area.size.x, area.size.y if docked else 0.0)
	await get_tree().process_frame # wrapped rows only know their height once laid out
	_panel.size.y = area.size.y if docked else 0.0
	size = _panel.size
	position = Vector2(area.position.x, area.end.y - size.y)
	_details.position = Vector2(size.x - 88, 0)
	_close.position = Vector2(size.x - 44, 0)


func _cell() -> Cell:
	if _uid >= 0 and _board:
		for h in _board.cells:
			if _board.cells[h].uid == _uid:
				return _board.cells[h]
	return null


func _draw_portrait() -> void:
	var c := _cell()
	var tables: Dictionary = Data.tables
	var rows: Dictionary = Data.art.rows
	_portrait.draw_set_transform(_portrait.size / 2.0 + Vector2(0, 8))
	if c and c.occupant.is_empty():
		_portrait.draw_set_transform(_portrait.size / 2.0)
		HexPainter.draw_tile(_portrait, 30, rows[tables.terrain[c.terrain].art], c.uid, Data.tunables.hex_orientation == "pointy")
		return
	var art: Dictionary = rows[tables.heroes[_board.hero.id].art if c == null else tables["enemies" if c.has_enemy() else "pickups"][c.occupant.id].art]
	TokenPainter.draw_ring(_portrait, 32, art)
	if c == null:
		TokenPainter.draw_hero(_portrait, 32, art, _board.hero.worn)
	else:
		TokenPainter.draw_figure(_portrait, 32, art, Hex.to_pixel(Hex.DIRS[c.occupant.get("dir", 0)], 1.0, Data.tunables.hex_orientation == "pointy").angle())
