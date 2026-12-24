# The reaper's blanket: keep one worn item, or some of the gold, or nothing.
class_name ReaperScreen
extends Screen

const EYES := [Vector2(0.12, 0.3), Vector2(0.88, 0.24), Vector2(0.3, 0.82), Vector2(0.7, 0.86), Vector2(0.5, 0.16), Vector2(0.06, 0.74), Vector2(0.94, 0.7)]

var _offer := {}
var _picked: Variant = null # an item, "gold" or null
var _doubts := 0 # times the player has said they want nothing
var _stage := Control.new() # the reaper and the blanket
var _things := Control.new()
var _words := VBoxContainer.new()
var _foot := HBoxContainer.new()
var _spark: Button # with an empty blanket: lit by a spark running round it
var _clock := 0.0
var _calm := UrlFlags.prefers_reduced_motion()


func _init() -> void:
	super(1.0)
	_shade.color = Color.BLACK
	_stage.custom_minimum_size.y = 300
	_stage.size_flags_vertical = SIZE_EXPAND_FILL
	_stage.draw.connect(_draw_stage)
	_stage.resized.connect(_lay_out)
	_stage.add_child(_things)
	box.add_child(_stage)
	_words.add_theme_constant_override("separation", 10)
	box.add_child(_words)
	_foot.add_theme_constant_override("separation", 12)
	box.add_child(_foot)


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _calm:
		_clock += delta
		_stage.queue_redraw()
		if _spark:
			_spark.queue_redraw()


# params: {board}
func open(params: Dictionary) -> void:
	_offer = Legacy.offer(params.board.hero, Data.ctx(Rng.current))
	_picked = null
	_doubts = 0
	_clock = 0.0
	empty(_things)
	for item: Dictionary in _offer.items:
		var icon := ItemIcon.new(item, 72)
		icon.pressed.connect(_pick.bind(item))
		_things.add_child(icon)
	if _offer.gold > 0:
		var pile := GoldPile.new(_offer.gold)
		pile.pressed.connect(_pick.bind("gold"))
		_things.add_child(pile)
	_show()
	_lay_out()


func back() -> String:
	if _picked != null or _doubts > 0:
		_pick(null)
	return "reaper"


func _pick(what: Variant) -> void:
	_picked = what
	_doubts = 0
	_show()


func _show() -> void:
	var s: Dictionary = Data.tables.strings.reaper
	empty(_words)
	empty(_foot)
	_spark = null
	for thing: BaseButton in _things.get_children():
		thing.picked = _picked != null and (is_same(thing.get("item"), _picked) if thing is ItemIcon else _picked is String)
	if _things.get_child_count() == 0:
		label(s.empty, "ui_text", "", HORIZONTAL_ALIGNMENT_CENTER, _words)
		_spark = button(s.leave, _leave, _words)
		_spark.draw.connect(_draw_spark)
		ready_for_enter(_spark)
		return
	if _picked == null and _doubts == 0:
		_words.add_child(SectionHeader.new(s.title))
		label(s.lead, "ui_muted", "Muted", HORIZONTAL_ALIGNMENT_CENTER, _words)
		var nothing := button(s.nothing, _doubt, _foot)
		nothing.size_flags_horizontal = SIZE_EXPAND_FILL
		var yours := label(s.yours.format({"n": Save.data.stash.size()}), "ui_muted", "Muted", HORIZONTAL_ALIGNMENT_RIGHT, _foot)
		yours.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for item: Dictionary in Save.data.stash.slice(-3):
			var icon := ItemIcon.new(item, 32)
			icon.disabled = true
			icon.size_flags_vertical = SIZE_SHRINK_CENTER
			_foot.add_child(icon)
		return
	if _picked == null:
		label(s.nothing_sure if _doubts == 1 else s.nothing_very, "threat", "Header", HORIZONTAL_ALIGNMENT_CENTER, _words)
		button(s.nothing_yes, _doubt, _foot).size_flags_horizontal = SIZE_EXPAND_FILL
	elif _picked is String:
		label(s.gold.format(_offer), "treasure", "Header", HORIZONTAL_ALIGNMENT_CENTER, _words)
		label(s.gold_text, "ui_text", "", HORIZONTAL_ALIGNMENT_CENTER, _words)
		button(s.take, _take, _foot).size_flags_horizontal = SIZE_EXPAND_FILL
	else:
		_words.add_child(ItemCard.new(_picked))
		button(s.take, _take, _foot).size_flags_horizontal = SIZE_EXPAND_FILL
	button(s.back, _pick.bind(null), _foot).size_flags_horizontal = SIZE_EXPAND_FILL


