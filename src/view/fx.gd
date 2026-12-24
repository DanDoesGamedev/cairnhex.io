# Short-lived hit effects, and outlined text drawn straight onto the board.
class_name Fx
extends RefCounted

static var _dot: GradientTexture2D # a soft round speck; particles are squares without one


# Centred on x, standing on y.
static func text(ci: CanvasItem, at: Vector2, words: String, font_size: int, color: Color) -> void:
	var font: Font = load(Data.art.fonts.body)
	var from := at - Vector2(font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2.0, 0)
	ci.draw_string_outline(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(Data.art.palette.bg))
	ci.draw_string(font, from, words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


# A number that floats up and fades.
static func number(parent: Node2D, at: Vector2, words: String, color: Color) -> void:
	var n := Node2D.new()
	n.position = at
	n.z_index = 3
	n.draw.connect(func() -> void: text(n, Vector2.ZERO, words, 22, color))
	parent.add_child(n)
	var t: float = Data.tunables.float_ms / 1000.0
	var tween := n.create_tween().set_parallel()
	tween.tween_property(n, "position:y", at.y - 24, t).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_property(n, "modulate:a", 0.0, t * 0.5).set_delay(t * 0.5)
	tween.chain().tween_callback(n.queue_free)


static func sparks(parent: Node2D, at: Vector2, color: Color) -> void:
	var s := CPUParticles2D.new()
	s.position = at
	s.z_index = 3
	s.amount = 10
	s.one_shot = true
	s.explosiveness = 1.0
	s.lifetime = 0.35
	s.spread = 180.0
	s.gravity = Vector2(0, 160)
	s.initial_velocity_min = 50.0
	s.initial_velocity_max = 120.0
	s.scale_amount_min = 1.5
	s.scale_amount_max = 3.0
	s.color = color
	parent.add_child(s)
	s.emitting = true
	s.finished.connect(s.queue_free)


# Breaks something into spinning shards in its own colours.
static func shatter(parent: Node2D, at: Vector2, size: float, colors: Array[Color]) -> void:
	for i in 14:
		var shard := Polygon2D.new()
		var r := size * randf_range(0.1, 0.24)
		shard.polygon = PackedVector2Array([Vector2(r, 0), Vector2.from_angle(randf_range(1.6, 2.6)) * r, Vector2.from_angle(randf_range(3.6, 4.8)) * r])
		shard.color = colors[i % colors.size()]
		shard.position = at + Vector2(randf_range(-0.2, 0.2), randf_range(-0.4, 0.2)) * size
		shard.z_index = 3
		parent.add_child(shard)
		var out := Vector2.from_angle(TAU * i / 14.0 + randf_range(-0.2, 0.2)) * size * randf_range(0.6, 1.3)
		var t := randf_range(0.3, 0.5)
		var tween := shard.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tween.tween_property(shard, "position", shard.position + out + Vector2(0, size * 0.3), t)
		tween.tween_property(shard, "rotation", randf_range(-6, 6), t)
		tween.tween_property(shard, "modulate:a", 0.0, t).set_ease(Tween.EASE_IN)
		tween.chain().tween_callback(shard.queue_free)


# A hex outline that swells and fades.
static func pulse(parent: Node2D, at: Vector2, corners: PackedVector2Array, color: Color) -> void:
	var n := Node2D.new()
	n.position = at
	n.z_index = 2
	n.draw.connect(func() -> void:
		var b := TriBatch.new()
		b.poly(corners, Color(color, 0.4), Color(color, 0.1))
		b.polyline(corners, 4, color, true)
		b.draw(n))
	parent.add_child(n)
	var tween := n.create_tween().set_parallel()
	tween.tween_property(n, "scale", Vector2(1.15, 1.15), 0.35)
	tween.tween_property(n, "modulate:a", 0.0, 0.35)
	tween.chain().tween_callback(n.queue_free)


# The edge of a matched group: a bright line in a wide glow, twice as strong for a moment.
static func outline(parent: Node2D, sides: Array[PackedVector2Array], color: Color) -> void:
	var n := Node2D.new()
	n.z_index = 2
	n.draw.connect(func() -> void:
		var b := TriBatch.new()
		for layer: Array in [[16.0, Color(color, 0.22)], [8.0, color], [3.0, Color.WHITE]]:
			for side in sides:
				b.line(side[0], side[1], layer[0], layer[1])
				b.ellipse(side[0], Vector2.ONE * layer[0] / 2.0, layer[1], layer[1], 10)
		b.draw(n))
	parent.add_child(n)
	n.modulate = Color(1.6, 1.6, 1.6)
	var tween := n.create_tween()
	tween.tween_property(n, "modulate", Color.WHITE, 0.15)
	tween.tween_property(n, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(n.queue_free)


# Particles in the style of a modifier: `how` is {amount, rise, speed, life, size} from its art row.
static func burst(parent: Node2D, at: Vector2, color: Color, how: Dictionary, share: float) -> void:
	var s := CPUParticles2D.new()
	s.position = at
	s.z_index = 3
	s.amount = maxi(1, int(how.amount * share))
	s.one_shot = true
	s.explosiveness = 0.85
	s.lifetime = how.life
	s.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	s.emission_sphere_radius = 14.0
	s.spread = 180.0
	s.gravity = Vector2(0, -how.rise)
	s.initial_velocity_min = how.speed * 0.4
	s.initial_velocity_max = how.speed
	if _dot == null:
		_dot = GradientTexture2D.new()
		_dot.width = 16
		_dot.height = 16
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.gradient = Gradient.new()
		_dot.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	s.texture = _dot
	s.scale_amount_min = how.size / 16.0
	s.scale_amount_max = how.size / 8.0 # the edge is soft, so it looks about `size` across
	var fade := Gradient.new()
	fade.colors = PackedColorArray([color.lightened(0.35), Color(color, 0.0)])
	s.color_ramp = fade
	parent.add_child(s)
	s.emitting = true
	s.finished.connect(s.queue_free)


# Coins that hop out of a hex and arc over to the gold counter.
static func coins(parent: Node2D, from: Vector2, to: Vector2, count: int, color: Color) -> void:
	for i in count:
		var n := Node2D.new()
		n.z_index = 3
		n.position = from
		n.draw.connect(func() -> void:
			var b := TriBatch.new()
			b.ellipse(Vector2.ZERO, Vector2(5, 5), color.darkened(0.35), color.lightened(0.3), 12)
			b.draw(n))
		parent.add_child(n)
		var hop := from + Vector2(randf_range(-50, 50), randf_range(-70, -20))
		var tween := n.create_tween()
		tween.tween_interval(i * 0.03)
		tween.tween_method(func(t: float) -> void: n.position = from.bezier_interpolate(hop, hop.lerp(to, 0.5), to, t), 0.0, 1.0, 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tween.tween_callback(n.queue_free)


# Big gold words that pop in, hold and fade.
static func callout(parent: Node2D, at: Vector2, words: String, calm: bool) -> Node2D:
	var n := Node2D.new()
	n.position = at
	n.z_index = 4
	n.draw.connect(func() -> void:
		var font: Font = load(Data.art.fonts.header)
		var x := -font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38).x / 2.0
		n.draw_string_outline(font, Vector2(x, 12), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, 10, Color(Data.art.palette.bg))
		n.draw_string(font, Vector2(x, 12), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 38, Color(Data.art.palette.ui_gold).lightened(0.25)))
	parent.add_child(n)
	var tween := n.create_tween()
	if not calm:
		n.scale = Vector2.ONE * 0.6
		tween.tween_property(n, "scale", Vector2.ONE * 1.1, 0.2).set_ease(Tween.EASE_OUT)
		tween.tween_property(n, "scale", Vector2.ONE, 0.1)
	tween.tween_interval(0.7)
	tween.tween_property(n, "modulate:a", 0.0, 0.3)
	tween.tween_callback(n.queue_free)
	return n


# A jagged bolt from one hex to another that keeps changing shape. From a hex to itself, it comes down
# from above.
static func bolt(parent: Node2D, from: Vector2, to: Vector2, color: Color) -> void:
	if from.is_equal_approx(to):
		from = to + Vector2(12, -90)
	var side := (to - from).orthogonal().normalized()
	var n := Node2D.new()
	n.z_index = 3
	n.draw.connect(func() -> void:
		var pts := PackedVector2Array([from])
		for i in range(1, 9):
			pts.append(from.lerp(to, i / 9.0) + side * randf_range(-9, 9))
		pts.append(to)
		var b := TriBatch.new()
		b.polyline(pts, 11, Color(color, 0.3))
		b.polyline(pts, 5, color)
		b.polyline(pts, 2, Color.WHITE)
		b.draw(n))
	parent.add_child(n)
	var tween := n.create_tween()
	for i in 6:
		tween.tween_callback(n.queue_redraw).set_delay(0.04)
	tween.tween_property(n, "modulate:a", 0.0, 0.15)
	tween.tween_callback(n.queue_free)


static func flash(n: Node2D) -> void:
	n.modulate = Color(2.5, 2.5, 2.5)
	n.create_tween().tween_property(n, "modulate", Color.WHITE, 0.12)
