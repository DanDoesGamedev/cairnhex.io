# The long version of a tip, or of everything in the info panel.
class_name DetailSheet
extends Sheet

var _heading: Label
var _lead := Label.new()
var _rows := VBoxContainer.new()
var _scroll := ScrollContainer.new()


func _init() -> void:
	super("")
	_heading = box.get_child(0).get_child(1)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var all := VBoxContainer.new()
	all.size_flags_horizontal = SIZE_EXPAND_FILL
	all.add_theme_constant_override("separation", 10)
	_rows.add_theme_constant_override("separation", 10)
	_lead.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	all.add_child(_lead)
	all.add_child(_rows)
	_scroll.add_child(all)
	box.add_child(_scroll)
	add_button(Data.tables.strings.menu_close)


func open_tip(tip: Dictionary, layout: Layout) -> void:
	_open(tip.title, tip.text + ("\n\n" + tip.detail if tip.detail != "" else ""), [], layout)


func open_info(info: Dictionary, layout: Layout) -> void:
	_open(info.title, info.text, info.stats + info.tags, layout)


func _open(title: String, text: String, tips: Array, layout: Layout) -> void:
	_heading.text = title
	_lead.text = text
	for old in _rows.get_children():
		old.free()
	for tip: Dictionary in tips:
		_rows.add_child(_row(tip))
	_rows.visible = not tips.is_empty()
	show()
	_scroll.scroll_vertical = 0
	for i in 2: # wrapped text needs a frame to settle
		place(layout)
		await get_tree().process_frame
	_scroll.custom_minimum_size.y = minf(_scroll.get_child(0).get_combined_minimum_size().y, layout.size.y * 0.6)
	place(layout)


func _row(tip: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := Icon.new(tip.icon, Color(Data.art.palette[tip.get("color", "ui_gold")]), 20)
	icon.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(icon)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 0)
	row.add_child(words)
	var title := Label.new()
	title.text = tip.title if tip.value in ["", tip.title] or tip.has("color") else "%s  %s" % [tip.title, tip.value]
	words.add_child(title)
	var body := Label.new()
	body.text = "%s %s" % [tip.text, tip.detail]
	body.theme_type_variation = "Muted"
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(body)
	return row
