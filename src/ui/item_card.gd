# An item written out: icon, name in its rarity's colour, what kind it is, then what it does.
class_name ItemCard
extends VBoxContainer


func _init(item: Dictionary, icon_side := 56.0) -> void:
	var info := Describe.item(item, Data.tables)
	var p: Dictionary = Data.art.palette
	add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var icon := ItemIcon.new(item, icon_side)
	icon.disabled = true
	icon.focus_mode = FOCUS_NONE
	icon.size_flags_vertical = SIZE_SHRINK_BEGIN
	head.add_child(icon)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	head.add_child(words)
	words.add_child(line(info.title, Color(p[info.rarity]), "Header"))
	words.add_child(line(info.sub, Color(p.ui_muted), "Muted"))
	add_child(head)
	for entry: Dictionary in info.lines:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var color := Color(p.ui_gold if entry.special else p.ui_text)
		var mark := Icon.new(entry.icon, color, 16)
		mark.size_flags_vertical = SIZE_SHRINK_BEGIN
		mark.custom_minimum_size.y = 21
		row.add_child(mark)
		row.add_child(line(entry.text, color))
		add_child(row)


static func line(text: String, color: Color, kind := "") -> Label:
	var l := Label.new()
	l.text = text
	l.theme_type_variation = kind
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", color)
	return l


# What wearing it would change, gains in green and losses in red. Null when no number changes.
static func changes(hero: Dictionary, item: Dictionary) -> Control:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	for change: Array in Gear.compare(hero, item, Data.tables):
		var stat := Describe.stat_words(change[0], Data.tables)
		flow.add_child(line("%+d%s %s" % [change[1], stat.suffix, stat.name], Color(Data.art.palette["heal" if change[1] > 0 else "threat"])))
		flow.get_child(-1).autowrap_mode = TextServer.AUTOWRAP_OFF
		flow.get_child(-1).size_flags_horizontal = SIZE_FILL
	return flow if flow.get_child_count() > 0 else null
