# Stage 0 HUD. One set of nodes; portrait and landscape only place them differently.
class_name Hud
extends Control

signal dir_pressed(dir: int)
signal cardinal_pressed(cardinal: Vector2i)
signal new_board_pressed

var layout: Layout
var _s: Dictionary = Data.tables.strings
var _p: Dictionary = Data.art.palette

var _top := Panel.new()
var _badge := Control.new()
var _name := Label.new()
var _hp: StatBar
var _energy: StatBar
var _threat_panel := Panel.new()
var _threat_title := Label.new()
var _threat := Label.new()
var _menu_button := Button.new()
var _hint_panel := Panel.new()
var _hint := Label.new()
var _bottom := Panel.new()
var _hold := Button.new()
var _pad := DirPad.new()
var _progress: PanelContainer
var _relics: PanelContainer
var _inventory: PanelContainer
var _menu := ColorRect.new()
var _pad_toggle := Button.new()


func setup(l: Layout) -> void:
	layout = l
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hero: Dictionary = Data.tables.heroes.bladebound
	_hp = StatBar.new("heart", Color(_p.hp), Color(_p.hp_back))
	_hp.set_values(int(hero.hp), int(hero.hp))
	_energy = StatBar.new("gem", Color(_p.energy), Color(_p.energy).darkened(0.7))
	_energy.set_values(int(hero.energy), int(hero.energy))
	_name.text = hero.name
	_name.theme_type_variation = "Header"
	_name.clip_text = true
	_badge.draw.connect(_draw_badge.bind(Data.art.rows[hero.art]))
	_threat_title.text = _s.threat
	_threat_title.theme_type_variation = "Muted"
	_threat.theme_type_variation = "Number"
	for label: Label in [_threat_title, _threat]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.clip_text = true # or the label grows to fit its first, zero-width layout

	_menu_button.tooltip_text = _s.menu
	_menu_button.pressed.connect(func() -> void: _menu.visible = true)
	_menu_button.add_child(Icon.new("menu", Color(_p.ui_gold), 22))
	_pad_toggle.tooltip_text = _s.pad_toggle
	_pad_toggle.toggle_mode = true
	_pad_toggle.pressed.connect(func() -> void: layout.pad_visible = not layout.pad_visible)
	_pad_toggle.add_child(Icon.new("pad", Color(_p.ui_gold), 26))

	_hold.text = "%s\n%s" % [_s.hold, _s.hold_locked]
	_hold.disabled = true
	_hold.add_child(Icon.new("lock", Color(Color(_p.ui_gold), 0.5), 26))
	_pad.dir_pressed.connect(dir_pressed.emit)
	_pad.cardinal_pressed.connect(cardinal_pressed.emit)

	_progress = _card(_s.progress, _progress_track(), _s.stage)
	_relics = _card(_s.relics, _relic_slots(), _s.relics_locked)
	_inventory = _card(_s.inventory, null, _s.inventory_locked)
	for n: Control in [_top, _threat_panel, _hint_panel, _bottom, _progress, _relics, _inventory, _badge, _name, _hp, _energy, _threat_title, _threat, _hint]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE # swipes may start anywhere but on a button
		add_child(n)
	for n: Control in [_hold, _pad, _menu_button, _pad_toggle]:
		add_child(n)
	_pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for b: Button in [_hold, _menu_button, _pad_toggle]:
		b.focus_mode = Control.FOCUS_NONE # arrow keys belong to the board
	_build_menu()
	layout.layout_changed.connect(_place)


# Call after a tunable that changes the pad or the hint text.
func refresh() -> void:
	_pad.rebuild()
	_show_hint()
	_place()


func on_board(board: Board) -> void:
	_threat.text = str(board.threat)
	_show_hint()


func on_turn(events: Array[Dictionary]) -> void:
	for e in events:
		if e.type == "threat":
			_threat.text = str(e.total)
	if not events.is_empty() and events[0].type == "blocked":
		_hint.text = _s["blocked_" + events[0].reason]
	else:
		_show_hint()