func _doubt() -> void:
	_doubts += 1
	if _doubts > 2:
		_leave()
	else:
		_show()


func _take() -> void:
	if _picked is String:
		Save.data.meta.gold += _offer.gold
		Save.write()
	elif Save.stash_full():
		_show_swap(-1)
		return
	else:
		Save.keep(_picked)
	_leave()


# A full stash: something has to go, or the new item does.
func _show_swap(at: int) -> void:
	var s: Dictionary = Data.tables.strings.reaper
	empty(_words)
	empty(_foot)
	label(s.full, "ui_gold", "", HORIZONTAL_ALIGNMENT_CENTER, _words)
	if at >= 0:
		_words.add_child(ItemCard.new(Save.data.stash[at], 44))
	var grid := GridContainer.new()
	grid.columns = 7
	grid.size_flags_horizontal = SIZE_SHRINK_CENTER
	for i: int in Save.data.stash.size():
		var icon := ItemIcon.new(Save.data.stash[i], 44)
		icon.picked = i == at
		icon.mouse_filter = MOUSE_FILTER_PASS
		icon.pressed.connect(_show_swap.bind(i), CONNECT_DEFERRED)
		grid.add_child(icon)
	_words.add_child(grid)
	if at >= 0:
		button(s.swap, func() -> void:
			Save.data.stash.remove_at(at)
			Save.keep(_picked)
			_leave(), _foot).size_flags_horizontal = SIZE_EXPAND_FILL
	button(s.full_keep, _leave, _foot).size_flags_horizontal = SIZE_EXPAND_FILL


func _leave() -> void:
	go.emit("hub", {})


func _rug() -> Rect2:
	var w := minf(_stage.size.x, 420.0)
	var h := minf(150.0, _stage.size.y * 0.42)
	return Rect2((_stage.size.x - w) / 2.0, _stage.size.y - h - 8, w, h)


func _lay_out() -> void:
	var rug := _rug()
	var n := _things.get_child_count()
	var step := minf(96.0, (rug.size.x - 44.0) / maxi(n, 1))
	for i in n:
		var thing: Control = _things.get_child(i)
		thing.size = Vector2(72, 72)
		thing.position = Vector2(rug.get_center().x + (i - (n - 1) / 2.0) * step - 36, rug.get_center().y - 36)
	_stage.queue_redraw()


