# The HUD. One set of nodes; portrait and landscape only place them differently.
class_name Hud
extends Control

signal dir_pressed(dir: int)
signal cardinal_pressed(cardinal: Vector2i)
signal new_board_pressed
signal dir_hovered(dir: int)
signal selection_changed(uid: int) # a hex, or InfoPanel.HERO or NOTHING

const LOG_LINES := 30

var layout: Layout
var tips := Tips.new()
var ring := HoldRing.new()
var _s: Dictionary = Data.tables.strings
var _p: Dictionary = Data.art.palette

var _top := Panel.new()
var _badge := Control.new()
var _name := Label.new()
var _hp: StatBar
var _state := HBoxContainer.new() # damage, armour and conditions
var _round := Control.new() # one block per turn of the round
var _turns := 0 # taken this round
var _info := InfoPanel.new()
var _detail := DetailSheet.new()
var _threat_panel := Panel.new()
var _threat_title := Label.new()
var _threat := Label.new()
var _menu_button := Button.new()
var _hint_panel := Panel.new()
var _hint := Label.new()
var _bottom := Panel.new()
var _pad := DirPad.new()
var _progress: PanelContainer
var _relics: PanelContainer
var _inventory: PanelContainer
var _menu: Sheet
var _log: Sheet
var _log_text: Label
var _death: Sheet
var _death_cause: Label
var _death_stats: Label
var _log_button := Button.new() # over the hint: opens the log
var _recent: Label # the last lines, on wide screens
var _lines: PackedStringArray = [] # newest first
var _now := "" # what the last turn did
var _killer := ""
var _board: Board
var _pad_toggle := Button.new()


func setup(l: Layout) -> void:
	layout = l
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hero: Dictionary = Data.tables.heroes.bladebound
	_hp = StatBar.new("heart", Color(_p.hp), Color(_p.hp_back))
	_name.text = hero.name
	_name.theme_type_variation = "Header"
	_name.clip_text = true
	_badge.draw.connect(_draw_badge.bind(Data.art.rows[hero.art]))
	_state.add_theme_constant_override("separation", 6)
	_round.draw.connect(_draw_round)
	Tips.put(_badge, {"icon": "heart", "title": hero.name, "text": _s.info.level.format({"level": int(hero.level)}), "detail": hero.text})
	_threat_title.theme_type_variation = "Muted"
	_threat.theme_type_variation = "Number"
	for label: Label in [_threat_title, _threat]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.clip_text = true # or the label grows to fit its first, zero-width layout
	_hint.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS # the log has the rest

	_menu_button.tooltip_text = _s.menu
	_menu_button.pressed.connect(func() -> void: _open(_menu))
	_menu_button.add_child(Icon.new("menu", Color(_p.ui_gold), 22))
	_pad_toggle.tooltip_text = _s.pad_toggle
	_pad_toggle.toggle_mode = true
	_pad_toggle.pressed.connect(func() -> void: layout.pad_visible = not layout.pad_visible)
	_pad_toggle.add_child(Icon.new("pad", Color(_p.ui_gold), 26))

	_pad.dir_hovered.connect(dir_hovered.emit)
	_log_button.flat = true
	_log_button.tooltip_text = _s.log
	_log_button.pressed.connect(func() -> void: _open(_log))
	_pad.dir_pressed.connect(dir_pressed.emit)
	_pad.cardinal_pressed.connect(cardinal_pressed.emit)

	_progress = _card(_s.progress, _progress_track(), _s.stage)
	_relics = _card(_s.relics, _relic_slots(), _s.relics_locked)
	_inventory = _card(_s.log, null, "")
	_recent = _inventory.get_child(0).get_child(1)
	_recent.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_recent.clip_text = true # or its first, zero-width layout stretches the card
	_recent.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for n: Control in [_top, _threat_panel, _hint_panel, _bottom, _progress, _relics, _inventory, _badge, _name, _hp, _state, _threat_title, _threat, _round, _hint]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE # swipes may start anywhere but on a button
		add_child(n)
	for n: Control in [_log_button, _pad, _menu_button, _pad_toggle, _info]:
		add_child(n)
	_info.details_pressed.connect(func(info: Dictionary) -> void: _detail.open_info(info, layout))
	_info.closed.connect(select.bind(InfoPanel.NOTHING))
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b: Button in [_log_button, _menu_button, _pad_toggle]:
		b.focus_mode = Control.FOCUS_NONE # arrow keys belong to the board
	_build_sheets()
	layout.layout_changed.connect(_place)