func _show_hint() -> void:
	_hint.text = _s["hint_%s%s" % [Data.tunables.movement_model, "" if DisplayServer.is_touchscreen_available() else "_keys"]]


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
	_hold.visible = landscape or not pad
	_threat_panel.visible = landscape
	_bottom.visible = not landscape
	_energy.visible = landscape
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
		_put(_name, x, top + 7, w - 126 - x, 24)
		_put(_hp, x, top + 34, w - 130 - x, 18)
		var bar := h - layout.action_height()
		_put(_hint_panel, -1, bar - l.event_strip, w + 2, l.event_strip + 1)
		_put(_hint, m, bar - l.event_strip, w - m * 2 - 48, l.event_strip)
		_put(_pad_toggle, w - 48 - 8, bar - l.event_strip, 48, l.event_strip)
		_put(_bottom, -1, bar, w + 2, layout.action_height() + 1)
		_put(_hold, m, bar + m, w - m * 2, l.action_bar - m * 2 - 8)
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
		_put(_energy, x + 76, y + 72, side - 88, 20)
		y += 108 + m
		_put(_threat_panel, x, y, side, 64)
		_put(_threat_title, x + 14, y + 20, 60, 24)
		_put(_threat, x + side - 94, y + 14, 80, 36)
		y += 64 + m
		_put(_progress, x, y, side, 0)
		_put(_relics, x, y + _progress.size.y + m, side, 0)
		_put(_hint_panel, x, h - 72 - m, side, 72)
		_put(_hint, x + 10, h - 72 - m, side - 20, 72)

		x = w - side - m - layout.inset_right
		var hold_h := 72.0
		var foot := h - m - 14 - hold_h # 14: the version badge sits in this corner
		_put(_hold, x, foot, side, hold_h)
		if pad:
			foot -= _pad.custom_minimum_size.y + m
			_put(_pad, x + (side - _pad.custom_minimum_size.x) / 2.0, foot, _pad.custom_minimum_size.x, _pad.custom_minimum_size.y)
		_put(_inventory, x, m, side, foot - m * 2)
	_name.add_theme_font_size_override("font_size", 14 if _name.size.x < 125 else 18)
	for bar: Panel in [_top, _hint_panel, _bottom]:
		bar.theme_type_variation = "" if landscape else "Bar"
	var lock: Control = _hold.get_child(0)
	lock.position = Vector2(20 if _hold.size.x > 240 else 8, (_hold.size.y - lock.size.y) / 2.0)
	for b: Button in [_menu_button, _pad_toggle]:
		var icon: Control = b.get_child(0)
		icon.position = (b.size - icon.size) / 2.0
	_badge.queue_redraw()
	_menu.size = layout.size
	var sheet: Control = _menu.get_child(0)
	sheet.size = Vector2(minf(w - m * 2, 340), 0)
	sheet.position = Vector2((w - sheet.size.x) / 2.0, h - sheet.size.y - m * 2 - layout.inset_bottom if not landscape else (h - sheet.size.y) / 2.0)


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


# Five stops, the first one reached.
func _progress_track() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 20)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func() -> void:
		var b := TriBatch.new()
		var mid := c.size.y / 2.0
		b.line(Vector2(12, mid), Vector2(c.size.x - 12, mid), 1.5, Color(_p.ui_gold_dim))
		for i in 5:
			var at := Vector2(lerpf(12, c.size.x - 12, i / 4.0), mid)
			b.ellipse(at, Vector2(6, 6), Color(_p.ui_gold if i == 0 else _p.ui_gold_dim))
			b.ellipse(at, Vector2(3.5, 3.5), Color(_p.ui_gold if i == 0 else _p.bg))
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


func _build_menu() -> void:
	_menu.color = Color(Color(_p.bg), 0.7)
	_menu.visible = false
	_menu.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			_menu.visible = false)
	var sheet := PanelContainer.new()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	sheet.add_child(box)
	box.add_child(SectionHeader.new(_s.menu))
	var fresh := Button.new()
	fresh.text = _s.menu_new
	fresh.pressed.connect(new_board_pressed.emit)
	var close := Button.new()
	close.text = _s.menu_close
	for b: Button in [fresh, close]:
		b.custom_minimum_size.y = 48
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func() -> void: _menu.visible = false)
		box.add_child(b)
	_menu.add_child(sheet)
	add_child(_menu)
