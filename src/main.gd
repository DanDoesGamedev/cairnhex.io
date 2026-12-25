# Runs a board: input -> sim -> view and HUD.
extends Node

var board: Board
var _queued := -1 # one direction may wait while a turn plays
var _last_dir := -1
var _last_move_ms := 0
var _moves := 0
var _blocked := 0
var _turns := 0 # moves that weren't blocked
var _matches := 0
var _match_turns := 0 # turns with at least one match
var _best_combo := 0
var _reversals := 0
var _stats_from_ms := 0
var _run := RunStats.new()
var _run_from_ms := 0
var _worn: Array = [] # what this run started with

@onready var _layout: Layout = $Layout
@onready var _baker: SubViewport = $Back/Baker # draws the stone once per layout, not every frame
@onready var _stone: ShaderMaterial = $Back/Baker/Stone.material
@onready var _view: BoardView = $BoardView
@onready var _input: DirInput = $DirInput
@onready var _hud: Hud = $Ui/Hud
@onready var _flow: Flow = $Ui/Flow
@onready var _dev: DevPanel = $Ui/DevPanel


func _ready() -> void:
	if not Data.errors.is_empty():
		set_process(false)
		_view.hide()
		_show_errors()
		return
	var ui_theme := ThemeBuilder.build(Data.art)
	_hud.theme = ui_theme
	_dev.theme = ui_theme
	_flow.theme = ui_theme
	for key: String in ["bg", "backdrop", "backdrop_light"]:
		_stone.set_shader_parameter(key, Color(Data.art.palette[key]))
	$Back/Backdrop.texture = _baker.get_texture()
	_input.view = _view
	_input.direction_chosen.connect(_on_direction)
	_input.preview_changed.connect(_on_preview)
	_input.inspected.connect(_on_inspected)
	_input.dev_toggled.connect(_dev.toggle)
	_input.tapped_hero.connect(_view.skip)
	_view.coin_target = _hud.gold_at
	_view.finished.connect(_on_slide_finished)
	_hud.setup(_layout)
	_hud.selection_changed.connect(_view.select)
	_input.tips = _hud.tips
	_input.ring = _hud.ring
	_hud.dir_pressed.connect(_on_direction)
	_hud.dir_hovered.connect(_on_preview)
	_hud.cardinal_pressed.connect(_input.choose_cardinal)
	_hud.abandoned.connect(_end_run.bind(true))
	_hud.sheet_done.connect(_on_sheet_done, CONNECT_DEFERRED) # the next sheet replaces the button just pressed
	_hud.sheet_closed.connect(_settle, CONNECT_DEFERRED)
	_hud.gear_changed.connect(_on_gear_changed)
	_input.blocked = func() -> bool: return _flow.page != "" or _hud.busy()
	_flow.setup(_layout)
	_flow.run_started.connect(_on_run_started)
	_flow.page_changed.connect(_on_page_changed)
	_flow.back_in_run.connect(_hud.back)
	AudioServer.set_bus_mute(0, Save.data.settings.get("muted", false))
	_dev.setup(_layout)
	_dev.tunable_changed.connect(_on_tunable_changed)
	_dev.action_pressed.connect(_on_dev_action)
	_dev.refresh()
	_layout.layout_changed.connect(_on_layout_changed)
	new_board()
	_hud.refresh()
	_layout.refresh()
	if UrlFlags.read("dev") == "1":
		_dev.toggle()
	if UrlFlags.read("play") != "1":
		_flow.open("title")


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_flow.back()


func _process(_delta: float) -> void:
	if _dev.visible:
		_dev.set_readout(_readout())


func new_board() -> void:
	Rng.reseed(Rng.current.seed_value) # rewind the streams so a seed always gives the same board
	board = Board.generate(int(Data.tunables.board_radius), Data.ctx(Rng.current), _worn, Save.data.meta.best_threat)
	_run = RunStats.new()
	_run_from_ms = Time.get_ticks_msec()
	_input.board = board
	_queued = -1
	_view.show_board(board)
	_hud.on_board(board)


