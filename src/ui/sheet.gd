# A panel over a dimmed screen: the menu, the combat log, loot, the bag and perks.
class_name Sheet
extends ColorRect

var box := VBoxContainer.new()
var foot := BoxContainer.new() # stays put while the rest scrolls
var buttons: Array[Button] = []
var dismissable: bool
var _panel := PanelContainer.new()
var _scroll := ScrollContainer.new()


func _init(title: String, can_dismiss := true) -> void:
	dismissable = can_dismiss
	color = Color(Color(Data.art.palette.bg), 0.7)
	visible = false
	if dismissable:
		gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				hide())
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_child(SectionHeader.new(title))
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.add_child(box)
	foot.add_theme_constant_override("separation", 10)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.add_child(_scroll)
	column.add_child(foot)
	_panel.add_child(column)
	add_child(_panel)


func add_label(muted := false) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if muted:
		l.theme_type_variation = "Muted"
	box.add_child(l)
	return l


func add_button(text: String, action := Callable(), closes := true, pinned := false) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	if closes:
		b.pressed.connect(hide)
	if action.is_valid():
		b.pressed.connect(action)
	(foot if pinned else box).add_child(b)
	buttons.append(b)
	return b


# Shows it and fits it to its content, which only knows its height a frame or two later.
# With a keyboard at hand, the first button is ready for Enter.
func reveal(layout: Layout) -> void:
	show()
	for i in 3:
		place(layout)
		await get_tree().process_frame
	place(layout)
	if visible and not DisplayServer.is_touchscreen_available():
		for b in buttons:
			if b.is_visible_in_tree() and not b.disabled:
				b.grab_focus()
				return


func place(layout: Layout) -> void:
	size = layout.size
	foot.vertical = not layout.compact # a phone on its side has width to spare, but no height
	var m: float = Data.tunables.layout.margin
	var edge := layout.inset_top + layout.inset_bottom + m * 4 + 20
	foot.visible = foot.get_child_count() > 0
	if foot.visible:
		edge += foot.get_combined_minimum_size().y + 10
	_scroll.custom_minimum_size.y = minf(box.get_combined_minimum_size().y, size.y - edge)
	_panel.size = Vector2(minf(size.x - m * 2, 620 if layout.compact else 372), 0)
	var low := layout.mode == Layout.Mode.PORTRAIT
	_panel.position = Vector2((size.x - _panel.size.x) / 2.0,
		size.y - _panel.size.y - m * 2 - layout.inset_bottom if low else (size.y - _panel.size.y) / 2.0)
