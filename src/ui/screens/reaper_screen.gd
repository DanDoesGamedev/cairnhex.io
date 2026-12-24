# The reaper's blanket: keep one worn item, or some of the gold, or nothing.
class_name ReaperScreen
extends Screen

var _offer := {}
var _picked: Variant = null # an item, "gold" or null
var _doubts := 0 # times the player has said they want nothing
var _stage := Control.new() # the scythe, with the rest on top of it
var _cloak := Control.new()
var _blanket := Control.new()
var _life := Control.new() # redrawn as it moves; the rest is drawn once, and a shader stirs the cloak
var _draught := ShaderMaterial.new()
var _fog := ShaderMaterial.new()
var _hands := Control.new()
var _things := Control.new()
var _words := VBoxContainer.new()
var _foot := HBoxContainer.new()
var _spark: Button # with an empty blanket: lit by a spark running round it
var _clock := 0.0
var _calm := UrlFlags.prefers_reduced_motion()


func _init() -> void:
	super(1.0)
	_stage.custom_minimum_size.y = 300
	_stage.size_flags_vertical = SIZE_EXPAND_FILL
	var row: Dictionary = Data.art.rows.reaper
	_fill_with_fog(row)
	_stage.draw.connect(func() -> void: ReaperPainter.behind(_stage, _foot_at(), _tall(), row))
	_cloak.draw.connect(func() -> void: ReaperPainter.figure(_cloak, _foot_at(), _tall(), row))
	_blanket.draw.connect(func() -> void: ReaperPainter.blanket(_blanket, _rug(), row))
	_life.draw.connect(func() -> void: ReaperPainter.life(_life, _rug(), _clock, row))
	_hands.draw.connect(func() -> void: ReaperPainter.hands(_hands, _foot_at(), _tall(), row))
	_stage.resized.connect(_lay_out)
	_draught.shader = preload("res://src/art/cloak.gdshader")
	_cloak.material = _draught
	_hands.material = _draught
	for layer: Control in [_cloak, _blanket, _life, _hands, _things]:
		layer.mouse_filter = MOUSE_FILTER_IGNORE
		_stage.add_child(layer)
	box.add_child(_stage)
	_words.add_theme_constant_override("separation", 10)
	box.add_child(_words)
	_foot.add_theme_constant_override("separation", 12)
	box.add_child(_foot)


func _fill_with_fog(row: Dictionary) -> void:
	var noise := FastNoiseLite.new()
	noise.frequency = 0.016
	_fog.shader = preload("res://src/art/fog.gdshader")
	_fog.set_shader_parameter("noise", ImageTexture.create_from_image(noise.get_seamless_image(128, 128)))
	_fog.set_shader_parameter("smoke", Color(row.palette.smoke))
	_fog.set_shader_parameter("smoke_light", Color(row.palette.smoke_light))
	_fog.set_shader_parameter("grain", row.params.fog_grain)
	_fog.set_shader_parameter("speed", row.params.fog_speed)
	_shade.material = _fog


func _process(delta: float) -> void:
	if is_visible_in_tree() and not _calm:
		_clock += delta
		_life.queue_redraw()
		_draught.set_shader_parameter("clock", _clock)
		_fog.set_shader_parameter("clock", _clock)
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
		var thing := Laid.new(item)
		thing.pressed.connect(_pick.bind(item))
		_things.add_child(thing)
	if _offer.gold > 0:
		var pile := GoldPile.new(_offer.gold)
		pile.pressed.connect(_pick.bind("gold"))
		_things.add_child(pile)
	_show()
	_lay_out()


func place() -> void:
	super()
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
	for thing: Laid in _things.get_children():
		thing.picked = _picked != null and (_picked is String if thing is GoldPile else is_same(thing.item, _picked))
	if _things.get_child_count() == 0:
		label(s.empty, "ui_text", "", HORIZONTAL_ALIGNMENT_CENTER, _words)
		_spark = button(s.leave, _leave, _words)
		_spark.draw.connect(_draw_spark)
		ready_for_enter(_spark)
		return
	if _picked == null and _doubts == 0:
		_words.add_child(SectionHeader.new(s.title))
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
	var w := minf(_stage.size.x - 8, 420.0)
	var h := minf(150.0, _stage.size.y * 0.42)
	return Rect2((_stage.size.x - w) / 2.0, _stage.size.y - h - 16, w, h)


func _lay_out() -> void:
	var rug := _rug()
	var n := _things.get_child_count()
	var step := minf(96.0, (rug.size.x - 44.0) / maxi(n, 1))
	for i in n:
		var thing: Control = _things.get_child(i)
		thing.size = Vector2(72, 72)
		thing.position = Vector2(rug.get_center().x + (i - (n - 1) / 2.0) * step - 36, rug.get_center().y - 36)
	_draught.set_shader_parameter("top", _foot_at().y - _tall())
	_draught.set_shader_parameter("tall", _tall())
	_fog.set_shader_parameter("tall", _tall())
	_fog.set_shader_parameter("rect_size", _shade.size)
	var to_page := _shade.get_global_transform().affine_inverse() * _stage.get_global_transform()
	_fog.set_shader_parameter("foot_at", to_page * _foot_at())
	_fog.set_shader_parameter("words_at", (to_page * _stage.size).y)
	for layer: Control in [_stage, _cloak, _blanket, _life, _hands]:
		layer.queue_redraw()


func _foot_at() -> Vector2:
	return Vector2(_stage.size.x / 2.0, _rug().position.y + 6)


func _tall() -> float:
	return minf(minf(_rug().position.y * 0.93, _rug().size.x * 1.05), 400.0)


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


# Something set down on the blanket: no frame, a shadow, and never quite straight. Picking it lifts it.
class Laid extends BaseButton:
	var item: Dictionary
	var picked := false:
		set(v):
			picked = v
			queue_redraw()
	var _tilt := randf_range(-0.42, 0.42)
	var _nudge := Vector2(randf_range(-4, 4), randf_range(-6, 6))

	func _init(what := {}) -> void:
		item = what
		custom_minimum_size = Vector2(72, 72)
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		var c := size / 2.0 + _nudge
		var lift := 9.0 if picked else 3.0 if is_hovered() or has_focus() else 0.0
		var b := TriBatch.new()
		if lift > 0.0:
			var pool := Color(Data.art.palette.select)
			b.ellipse(c, Vector2(44, 40), Color(pool, 0.0), Color(pool, 0.05 * lift), 28)
		b.ellipse(c + Vector2(3, 12), Vector2(33, 20), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.75), 24)
		b.draw(self)
		_paint(c - Vector2(0, lift), 62.0 + lift * 0.7)

	func _paint(at: Vector2, side: float) -> void:
		ItemPainter.paint(self, Data.art.rows[Data.tables.items[item.base].art], at, side, _tilt)


class GoldPile extends Laid:
	var _amount: int

	func _init(amount: int) -> void:
		super()
		_amount = amount

	func _paint(at: Vector2, side: float) -> void:
		draw_set_transform(at - Vector2(0, 6))
		TokenPainter.draw_figure(self, side * 0.86, Data.art.rows.pickup_coins)
		draw_set_transform(Vector2.ZERO)
		Fx.text(self, Vector2(size.x / 2.0, size.y), str(_amount), 18, Color(Data.art.palette.treasure).lightened(0.25))
