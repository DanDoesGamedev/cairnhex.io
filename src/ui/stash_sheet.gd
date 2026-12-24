# The ancestral items kept so far, to look at only. Tap one for its card, which stays put under the grid.
class_name StashSheet
extends Sheet

const COLUMNS := 5
const COLUMNS_COMPACT := 8 # a phone on its side: wide, but low
const ICON := 58.0

var _layout: Layout
var _grid := GridContainer.new()
var _card := VBoxContainer.new()


func _init() -> void:
	super(Data.tables.strings.stash_sheet.title)
	_grid.add_theme_constant_override("h_separation", 8)
	_grid.add_theme_constant_override("v_separation", 8)
	var edge := MarginContainer.new() # room for the glow around each icon
	for side: String in ["left", "right", "top", "bottom"]:
		edge.add_theme_constant_override("margin_" + side, 6)
	edge.size_flags_horizontal = SIZE_SHRINK_CENTER
	edge.mouse_filter = MOUSE_FILTER_PASS
	edge.add_child(_grid)
	box.add_child(edge)
	_card.size_flags_horizontal = SIZE_EXPAND_FILL
	foot.add_child(_card)
	add_button(Data.tables.strings.stash_sheet.close, Callable(), true, true).size_flags_vertical = SIZE_SHRINK_END


# Newest first, like the stash between runs.
func open_stash(layout: Layout) -> void:
	_layout = layout
	for old in _grid.get_children():
		old.free()
	for i: int in range(Save.data.stash.size() - 1, -1, -1):
		var icon := ItemIcon.new(Save.data.stash[i], ICON)
		icon.mouse_filter = MOUSE_FILTER_PASS # so a drag that starts on it still scrolls
		icon.pressed.connect(_select.bind(icon))
		_grid.add_child(icon)
	_scroll.scroll_vertical = 0
	_select(null)


func _select(which: ItemIcon) -> void:
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	for icon: ItemIcon in _grid.get_children():
		icon.picked = icon == which and not icon.picked
		if icon.picked:
			_card.add_child(ItemCard.new(icon.item, 44))
	if _card.get_child_count() == 0:
		_card.add_child(ItemCard.line(Data.tables.strings.stash_sheet.hint, Color(Data.art.palette.ui_muted), "Muted"))
	await reveal(_layout)
	if is_instance_valid(which) and which.picked:
		_scroll.ensure_control_visible(which)


func place(layout: Layout) -> void:
	_grid.columns = COLUMNS_COMPACT if layout.compact else COLUMNS
	super(layout)