# Call after a tunable that changes the pad or the hint text.
func refresh() -> void:
	_pad.rebuild()
	_show_hint()
	_place()


func on_board(board: Board) -> void:
	_lines.clear()
	_now = ""
	_death.hide()
	_info.update(board)
	selection_changed.emit(_info.selected())
	_show_board(board)
	_show_hint()


func select(uid: int) -> void:
	_info.select(uid)
	selection_changed.emit(uid)


func on_turn(events: Array[Dictionary], board: Board) -> void:
	_show_board(board)
	_info.follow(events)
	_info.update(board)
	selection_changed.emit(_info.selected())
	for e in events:
		if e.type == "hero_died":
			_killer = e.cause
	_now = LogFormatter.line(events, Data.tables)
	if _now != "" and events[0].type != "blocked":
		_lines.insert(0, _now)
		_lines = _lines.slice(0, LOG_LINES)
	_show_hint()


# The line the previewed turn would log; no events puts the usual line back.
func show_preview(events: Array[Dictionary]) -> void:
	var line := LogFormatter.line(events, Data.tables)
	if events.any(func(e: Dictionary) -> bool: return e.type == "hero_died"):
		line = _s.preview_death
	_hint.modulate = Color(_p.ui_gold) if line != "" else Color.WHITE
	if line != "":
		_hint.text = line
	else:
		_show_hint()


func show_death(board: Board) -> void:
	_death_cause.text = _s.died_by.format({"cause": LogFormatter.cause(_killer, Data.tables)})
	_death_stats.text = _s.died_stats.format({"turn": board.turn, "threat": board.threat, "kills": board.hero.kills, "gold": board.hero.gold, "matches": board.hero.matches, "best_combo": board.hero.best_combo})
	_open(_death)


func _open(sheet: Sheet) -> void:
	sheet.show()
	_log_text.text = "\n".join(_lines) if not _lines.is_empty() else String(_s.log_empty)
	await get_tree().process_frame # labels only know their height once shown
	sheet.place(layout)


func _show_board(board: Board) -> void:
	_board = board
	_threat.text = str(board.threat)
	var of := int(Data.tunables.round_turns)
	_turns = board.turn % of
	var climb := of * int(Data.tunables.rounds_per_threat)
	var words := {"left": climb - board.turn % climb, "rounds": int(Data.tunables.rounds_per_threat), "round": board.turn / of + 1, "turn": _turns, "of": of, "threat": board.threat, "marks": ", ".join(Data.tunables.grow_at.values().map(func(v: float) -> String: return str(int(v))))}
	_threat_title.text = _s.threat if layout.mode == Layout.Mode.PORTRAIT else String(_s.round).format(words)
	Tips.put(_threat, {"icon": "skull", "title": _s.info.threat, "text": _s.info.threat_text.format(words), "detail": _s.info.threat_detail.format(words)})
	Tips.put(_round, {"icon": "round", "title": _s.info.round.format(words), "text": _s.info.round_text.format(words), "detail": _s.info.round_detail.format(words)})
	_round.queue_redraw()
	var health := Describe.health(board.hero, Data.tables)
	_hp.set_values(board.hero.hp, Stats.max_hp(board.hero, Data.tables), board.hero.armour)
	Tips.put(_hp, health)
	for old in _state.get_children():
		old.free()
	var shown: Array[Dictionary] = [Describe.damage(board.hero, "melee", Data.tables), Describe.gold(board.hero, Data.tables)]
	for tip in Describe.conditions(board.hero, Data.tables):
		if not Data.tables.conditions[tip.id].get("stacks", false):
			tip.value = ""
		shown.append(tip)
	for tip in shown:
		var chip := Chip.new(tip)
		chip.custom_minimum_size.x = 18
		_state.add_child(chip)


# Where the gold counter is on screen.
func gold_at() -> Vector2:
	return (_state.get_child(1) as Control).get_global_rect().get_center()


