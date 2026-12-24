# A full-screen page between runs: one centred column that scrolls when it has to.
class_name Screen
extends Control

signal go(to: String, params: Dictionary)

var layout: Layout
var width := 460.0
var box := VBoxContainer.new()
var _shade := ColorRect.new()
var _scroll := ScrollContainer.new()


func _init(shade: float) -> void:
	_shade.color = Color(Color(Data.art.palette.bg), shade)
	add_child(_shade)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.size_flags_horizontal = SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	_scroll.add_child(box)
	add_child(_scroll)


# Fills the page from `params`. Called each time it is shown.
func open(_params: Dictionary) -> void:
	pass


# The back button or Esc. The name of the page to return to, or "" to leave it to the browser.
func back() -> String:
	return "title"


func place() -> void:
	size = layout.size
	_shade.size = size
	var w := minf(size.x - 32, width)
	var top := layout.inset_top + 16
	_scroll.position = Vector2((size.x - w) / 2.0, top)
	_scroll.size = Vector2(w, size.y - top - layout.inset_bottom - 20)
	box.custom_minimum_size.y = _scroll.size.y


func button(text: String, action: Callable, into: Container = box) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 48
	b.mouse_filter = MOUSE_FILTER_PASS # so a drag that starts on it still scrolls
	b.pressed.connect(action, CONNECT_DEFERRED) # it may rebuild the page the button is on
	into.add_child(b)
	return b


func label(text: String, color := "ui_text", kind := "", align := HORIZONTAL_ALIGNMENT_CENTER, into: Container = box) -> Label:
	var l := ItemCard.line(text, Color(Data.art.palette[color]), kind)
	l.horizontal_alignment = align
	into.add_child(l)
	return l


func empty(area: Control) -> void:
	for old in area.get_children():
		area.remove_child(old)
		old.queue_free()


func ready_for_enter(b: Button) -> void:
	if not DisplayServer.is_touchscreen_available():
		b.grab_focus.call_deferred()
