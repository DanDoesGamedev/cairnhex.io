# Short-lived hit effects, and outlined text drawn straight onto the board.
class_name Fx
extends RefCounted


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


static func flash(n: Node2D) -> void:
	n.modulate = Color(2.5, 2.5, 2.5)
	n.create_tween().tween_property(n, "modulate", Color.WHITE, 0.12)