func _show_hint() -> void:
	_recent.text = "\n".join(_lines.slice(0, 5)) if not _lines.is_empty() else String(_s.log_empty)
	var key := "hint_%s%s" % [Data.tunables.movement_model, "" if DisplayServer.is_touchscreen_available() else "_keys"]
	_hint.text = _now if _now != "" else String(_s[key])


func _place() -> void:
	var l: Dictionary = Data.tunables.layout
	var w := layout.size.x
	var h := layout.size.y
	var m: float = l.margin
	var pad := layout.pad_visible
	var landscape := layout.mode == Layout.Mode.LANDSCAPE
	var roomy := landscape and not layout.compact
	_pad.visible = pad
	_pad_toggle.set_pressed_no_signal(pad)
	_threat_panel.visible = landscape
	_bottom.visible = pad and not landscape
	_name.visible = landscape # no room beside the threat on a phone
	for n: Control in [_progress, _relics, _inventory]:
		n.visible = roomy

	if not landscape:
		var top := layout.inset_top
		_put(_top, -1, -1, w + 2, top + l.top_bar + 1)
		_put(_badge, l.quit_width + m, top + 10, 44, 44)
		var x: float = l.quit_width + m + 52
		_put(_menu_button, w - 48 - 8, top + 8, 48, 48)
		_put(_threat_title, w - 122, top + 7, 60, 18)
		_put(_threat, w - 122, top + 24, 60, 32)
		_put(_state, x, top + 5, w - 126 - x, 26)
		_put(_round, 0, top + l.top_bar - 14, w, 14)
		_put(_hp, x, top + 34, w - 130 - x, 18)
		var bar := h - layout.action_height()
		_put(_hint_panel, -1, bar - l.event_strip, w + 2, l.event_strip + 1)
		_put(_hint, m, bar - l.event_strip, w - m * 2 - 48, l.event_strip)
		_put(_pad_toggle, w - 48 - 8, bar - l.event_strip, 48, l.event_strip)
		_put(_log_button, 0, bar - l.event_strip, w - 60, l.event_strip)
		_put(_bottom, -1, bar, w + 2, layout.action_height() + 1)
		_put(_pad, (w - _pad.custom_minimum_size.x) / 2.0, bar + 4, _pad.custom_minimum_size.x, _pad.custom_minimum_size.y)
	else:
		var side := layout.side_width() - m
		var x := m + layout.inset_left
		var y: float = l.quit_height + m
		_put(_menu_button, x + side - 48, 8, 48, 44)
		_put(_pad_toggle, x + side - 48 * 2 - 8, 8, 48, 44)
		_put(_top, x, y, side, 108)
		_put(_badge, x + 10, y + 12, 56, 84 if roomy else 56)
		_put(_name, x + 76, y + 10, side - 86, 26)
		_put(_hp, x + 76, y + 44, side - 88, 20)
		_put(_state, x + 76, y + 69, side - 88, 26)
		y += 108 + m
		_put(_threat_panel, x, y, side, 74)
		_put(_threat_title, x + 10, y + 20, side - 80, 24)
		_put(_threat, x + side - 70, y + 14, 60, 36)
		_put(_round, x + 8, y + 54, side - 16, 14)
		y += 74 + m
		_put(_progress, x, y, side, 0)
		_put(_relics, x, y + _progress.size.y + m, side, 0)
		_put(_hint_panel, x, h - 72 - m, side, 72)
		_put(_hint, x + 10, h - 72 - m, side - 20, 72)
		_put(_log_button, x, h - 72 - m, side, 72)

		x = w - side - m - layout.inset_right
		var foot := h - 14 # the version badge sits in this corner
		if pad:
			foot -= _pad.custom_minimum_size.y + m
			_put(_pad, x + (side - _pad.custom_minimum_size.x) / 2.0, foot, _pad.custom_minimum_size.x, _pad.custom_minimum_size.y)
		_put(_inventory, x, m, side, foot - m * 2)
	_hint.max_lines_visible = 3 if landscape else 2
	_name.add_theme_font_size_override("font_size", 14 if _name.size.x < 125 else 18)
	for bar: Panel in [_top, _hint_panel, _bottom]:
		bar.theme_type_variation = "" if landscape else "Bar"
	for b: Button in [_menu_button, _pad_toggle]:
		var icon: Control = b.get_child(0)
		icon.position = (b.size - icon.size) / 2.0
	_badge.queue_redraw()
	if _board:
		_show_board(_board) # the round title depends on the layout
	_info.place(layout.info_area(), layout.docks_info())
	selection_changed.emit(_info.selected())
	for sheet: Sheet in [_menu, _log, _death, _detail]:
		sheet.place(layout)


