# The perk flower, opened by a new level: pick one, or reroll into a smaller flower.
class_name PerkSheet
extends Sheet

signal done

const RADIUS := 56.0

var _hero: Dictionary
var _ctx: Dictionary
var _layout: Layout
var _heading: Label
var _flower := Control.new()
var _text := Label.new()
var _halves := BoxContainer.new() # the flower, and what it says; side by side on a phone on its side
var _take: Button
var _reroll: Button
var _picked := ""
var _calm := UrlFlags.prefers_reduced_motion()


func _init() -> void:
	super("", false)
	_heading = box.get_child(0).get_child(1)
	_flower.custom_minimum_size = Vector2(Hex.hex_width(RADIUS, true) * 3.0, RADIUS * 5.0)
	_flower.size_flags_horizontal = SIZE_SHRINK_CENTER
	_halves.add_theme_constant_override("separation", 10)
	box.add_child(_halves)
	_halves.add_child(_flower)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 10)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	_halves.add_child(words)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size.y = 66 # three lines, so the buttons never move
	words.add_child(_text)
	_take = add_button("", _on_take, false)
	_take.reparent(words)
	_reroll = add_button("", _on_reroll, false)
	_reroll.reparent(words)


func place(layout: Layout) -> void:
	_halves.vertical = not layout.compact
	super(layout)


func open_flower(hero: Dictionary, ctx: Dictionary, layout: Layout) -> void:
	_hero = hero
	_ctx = ctx
	_layout = layout
	_heading.text = Data.tables.strings.perks.title.format({"level": hero.level - hero.picks + 1})
	_deal()
	reveal(layout)


func _deal() -> void:
	for old in _flower.get_children():
		old.queue_free()
		_flower.remove_child(old)
	var ids := Perks.flower(_hero, _ctx)
	var spots: Array[Vector2i] = [Vector2i.ZERO]
	for dir: int in [Hex.Dir.E, Hex.Dir.NE, Hex.Dir.NW, Hex.Dir.W, Hex.Dir.SW, Hex.Dir.SE]: # anticlockwise from the centre
		spots.append(Hex.DIRS[dir])
	for i: int in ids.size():
		var petal := PerkHex.new(Data.tables.perks[ids[i]], RADIUS)
		var home := _flower.custom_minimum_size / 2.0 - petal.size / 2.0
		petal.position = home + Hex.to_pixel(spots[i], RADIUS, true)
		petal.pressed.connect(_pick.bind(ids[i]))
		_flower.add_child(petal)
		if not _calm:
			petal.scale = Vector2.ZERO
			create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(petal, "scale", Vector2.ONE, 0.22).set_delay(i * 0.05)
	_pick(ids[0] if ids.size() == 1 else "")


func _pick(id: String) -> void:
	_picked = id
	var s: Dictionary = Data.tables.strings.perks
	for petal: PerkHex in _flower.get_children():
		petal.picked = petal.row.id == id
	_take.disabled = id == ""
	_take.text = s.choose if id == "" else String(s.take).format(Data.tables.perks[id])
	_text.text = s.hint if id == "" else Describe.perk(Data.tables.perks[id], Data.tables)
	var more := Perks.can_reroll(_hero, _ctx)
	_reroll.visible = more
	if more:
		_reroll.text = s.reroll.format({"n": int(Data.tunables.perk_flower[_hero.flower.rerolls + 1])})


func _on_take() -> void:
	Perks.take(_hero, _picked, Data.tables)
	hide()
	done.emit()


# The old petals crumble before the new ones spiral out.
func _on_reroll() -> void:
	Perks.reroll(_hero, _ctx)
	if not _calm:
		_pick("") # nothing can be taken until the new petals are out
		_reroll.disabled = true
		var t := create_tween().set_parallel()
		for petal: PerkHex in _flower.get_children():
			petal.disabled = true
			t.tween_property(petal, "modulate:a", 0.0, 0.2)
			t.tween_property(petal, "position:y", petal.position.y + 24, 0.2).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			t.tween_property(petal, "rotation", randf_range(-0.5, 0.5), 0.2)
		await t.finished
		_reroll.disabled = false
	_deal()
	place(_layout)
