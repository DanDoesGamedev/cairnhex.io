# Hovertext for display elements. Hover or tap an icon for a short note; double-click, right-click or hold it for a
# popup with the detail. Buttons don't get tips, because the same press would work the button.
#   Tips.put(node, {"icon", "title", "text", "detail"})
# A node with an empty tip only swallows taps, so they don't move the hero.
class_name Tips
extends Control

signal opened(tip: Dictionary)

const GROUP := "tips"
const WIDTH := 250.0

var skip := Callable() # func(node) -> bool: whether a node is out of reach for now
var _box := PanelContainer.new()
var _title := Label.new()
var _text := Label.new()
var _for: Control


static func put(n: Control, tip: Dictionary) -> void:
	n.set_meta("tip", tip)
	n.add_to_group(GROUP)


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 2)
	_title.theme_type_variation = "Header"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for n: Control in [_box, rows, _title, _text]:
		n.mouse_filter = MOUSE_FILTER_IGNORE
	rows.add_child(_title)
	rows.add_child(_text)
	_box.add_child(rows)
	_box.visible = false
	add_child(_box)


func _process(_delta: float) -> void:
	if _for and not (is_instance_valid(_for) and _for.is_visible_in_tree()):
		hide_tip()


# The smallest node with a tip under a point, or null.
func at(point: Vector2) -> Control:
	var best: Control = null
	for n: Control in get_tree().get_nodes_in_group(GROUP):
		if n.is_visible_in_tree() and not n.is_queued_for_deletion() and n.get_global_rect().has_point(point) and not (skip.is_valid() and skip.call(n)):
			if best == null or n.get_global_rect().get_area() <= best.get_global_rect().get_area():
				best = n
	return best


func show_for(n: Control) -> void:
	if n == null or n.get_meta("tip").is_empty():
		hide_tip()
		return
	if n == _for:
		return
	_for = n
	var tip: Dictionary = n.get_meta("tip")
	_title.text = tip.title
	_text.text = tip.text
	_text.custom_minimum_size.x = WIDTH
	_box.visible = true
	_box.size = Vector2.ZERO
	await get_tree().process_frame # the text only knows its height once laid out
	if not is_instance_valid(n) or n != _for:
		return
	_box.size = Vector2.ZERO
	var r := n.get_global_rect()
	var x := clampf(r.get_center().x - _box.size.x / 2.0, 6, maxf(6, size.x - _box.size.x - 6))
	var above := r.position.y - _box.size.y - 6
	_box.position = Vector2(x, above if above > 6 else r.end.y + 6)


func hide_tip() -> void:
	_for = null
	_box.visible = false


func open(n: Control) -> void:
	hide_tip()
	if not n.get_meta("tip").is_empty():
		opened.emit(n.get_meta("tip"))