func _on_run_started(worn: Array) -> void:
	_worn = worn
	if board.turn > 0 or not worn.is_empty():
		_on_dev_action("new_board")


# The board shows during a run and, dimmed, behind the summary.
func _on_page_changed(page: String) -> void:
	_view.visible = page in ["", "summary"]
	_hud.visible = page == ""
	if OS.has_feature("web"): # the link would be tapped by accident during a run
		JavaScriptBridge.eval("document.querySelector('.quit').style.display=%s?'':'none'" % str(page == "title" or (page == "" and _layout.mode == Layout.Mode.LANDSCAPE and not _layout.compact)))


func _end_run(abandoned := false) -> void:
	if _flow.page != "":
		return
	var ctx := Data.ctx(Rng.current)
	var had := Legacy.grow_marks(Save.data.meta.best_threat, ctx)
	var best := Save.end_run(board.threat)
	var widens := Legacy.grow_marks(Save.data.meta.best_threat, ctx).values().slice(had.size())
	_flow.open("summary", {"board": board, "stats": _run, "best": best, "widens": widens, "abandoned": abandoned, "seconds": (Time.get_ticks_msec() - _run_from_ms) / 1000})


# Between turns: death, then finds, then perks, then the queued move. Asked again whenever a sheet closes.
func _settle() -> void:
	if _flow.page != "" or _view.playing or _hud.busy():
		return
	if board.hero.hp <= 0:
		_queued = -1
		_end_run()
	elif not board.hero.finds.is_empty():
		_queued = -1
		_hud.offer_loot()
	elif board.hero.picks > 0:
		_queued = -1
		_hud.offer_perk(Data.ctx(Rng.current))
	elif _queued >= 0:
		var dir := _queued
		_queued = -1
		_on_direction(dir)


func _on_sheet_done() -> void:
	_on_gear_changed()
	_settle()


func _on_gear_changed() -> void:
	_hud.refresh_hero()
	_view.show_board(board) # a new speed changes who strikes first


# While the player holds a swipe or points at a hex: show the move before it is made.
func _on_preview(dir: int) -> void:
	var events: Array[Dictionary] = []
	if dir >= 0 and Data.tunables.preview_enabled and not _view.playing:
		events = Turn.preview(board, dir, Data.ctx(Rng.current))
	_view.show_preview(events)
	_hud.show_preview(events)


func _on_direction(dir: int) -> void:
	if _view.playing:
		if _queued < 0:
			_queued = dir
		if Data.tunables.tap_skips:
			_view.skip()
		return
	if board.hero.hp <= 0 or _flow.page != "" or _hud.busy():
		return
	_count(dir)
	Input.vibrate_handheld(int(Data.tunables.haptic_ms))
	var events := Turn.resolve(board, dir, Data.ctx(Rng.current))
	if events.is_empty():
		return
	if events[0].type == "blocked":
		_blocked += 1
	else:
		_turns += 1
	var matched := events.filter(func(e: Dictionary) -> bool: return e.type == "match")
	_matches += matched.size()
	if not matched.is_empty():
		_match_turns += 1
		_best_combo = maxi(_best_combo, matched[-1].combo)
	_run.add(events)
	_hud.on_turn(events, board)
	_dev.log_turn(events)
	_view.play(events)


# With the dev panel's paint on, inspecting a hex changes its modifier instead.
func _on_inspected(at: Vector2) -> void:
	var h := _view.hex_at(at)
	var paint: String = Data.tunables.dev_paint
	if paint == "off" or not board.cells.has(h) or h == board.hero_at:
		_hud.select(_view.uid_at(at))
	elif not _view.playing:
		board.cells[h].modifier = "" if board.cells[h].modifier == paint else paint
		_view.show_board(board)


