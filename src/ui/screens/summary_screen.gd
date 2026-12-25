# The end of a run in numbers, over the fading board.
class_name SummaryScreen
extends Screen

var _params := {}
var _next: Button
var _body := VBoxContainer.new()


func _init() -> void:
	super(0.86)
	_body.add_theme_constant_override("separation", 12)
	_body.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(_body)
	_next = button(Data.tables.strings.summary.next, func() -> void: go.emit("hub" if _params.abandoned else "reaper", _params))


# params: {board, stats: RunStats, seconds, best, widens: threats newly open to growth, abandoned}
func open(params: Dictionary) -> void:
	_params = params
	empty(_body)
	var s: Dictionary = Data.tables.strings.summary
	var board: Board = params.board
	var stats: RunStats = params.stats
	_body.add_child(SectionHeader.new(s.abandoned if params.abandoned else s.title))
	label(s.defeated.format({"threat": board.threat}), "threat", "Header", HORIZONTAL_ALIGNMENT_CENTER, _body).add_theme_font_size_override("font_size", 26)
	if stats.killer != "":
		label(Data.tables.strings.died_by.format({"cause": LogFormatter.cause(stats.killer, Data.tables)}), "ui_text", "", HORIZONTAL_ALIGNMENT_CENTER, _body)
	if params.best:
		label(s.best, "ui_gold", "", HORIZONTAL_ALIGNMENT_CENTER, _body)
	if not params.widens.is_empty():
		label(s.widens.format({"marks": " and ".join(params.widens.map(func(v: float) -> String: return str(int(v))))}), "ui_gold", "", HORIZONTAL_ALIGNMENT_CENTER, _body)
	var heads := HBoxContainer.new()
	_body.add_child(heads)
	for head: Array in [[s.time, "%d:%02d" % [params.seconds / 60, params.seconds % 60]], [s.turns, str(board.turn)], [s.level, str(board.hero.level)]]:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation", 0)
		label(head[1], "ui_text", "Header", HORIZONTAL_ALIGNMENT_CENTER, column).add_theme_font_size_override("font_size", 24)
		label(head[0], "ui_muted", "Muted", HORIZONTAL_ALIGNMENT_CENTER, column)
		heads.add_child(column)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	_body.add_child(list)
	for row: Array in [["sword", s.kills, stats.kills], ["hammer", s.dealt, stats.dealt], ["heart", s.taken, stats.taken], ["lightning", s.hexes, stats.hexes],
			["star", s.combo, "x%d" % stats.best_combo], ["treasure", s.items, stats.items], ["coin", s.gold, board.hero.gold]]:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 10)
		line.add_child(Icon.new(row[0], Color(Data.art.palette.ui_gold), 18))
		label(row[1], "ui_text", "", HORIZONTAL_ALIGNMENT_LEFT, line)
		label(str(row[2]), "ui_text", "", HORIZONTAL_ALIGNMENT_RIGHT, line)
		list.add_child(line)
	if not board.hero.worn.is_empty():
		_body.add_child(SectionHeader.new(s.worn))
		var icons := HBoxContainer.new()
		icons.alignment = BoxContainer.ALIGNMENT_CENTER
		icons.add_theme_constant_override("separation", 10)
		for item: Dictionary in board.hero.worn.values():
			var icon := ItemIcon.new(item)
			icon.disabled = true
			icons.add_child(icon)
		_body.add_child(icons)
	ready_for_enter(_next)


func back() -> String:
	return "summary"
