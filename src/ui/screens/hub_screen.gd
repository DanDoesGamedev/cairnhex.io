# Between runs: what to bring, what threat that starts at, and the stash.
class_name HubScreen
extends Screen

const COLUMNS := 5
const SORTS := ["recent", "rarity", "slot"]

var _bring := HBoxContainer.new()
var _starts: Label
var _why: Label
var _begin: Button
var _count: Label
var _filters := HBoxContainer.new()
var _sort: Button
var _grid := GridContainer.new()
var _none: Label
var _gold: Label
var _card := Sheet.new("")
var _filter := ""
var _sorted := 0
var _loadout: Array = [] # places in the stash


func _init() -> void:
	super(0.6)
	var s: Dictionary = Data.tables.strings.hub
	box.add_child(SectionHeader.new(s.title))
	_bring.alignment = BoxContainer.ALIGNMENT_CENTER
	_bring.add_theme_constant_override("separation", 12)
	box.add_child(_bring)
	_starts = label("", "threat", "Header")
	_why = label("", "ui_muted", "Muted")
	_begin = button(s.begin, _on_begin)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	box.add_child(gap)
	box.add_child(SectionHeader.new(""))
	_count = box.get_child(-1).get_child(1)
	_filters.add_theme_constant_override("separation", 4)
	box.add_child(_filters)
	_sort = Button.new()
	_sort.pressed.connect(func() -> void:
		_sorted = (_sorted + 1) % SORTS.size()
		_show(), CONNECT_DEFERRED)
	_filters.add_child(_sort)
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	_grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	box.add_child(_grid)
	_none = label("", "ui_muted")
	var push := Control.new()
	push.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(push)
	_gold = label("", "treasure", "Muted")
	button(s.back, func() -> void: go.emit("title", {}))
	add_child(_card)


func open(_params: Dictionary) -> void:
	_loadout = []
	_card.hide()
	_show()
	ready_for_enter(_begin)


func back() -> String:
	if _card.visible:
		_card.hide()
		return "hub"
	return "title"


func place() -> void:
	super()
	_card.place(layout)


func _items() -> Array:
	return _loadout.map(func(i: int) -> Dictionary: return Save.data.stash[i])


func _show() -> void:
	var s: Dictionary = Data.tables.strings.hub
	var stash: Array = Save.data.stash
	empty(_bring)
	for i in int(Data.tunables.loadout_slots):
		var icon := ItemIcon.new(stash[_loadout[i]] if i < _loadout.size() else {}, 72)
		icon.disabled = i >= _loadout.size()
		icon.mouse_filter = MOUSE_FILTER_PASS
		if i < _loadout.size():
			icon.pressed.connect(_open_card.bind(_loadout[i]))
		_bring.add_child(icon)
	_bring.visible = not stash.is_empty()
	_starts.text = s.starts.format({"threat": Items.start_threat(_items(), Data.ctx(Rng.current))})
	_why.text = s.bring.format({"n": int(Data.tunables.loadout_slots)}) if _loadout.is_empty() else s.why if Data.tunables.ancestral_returns else s.why_risk
	_why.visible = not stash.is_empty()
	_count.text = s.stash.format({"n": stash.size(), "of": int(Data.tunables.stash_size)})
	_show_filters()
	empty(_grid)
	for i in _order():
		var icon := ItemIcon.new(stash[i], minf(72.0, floorf((minf(layout.size.x - 32, width) - 8 * (COLUMNS - 1)) / COLUMNS)))
		icon.mouse_filter = MOUSE_FILTER_PASS
		icon.picked = i in _loadout
		icon.pressed.connect(_open_card.bind(i))
		_grid.add_child(icon)
	_none.text = s.empty if stash.is_empty() else s.none
	_none.visible = _grid.get_child_count() == 0
	_gold.text = s.gold.format(Save.data.meta)
	_gold.visible = Save.data.meta.gold > 0


func _show_filters() -> void:
	var s: Dictionary = Data.tables.strings.hub
	for old in _filters.get_children():
		_filters.remove_child(old)
		if old != _sort:
			old.queue_free()
	_filters.visible = not Save.data.stash.is_empty()
	for id: String in [""] + Data.tables.slots.keys():
		var b := Button.new()
		b.custom_minimum_size = Vector2(44, 44)
		b.toggle_mode = true
		b.button_pressed = _filter == id
		if id == "":
			b.text = s.all
		else:
			b.tooltip_text = Data.tables.slots[id].name
			b.draw.connect(func() -> void:
				for row: Dictionary in Data.tables.items.values():
					if row.slot == id:
						ItemPainter.paint(b, Data.art.rows[row.art], b.size / 2.0, 26)
						return)
		b.pressed.connect(func() -> void:
			_filter = id
			_show(), CONNECT_DEFERRED)
		_filters.add_child(b)
	_sort.text = s["sort_" + SORTS[_sorted]]
	_sort.custom_minimum_size = Vector2(44, 44)
	_sort.size_flags_horizontal = SIZE_EXPAND_FILL
	_filters.add_child(_sort)


# Places in the stash, filtered and sorted. Newest first unless told otherwise.
func _order() -> Array:
	var stash: Array = Save.data.stash
	var slot := func(i: int) -> String: return Data.tables.items[stash[i].base].slot
	var all := range(stash.size()).filter(func(i: int) -> bool: return _filter == "" or slot.call(i) == _filter)
	var worth := func(i: int) -> Array:
		match String(SORTS[_sorted]):
			"rarity":
				return [Items.power(stash[i], Data.tables), i]
			"slot":
				return [-Data.tables.slots.keys().find(slot.call(i)), i]
		return [i]
	all.sort_custom(func(a: int, b: int) -> bool: return worth.call(a) > worth.call(b))
	return all


func _open_card(i: int) -> void:
	var s: Dictionary = Data.tables.strings.hub
	empty(_card.box)
	_card.buttons.clear()
	_card.box.add_child(ItemCard.new(Save.data.stash[i], 72))
	_card.add_button(s.take_out if i in _loadout else s.take, _toggle.bind(i))
	var destroy := _card.add_button(s.discard, Callable(), false)
	destroy.pressed.connect(func() -> void:
		if destroy.text == s.discard:
			destroy.text = s.discard_sure
			return
		_card.hide()
		Save.data.stash.remove_at(i)
		_loadout = []
		Save.write()
		_show())
	_card.add_button(s.back)
	_card.reveal(layout)


# One item for each slot, and only so many: the oldest choice makes way.
func _toggle(i: int) -> void:
	if i in _loadout:
		_loadout.erase(i)
	else:
		var slot := func(at: int) -> String: return Data.tables.items[Save.data.stash[at].base].slot
		_loadout = _loadout.filter(func(at: int) -> bool: return slot.call(at) != slot.call(i))
		_loadout.append(i)
		if _loadout.size() > int(Data.tunables.loadout_slots):
			_loadout.pop_front()
	_show()


func _on_begin() -> void:
	var worn := _items()
	if not Data.tunables.ancestral_returns:
		Save.data.stash = Save.data.stash.filter(func(item: Dictionary) -> bool: return not worn.any(func(w: Dictionary) -> bool: return is_same(w, item)))
		Save.write()
	go.emit("run", {"worn": worn})
