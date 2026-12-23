# On-screen direction buttons around a Hold button.
class_name DirPad
extends Control

signal dir_pressed(dir: int)
signal cardinal_pressed(cardinal: Vector2i)
signal hold_down
signal hold_pressed
signal dir_hovered(dir: int) # -1 when the pointer leaves

const SPACING := 33.0 # hex size of the pad's own little board
const SIDE := 56.0


func rebuild() -> void:
	for c in get_children():
		c.queue_free()
	var pointy: bool = Data.tunables.hex_orientation == "pointy"
	custom_minimum_size = Hex.board_extent(1, pointy) * SPACING
	var hold := _add(HexButton.new("sword", 0.0, pointy), Vector2.ZERO)
	hold.button_down.connect(hold_down.emit)
	hold.pressed.connect(hold_pressed.emit)
	if int(Data.tunables.directions) == 6:
		for d in 6:
			var at := Hex.to_pixel(Hex.DIRS[d], SPACING, pointy)
			var b := _add(HexButton.new("arrow", at.angle(), pointy), at)
			b.pressed.connect(dir_pressed.emit.bind(d))
			b.mouse_entered.connect(dir_hovered.emit.bind(d))
			b.mouse_exited.connect(dir_hovered.emit.bind(-1))
	else:
		for c: Vector2i in [Vector2i.RIGHT, Vector2i.UP, Vector2i.LEFT, Vector2i.DOWN]:
			var at := Vector2(c) * Vector2(SPACING * 1.75, SPACING * 1.75)
			_add(HexButton.new("arrow", at.angle(), pointy), at).pressed.connect(cardinal_pressed.emit.bind(c))


func _add(b: HexButton, at: Vector2) -> HexButton:
	add_child(b)
	b.size = Vector2(SIDE, SIDE)
	b.position = custom_minimum_size / 2.0 + at - b.size / 2.0
	return b
