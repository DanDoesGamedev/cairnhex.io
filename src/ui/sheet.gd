# A panel over a dimmed screen: the menu, the combat log and the end of a run.
class_name Sheet
extends ColorRect

var box := VBoxContainer.new()
var _panel := PanelContainer.new()


func _init(title: String, dismissable := true) -> void:
	color = Color(Color(Data.art.palette.bg), 0.7)
	visible = false
	if dismissable:
		gui_input.connect(func(e: InputEvent) -> void:
			if e is InputEventMouseButton and e.pressed:
				hide())
	box.add_theme_constant_override("separation", 10)
	box.add_child(SectionHeader.new(title))
	_panel.add_child(box)
	add_child(_panel)


func add_label(muted := false) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if muted:
		l.theme_type_variation = "Muted"
	box.add_child(l)
	return l


func add_button(text: String, action := Callable(), closes := true) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.focus_mode = Control.FOCUS_NONE
	if closes:
		b.pressed.connect(hide)
	if action.is_valid():
		b.pressed.connect(action)
	box.add_child(b)
	return b


func place(layout: Layout) -> void:
	size = layout.size
	var m: float = Data.tunables.layout.margin
	_panel.size = Vector2(minf(size.x - m * 2, 360), 0)
	var low := layout.mode == Layout.Mode.PORTRAIT
	_panel.position = Vector2((size.x - _panel.size.x) / 2.0,
		size.y - _panel.size.y - m * 2 - layout.inset_bottom if low else (size.y - _panel.size.y) / 2.0)