func _draw_stage() -> void:
	var rug := _rug()
	var b := TriBatch.new()
	var purple := Color(Data.art.palette.ancestral)
	var foot := rug.position.y + 14
	var s := minf(minf(rug.position.y * 0.95, rug.size.x * 1.05), 380.0)
	var t := Transform2D(0.0, Vector2(s, s), 0.0, Vector2(_stage.size.x / 2.0, foot))
	var robe := Color("#15131a")
	b.ellipse(t * Vector2(0, -0.5), Vector2(0.75, 0.62) * s, Color(purple, 0.0), Color(purple, 0.22), 36)
	# The scythe, then the robe with its arms spread over the blanket.
	b.line(t * Vector2(0.36, 0.02), t * Vector2(0.26, -0.92), s * 0.022, Color("#4a3a2c"))
	b.shape(t * PackedVector2Array([Vector2(0.28, -0.95), Vector2(0.06, -0.99), Vector2(-0.14, -0.9), Vector2(-0.28, -0.74), Vector2(-0.1, -0.85), Vector2(0.08, -0.89), Vector2(0.27, -0.87)]), Color("#8d979c"))
	b.shape(t * PackedVector2Array([Vector2(0, -0.86), Vector2(0.11, -0.78), Vector2(0.15, -0.6), Vector2(0.34, -0.42), Vector2(0.42, -0.2), Vector2(0.3, -0.24), Vector2(0.24, 0.0), Vector2(-0.24, 0.0),
		Vector2(-0.3, -0.24), Vector2(-0.42, -0.2), Vector2(-0.34, -0.42), Vector2(-0.15, -0.6), Vector2(-0.11, -0.78)]), robe)
	b.shape(t * PackedVector2Array([Vector2(0, -0.86), Vector2(-0.03, -0.62), Vector2(-0.12, -0.42), Vector2(-0.16, 0.0), Vector2(-0.24, 0.0), Vector2(-0.3, -0.24), Vector2(-0.42, -0.2), Vector2(-0.34, -0.42), Vector2(-0.15, -0.6), Vector2(-0.11, -0.78)]), robe.lightened(0.1))
	b.ellipse(t * Vector2(0.01, -0.68), Vector2(0.075, 0.1) * s, Color.BLACK, Color.BLACK, 18)
	for x: float in [-0.022, 0.042]:
		b.ellipse(t * Vector2(x, -0.68), Vector2(0.011, 0.008) * s, purple.lightened(0.5), Color.WHITE, 8)
	for x: float in [-0.4, 0.37]: # hands
		for f in 3:
			b.line(t * Vector2(x + f * 0.018, -0.21), t * Vector2(x + f * 0.024 - 0.012, -0.14), s * 0.013, Color("#d8cfb8"))
	# The blanket, rolled out towards the player, with smouldering edges.
	var rim: PackedVector2Array = []
	for corner: Vector2 in [Vector2(0.08, 0), Vector2(0.92, 0), Vector2(1, 1), Vector2(0, 1)]:
		rim.append(rug.position + corner * rug.size)
	b.poly(rim, purple.darkened(0.72), purple.darkened(0.5))
	for i in 4:
		var from := rim[i]
		var to := rim[(i + 1) % 4]
		var steps := int(from.distance_to(to) / 14.0)
		for k in steps:
			var heat := 0.5 + 0.5 * sin(_clock * 2.3 + k * 1.7 + i * 2.0)
			b.line(from.lerp(to, k / float(steps)), from.lerp(to, (k + 1.0) / steps), 2.0 + heat * 2.0, Color(Data.art.palette.fire).lerp(purple, 1.0 - heat * 0.8))
	for i in EYES.size():
		_draw_eye(b, rug.position + EYES[i] * rug.size, i, purple)
	b.draw(_stage)


# Each eye blinks in its own time.
func _draw_eye(b: TriBatch, at: Vector2, i: int, purple: Color) -> void:
	var beat := fposmod(_clock + i * 1.37, 3.1 + i * 0.4)
	var open := 1.0 if beat > 0.5 else absf(beat - 0.25) * 4.0
	b.ellipse(at, Vector2(10, maxf(0.8, 5.5 * open)), purple.lightened(0.45), Color("#f4ead0"), 16)
	if open > 0.4:
		b.ellipse(at + Vector2(sin(_clock * 0.7 + i) * 3.0, 0), Vector2(2.6, 4.4 * open), Color.BLACK, Color.BLACK, 10)


func _draw_spark() -> void:
	var gold := Color(Data.art.palette.ui_gold).lightened(0.4)
	var around := 2.0 * (_spark.size.x + _spark.size.y)
	var b := TriBatch.new()
	for i in 18:
		var d := fposmod(_clock * 260.0 - i * 7.0, around)
		var at := Vector2(d, 0)
		if d > _spark.size.x:
			at = Vector2(_spark.size.x, d - _spark.size.x)
		if d > _spark.size.x + _spark.size.y:
			at = Vector2(around - _spark.size.y - d, _spark.size.y)
		if d > around - _spark.size.y:
			at = Vector2(0, around - d)
		b.ellipse(at, Vector2.ONE * (3.4 - i * 0.16), Color(gold, 1.0 - i / 18.0), Color(Color.WHITE, 1.0 - i / 18.0), 8)
	b.draw(_spark)


# The gold on the blanket.
class GoldPile extends BaseButton:
	var picked := false:
		set(v):
			picked = v
			queue_redraw()
	var _amount: int

	func _init(amount: int) -> void:
		_amount = amount
		custom_minimum_size = Vector2(72, 72)

	func _draw() -> void:
		if picked:
			draw_rect(Rect2(Vector2.ZERO, size), Color(Data.art.palette.select), false, 3.0)
		draw_set_transform(size / 2.0 + Vector2(0, -8))
		TokenPainter.draw_figure(self, 58, Data.art.rows.pickup_coins)
		draw_set_transform(Vector2.ZERO)
		Fx.text(self, Vector2(size.x / 2.0, size.y - 4), str(_amount), 20, Color(Data.art.palette.treasure).lightened(0.4))
