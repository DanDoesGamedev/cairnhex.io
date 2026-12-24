# What the hero wears and carries. Tap an item for its card, then wear it or throw it away.
class_name BagSheet
extends Sheet

signal changed

const CELL := 50.0

var _layout: Layout
var _hero: Dictionary
var _worn := HBoxContainer.new()
var _grid := Control.new()
var _card := VBoxContainer.new()
var _perks := Label.new()
var _at := "" # selected: a slot's id, or a place in the bag as text


func _init() -> void:
	super(Data.tables.strings.bag.title)
	_worn.alignment = BoxContainer.ALIGNMENT_CENTER
	_worn.add_theme_constant_override("separation", 8)
	box.add_child(_worn)
	var size_of: Array = Data.tunables.bag_size
	_grid.custom_minimum_size = Vector2(size_of[0], size_of[1]) * CELL
	_grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	_grid.draw.connect(_draw_grid)
	box.add_child(_grid)
	_card.add_theme_constant_override("separation", 10)
	box.add_child(_card)
	_perks.theme_type_variation = "Muted"
	_perks.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_perks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_perks)
	add_button(Data.tables.strings.menu_close)


func open_bag(hero: Dictionary, layout: Layout, at := "") -> void:
	_hero = hero
	_layout = layout
	_at = at
	_show()


func _show() -> void:
	for area: Control in [_worn, _grid, _card]:
		for old in area.get_children():
			old.queue_free()
			area.remove_child(old)
	for slot: String in Data.tables.slots:
		var icon := ItemIcon.new(_hero.worn.get(slot, {}), 54, slot)
		icon.picked = _at == slot
		icon.pressed.connect(_select.bind(slot), CONNECT_DEFERRED) # it rebuilds the icons
		_worn.add_child(icon)
	for i: int in _hero.bag.size():
		var entry: Dictionary = _hero.bag[i]
		var icon := ItemIcon.new(entry.item, 0.0)
		icon.position = Vector2(entry.x, entry.y) * CELL + Vector2(2, 2)
		icon.custom_minimum_size = Vector2(Bag.size_of(entry.item, Data.tables)) * CELL - Vector2(4, 4)
		icon.size = icon.custom_minimum_size
		icon.picked = _at == str(i)
		icon.pressed.connect(_select.bind(str(i)), CONNECT_DEFERRED)
		_grid.add_child(icon)
	_show_card()
	var names: Array = _hero.perks.map(func(id: String) -> String: return Data.tables.perks[id].name)
	_perks.text = Data.tables.strings.bag.perks.format({"perks": ", ".join(names)})
	_perks.visible = not names.is_empty()
	reveal(_layout)


func _select(at: String) -> void:
	_at = "" if _at == at else at
	_show()


func _show_card() -> void:
	var s: Dictionary = Data.tables.strings.bag
	if _at == "":
		_card.add_child(ItemCard.line(s.hint, Color(Data.art.palette.ui_muted), "Muted"))
		return
	if Data.tables.slots.has(_at):
		if _hero.worn.has(_at):
			_card.add_child(ItemCard.new(_hero.worn[_at]))
		else:
			_card.add_child(ItemCard.line(s.own_sword if _at == "weapon" else s.empty.format({"slot": Data.tables.slots[_at].name.to_lower()}), Color(Data.art.palette.ui_muted), "Muted"))
		return
	var item: Dictionary = _hero.bag[_at.to_int()].item
	_card.add_child(ItemCard.new(item))
	var changes := ItemCard.changes(_hero, item)
	if changes:
		_card.add_child(changes)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for choice: Array in [[s.wear, _wear], [s.discard, _discard]]:
		var b := Button.new()
		b.text = choice[0]
		b.custom_minimum_size.y = 48
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.pressed.connect(choice[1], CONNECT_DEFERRED)
		row.add_child(b)
	_card.add_child(row)


func _wear() -> void:
	var item := Bag.take(_hero, _at.to_int())
	var old := Gear.wear(_hero, item, Data.tables)
	if not old.is_empty():
		Bag.add(_hero, old, Data.tables) # same slot, same size: it always fits
	_at = Data.tables.items[item.base].slot
	changed.emit()
	_show()


func _discard() -> void:
	Bag.take(_hero, _at.to_int())
	_at = ""
	changed.emit()
	_show()


func _draw_grid() -> void:
	var p: Dictionary = Data.art.palette
	for x in int(Data.tunables.bag_size[0]):
		for y in int(Data.tunables.bag_size[1]):
			_grid.draw_rect(Rect2(Vector2(x, y) * CELL + Vector2(1, 1), Vector2(CELL - 2, CELL - 2)), Color(p.bg))
			_grid.draw_rect(Rect2(Vector2(x, y) * CELL + Vector2(1.5, 1.5), Vector2(CELL - 3, CELL - 3)), Color(Color(p.ui_gold_dim), 0.5), false, 1.0)