func _on_slide_finished() -> void:
	if _dev.visible:
		var problem := _view.desync()
		if problem != "":
			push_error("view desync: " + problem)
	_settle()


func _on_layout_changed() -> void:
	var zone := _layout.board_zone()
	_view.fit(zone)
	_queued = -1
	if board:
		_settle() # refitting drops the animation that would have led here
	_on_page_changed(_flow.page)
	_baker.size = Vector2i(_layout.size)
	_baker.render_target_update_mode = SubViewport.UPDATE_ONCE
	_stone.set_shader_parameter("rect_size", _layout.size)
	_stone.set_shader_parameter("light_at", zone.get_center())
	_stone.set_shader_parameter("light_radius", maxf(zone.size.x, zone.size.y) * 0.85)


func _on_tunable_changed(_key: String, needs_new_board: bool) -> void:
	if needs_new_board:
		new_board()
	_hud.refresh()


func _on_dev_action(action: String) -> void:
	match action:
		"same_board":
			new_board()
		"new_board":
			Rng.reseed(Rng.new_seed())
			new_board()
		"find_magic", "find_rare":
			board.hero.finds.append(Items.roll(maxi(board.threat, 1), 0.0, Data.ctx(Rng.current), action.trim_prefix("find_")))
			_settle()
		"level_up":
			Perks.level_up(board.hero, Data.tables)
			_hud.refresh_hero()
			_settle()
		"threat_up":
			board.threat += 1
			_hud.refresh_hero()
		"gold_up":
			board.hero.gold += 50
			_hud.refresh_hero()
		"die":
			board.hero.hp = 0
			_settle()
		"wipe_save":
			Save.wipe()
			_flow.open("title")
		"copy_save":
			DisplayServer.clipboard_set(JSON.stringify(Save.data))
		"paste_save":
			if Save.restore(DisplayServer.clipboard_get()):
				Save.write()
				_flow.open("title")
		"reset_stats":
			_moves = 0
			_blocked = 0
			_turns = 0
			_matches = 0
			_match_turns = 0
			_best_combo = 0
			_reversals = 0
			_stats_from_ms = Time.get_ticks_msec()


# A quick move straight back usually means the first one was a mistake (playtest issue #20).
func _count(dir: int) -> void:
	var now := Time.get_ticks_msec()
	if _moves == 0:
		_stats_from_ms = now
	if dir == Hex.opposite(_last_dir) and now - _last_move_ms < Data.tunables.reversal_window_ms:
		_reversals += 1
	_moves += 1
	_last_dir = dir
	_last_move_ms = now


func _readout() -> String:
	var minutes := maxf((Time.get_ticks_msec() - _stats_from_ms) / 60000.0, 1.0 / 60.0)
	var hex_width := Hex.hex_width(_view.hex_size, _view.pointy)
	var lines: PackedStringArray = [
		"Seed %d   %d FPS   %s" % [Rng.current.seed_value, Engine.get_frames_per_second(), Data.tunables.movement_model],
		"Turn %d   Threat %d   Hex %d px%s" % [board.turn, board.threat, hex_width,
			" (too small to tap)" if hex_width < Data.tunables.min_hex_width_px else ""],
		"Moves %d   Blocked %d   Reversals %d (%.1f/min)" % [_moves, _blocked, _reversals, _reversals / minutes if _moves > 0 else 0.0],
		"Matches %d   %.1f per 10 turns   %d%% of turns   Best combo x%d" % [_matches, _matches * 10.0 / maxi(1, _turns), roundi(_match_turns * 100.0 / maxi(1, _turns)), _best_combo],
	]
	return "\n".join(lines)


# Plain controls only: the theme and art may be what failed to load.
func _show_errors() -> void:
	var label := Label.new()
	label.text = "Cairnhex could not load its data:\n\n" + "\n".join(Data.errors)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 24)
	label.offset_top = 64
	$Ui.add_child(label)
	printerr(label.text)
