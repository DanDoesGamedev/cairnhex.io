# Hidden playtest panel: ?dev=1, backquote or a three-finger tap. Rows come from data/dev_actions.json.
class_name DevPanel
extends Control

signal tunable_changed(key: String, new_board: bool)
signal action_pressed(action: String)

const MAX_LINES := 10
const FINE := ["camera_follow", "match_size_bonus", "combo_step", "modifier_rate", "anim_speed"] # nudged by 0.1

var layout: Layout
var _readout := Label.new()
var _log := Label.new()
var _panel := PanelContainer.new()
var _scroll := ScrollContainer.new()
var _tab := Button.new()
var _toggles: Array[Button] = []
var _lines: PackedStringArray = []
var _nudge_keys: Array = []
var _nudge_at := 0
var _nudge_label := Label.new()


func setup(l: Layout) -> void:
	layout = l
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_tab.text = "DEV"
	_tab.focus_mode = Control.FOCUS_NONE
	_tab.pressed.connect(func() -> void:
		_panel.visible = not _panel.visible
		_place())
	_panel.visible = false
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(_scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(box)
	box.add_child(_readout)
	for row: Dictionary in Data.tables.dev_actions.values():
		box.add_child(_row(row))
	_log.theme_type_variation = "Muted"
	_log.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for label: Label in [_readout, _log]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_log)
	add_child(_panel)
	add_child(_tab)
	layout.layout_changed.connect(_place)


func toggle() -> void:
	visible = not visible
	_place()


func log_turn(events: Array[Dictionary]) -> void:
	var counts := {}
	var parts: PackedStringArray = []
	for e in events:
		if e.type in ["move", "spawn", "despawn"]:
			counts[e.type] = counts.get(e.type, 0) + 1
		elif e.type == "shift":
			parts.append("shift %s" % Hex.Dir.find_key(e.dir))
		elif e.type == "blocked":
			parts.append("blocked %s (%s)" % [Hex.Dir.find_key(e.dir), e.reason])
		elif e.type == "bump":
			parts.append("bump -%d/-%d" % [e.dealt, e.taken])
		elif e.type == "round":
			parts.append("round %d, threat %d" % [e.round, e.threat])
		else:
			parts.append(e.type)
	for type: String in counts:
		parts.append("%s x%d" % [type, counts[type]])
	_lines.insert(0, ", ".join(parts))
	_lines = _lines.slice(0, MAX_LINES)
	_log.text = "\n".join(_lines)
	if visible:
		print(JSON.stringify(events))


func set_readout(text: String) -> void:
	_readout.text = text


func _place() -> void:
	var m: float = Data.tunables.layout.margin
	var w := layout.size.x
	var portrait := layout.mode == Layout.Mode.PORTRAIT
	var panel_w := w - 16.0 if portrait else 340.0
	var panel_h := layout.size.y * (0.42 if portrait else 0.8)
	_panel.size = Vector2(panel_w, panel_h)
	_panel.position = Vector2(8, layout.size.y - panel_h - 8 - layout.inset_bottom)
	_tab.size = Vector2(64, 44)
	if _panel.visible:
		_tab.position = _panel.position + Vector2(panel_w - 64, -44)
	elif portrait:
		_tab.position = Vector2(w - 64 - m, layout.size.y - layout.action_height() - Data.tunables.layout.event_strip - 52)
	else:
		_tab.position = Vector2(layout.side_width() + layout.inset_left + m, layout.info_area().position.y - 44 - m if layout.docks_info() else layout.size.y - 44 - m)


func _row(row: Dictionary) -> Control:
	var box := HBoxContainer.new()
	match String(row.type):
		"toggle":
			var label := Label.new()
			label.text = row.label
			label.custom_minimum_size.x = 84
			box.add_child(label)
			var choices := HFlowContainer.new() # wraps on narrow phones
			choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			box.add_child(choices)
			for option: Variant in row.options:
				var b := _button(row.get("names", {}).get(_text(option), _text(option)))
				b.toggle_mode = true
				b.set_meta("key", row.key)
				b.set_meta("value", option)
				b.pressed.connect(func() -> void:
					Data.tunables[row.key] = option
					refresh()
					tunable_changed.emit(row.key, row.get("new_board", false)))
				_toggles.append(b)
				choices.add_child(b)
		"action":
			var b := _button(row.label)
			b.pressed.connect(func() -> void: action_pressed.emit(row.action))
			box.add_child(b)
		"nudge":
			_nudge_keys = Data.tunables.keys().filter(func(k: String) -> bool: return Data.tunables[k] is float)
			_nudge_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_nudge_label.size_flags_stretch_ratio = 3.0
			_nudge_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			var steps := {"<": [-1, 0], ">": [1, 0], "-": [0, -1], "+": [0, 1]}
			for text: String in ["<", ">", "-", "+"]:
				if text == "-":
					box.add_child(_nudge_label)
				var b := _button(text)
				b.pressed.connect(_nudge.bind(steps[text][0], steps[text][1]))
				box.add_child(b)
			_nudge(0, 0)
	return box


# `move` picks another tunable; `change` nudges its value by about a tenth.
func _nudge(move: int, change: int) -> void:
	_nudge_at = posmod(_nudge_at + move, _nudge_keys.size())
	var key: String = _nudge_keys[_nudge_at]
	var value: float = Data.tunables[key]
	if change != 0:
		var step := 0.1 if key in FINE else maxf(1.0, roundf(value / 10.0))
		Data.tunables[key] = maxf(0.0, snappedf(value + step * change, 0.1))
		refresh()
		tunable_changed.emit(key, key == "board_radius")
	_nudge_label.text = "%s\n%s" % [key, _text(Data.tunables[key])]


func refresh() -> void:
	for b in _toggles:
		b.set_pressed_no_signal(str(Data.tunables[b.get_meta("key")]) == str(b.get_meta("value")))


# JSON numbers are always floats; show 6, not 6.0.
func _text(v: Variant) -> String:
	return str(int(v)) if v is float and v == floorf(v) else str(v)


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(44, 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	return b
