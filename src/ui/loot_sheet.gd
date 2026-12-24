# A found item: wear it, carry it or leave it, with what it would change. Shown once the turn has played.
class_name LootSheet
extends Sheet

signal done

var _layout: Layout
var _hero: Dictionary
var _body := VBoxContainer.new()


func _init() -> void:
	super(Data.tables.strings.loot.found, false)
	_body.add_theme_constant_override("separation", 10)
	box.add_child(_body)


func open_find(hero: Dictionary, layout: Layout) -> void:
	_hero = hero
	_layout = layout
	var s: Dictionary = Data.tables.strings.loot
	var item: Dictionary = hero.finds[0]
	for old in _body.get_children():
		old.free()
	for b in buttons:
		b.free()
	buttons.clear()
	_body.add_child(ItemCard.new(item, 72))
	var slot: Dictionary = Data.tables.slots[Data.tables.items[item.base].slot]
	var old_item: Dictionary = hero.worn.get(slot.id, {})
	_body.add_child(SectionHeader.new(s.worn_now if not old_item.is_empty() else s.worn_none.format({"slot": slot.name.to_lower()})))
	if not old_item.is_empty():
		_body.add_child(ItemCard.new(old_item, 44))
	var changes := ItemCard.changes(hero, item)
	if changes:
		_body.add_child(ItemCard.line(s.if_worn, Color(Data.art.palette.ui_muted), "Muted"))
		_body.add_child(changes)
	var keeps := old_item.is_empty() or Bag.has_room(hero, old_item, Data.tables)
	add_button(s.wear if keeps else s.wear_drop, _wear, true, true)
	add_button(s.carry, _carry, true, true).disabled = not Bag.has_room(hero, item, Data.tables)
	add_button(s.leave, _finish, true, true)
	reveal(layout)


func _wear() -> void:
	var old := Gear.wear(_hero, _hero.finds[0], Data.tables)
	if not old.is_empty():
		Bag.add(_hero, old, Data.tables)
	_finish()


func _carry() -> void:
	Bag.add(_hero, _hero.finds[0], Data.tables)
	_finish()


func _finish() -> void:
	_hero.finds.pop_front()
	hide()
	done.emit()