func _put(n: Control, x: float, y: float, w: float, h: float) -> void:
	n.position = Vector2(x, y)
	n.size = Vector2(w, h)


func _card(title: String, body: Control, note: String) -> PanelContainer:
	var card := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)
	box.add_child(SectionHeader.new(title))
	if body:
		box.add_child(body)
	var label := Label.new()
	label.text = note
	label.theme_type_variation = "Muted"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(label)
	return card


func _draw_round() -> void:
	var b := TriBatch.new()
	var of := int(Data.tunables.round_turns)
	var step := _round.size.x / of
	for i in of:
		b.line(Vector2(step * i + 2, _round.size.y - 4), Vector2(step * (i + 1) - 2, _round.size.y - 4), 4, Color(_p.threat if i < _turns else _p.hp_back))
	b.draw(_round)


# Five stops, the first two reached.
func _progress_track() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 20)
	Tips.put(c, {"icon": "round", "title": _s.info.progress, "text": _s.info.progress_text, "detail": ""})
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var b := TriBatch.new()
		var mid := c.size.y / 2.0
		b.line(Vector2(12, mid), Vector2(c.size.x - 12, mid), 1.5, Color(_p.ui_gold_dim))
		for i in 5:
			var at := Vector2(lerpf(12, c.size.x - 12, i / 4.0), mid)
			b.ellipse(at, Vector2(6, 6), Color(_p.ui_gold if i <= 1 else _p.ui_gold_dim))
			b.ellipse(at, Vector2(3.5, 3.5), Color(_p.ui_gold if i <= 1 else _p.bg))
		b.draw(c))
	return c


func _relic_slots() -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 3:
		var slot := HexButton.new("lock")
		slot.disabled = true
		slot.custom_minimum_size = Vector2(56, 60)
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		Tips.put(slot, {"icon": "lock", "title": _s.info.relic, "text": _s.info.relic_text, "detail": ""})
		row.add_child(slot)
	return row


func _draw_badge(row: Dictionary) -> void:
	var c := _badge.size / 2.0
	var r := minf(c.x, c.y)
	var b := TriBatch.new()
	b.ellipse(c, Vector2(r, r), Color(_p.ui_gold), Color(_p.ui_gold), 28)
	b.ellipse(c, Vector2(r, r) * 0.93, Color(_p.bg), Color(_p.stone_light), 28)
	b.draw(_badge)
	_badge.draw_set_transform(c + Vector2(0, r * 0.18))
	TokenPainter.draw_hero(_badge, r * 0.92, row)


func _build_sheets() -> void:
	_menu = Sheet.new(_s.menu)
	_menu.add_button(_s.menu_new, new_board_pressed.emit)
	var sound := _menu.add_button("", Callable(), false)
	var show_sound := func() -> void: sound.text = _s.sound_off if AudioServer.is_bus_mute(0) else _s.sound_on
	show_sound.call()
	sound.pressed.connect(func() -> void:
		AudioServer.set_bus_mute(0, not AudioServer.is_bus_mute(0))
		show_sound.call())
	_menu.add_button(_s.menu_close)
	_log = Sheet.new(_s.log)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 260
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_log.box.add_child(scroll)
	_log_text = Label.new()
	_log_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_log_text)
	_log.add_button(_s.menu_close)
	_death = Sheet.new(_s.died, false)
	_death_cause = _death.add_label()
	_death_stats = _death.add_label(true)
	_death.add_button(_s.new_run, new_board_pressed.emit)
	for sheet: Sheet in [_menu, _log, _death, _detail]:
		add_child(sheet)
	tips.opened.connect(func(tip: Dictionary) -> void: _detail.open_tip(tip, layout))
	add_child(tips)
	add_child(ring)
