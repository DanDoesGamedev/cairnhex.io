# An enemy or pickup standing on a hex. A child of its HexView, so it slides with it.
class_name TokenView
extends Node2D

var occupant: Dictionary
var warning := "": # "", "soon" (attacks after the hero moves) or "now" (before)
	set(v):
		if v != warning:
			warning = v
			queue_redraw()
var _size: float
var _row: Dictionary
var _max_hp := 0


func _init(what: Dictionary, size: float) -> void:
	occupant = what.duplicate(true)
	_size = size
	var row: Dictionary = Data.tables["enemies" if what.kind == "enemy" else "pickups"][what.id]
	_row = Data.art.rows[row.art]
	_max_hp = Stats.max_hp(what, Data.tables) if what.kind == "enemy" else int(row.hp)
	z_index = 1 # above every tile, so a lunge isn't covered by the row in front


# Takes hp and armour from an event or an occupant.
func set_health(from: Dictionary) -> void:
	occupant.hp = from.hp
	if occupant.has("armour"):
		occupant.armour = from.get("armour", occupant.armour)
	queue_redraw()


# Conditions and a lit fuse, which only show as badges.
func sync_badges(from: Dictionary) -> void:
	occupant.conditions = from.get("conditions", []).duplicate(true)
	if from.has("fuse"):
		occupant.fuse = from.fuse
	queue_redraw()


func turn_to(dir: int) -> void:
	occupant.dir = dir
	queue_redraw()


func _draw() -> void:
	var enemy: bool = occupant.kind == "enemy"
	var angle := Hex.to_pixel(Hex.DIRS[occupant.get("dir", 0)], 1.0, Data.tunables.hex_orientation == "pointy").angle()
	TokenPainter.draw_ring(self, _size, _row)
	if occupant.get("elite", false):
		TokenPainter.draw_elite(self, _size)
	TokenPainter.draw_figure(self, _size, _row, angle)
	if not enemy and occupant.hp == _max_hp:
		return # items only show a bar once something has hit them
	var p: Dictionary = Data.art.palette
	var half := _size * 0.5
	var y := _size * 0.66
	var b := TriBatch.new()
	b.line(Vector2(-half - 1.5, y), Vector2(half + 1.5, y), 7, Color(p.bg))
	b.line(Vector2(-half, y), Vector2(half, y), 4, Color(p.hp_back))
	if occupant.hp > 0:
		b.line(Vector2(-half, y), Vector2(lerpf(-half, half, occupant.hp / float(_max_hp)), y), 4, Color(p.hp if enemy else p.heal).lightened(0.15))
	if occupant.get("armour", 0) > 0:
		TokenPainter.armour_band(b, -half, half, y - 5, 4, occupant.armour, _max_hp)
	if warning != "":
		var alarm := Color(p.blocked if warning == "now" else p.spark)
		var c := Vector2(_size * 0.5, -_size * 0.5)
		b.ellipse(c, Vector2(9, 9), Color(p.bg), Color(p.bg), 20)
		b.ellipse(c, Vector2(7.5, 7.5), alarm, alarm, 20)
		b.line(c + Vector2(0, -4.6), c + Vector2(0, 1), 2.6, Color.WHITE)
		b.ellipse(c + Vector2(0, 3.8), Vector2(1.5, 1.5), Color.WHITE, Color.WHITE, 8)
	# Badges down the left side: what it suffers from, with a count where that matters.
	var spot := Vector2(-_size * 0.62, -_size * 0.46)
	var ills: Array = occupant.get("conditions", [])
	var counts := {}
	for c: Dictionary in ills.slice(0, 2):
		var row: Dictionary = Data.tables.conditions[c.id]
		b.ellipse(spot, Vector2(9, 9), Color(p.bg), Color(p.bg), 20)
		Icon.paint(b, row.icon, spot, 14, Color(p[row.get("color", "heal" if row.good else "threat")]))
		counts[spot + Vector2(11, 6)] = str(int(c.turns))
		spot.y += 19
	if ills.size() > 2:
		counts[spot] = "+%d" % (ills.size() - 2)
	if occupant.has("fuse"):
		var c := Vector2(_size * 0.5, -_size * 0.5)
		b.ellipse(c, Vector2(12, 12), Color(p.bg), Color(p.bg), 20)
		b.ellipse(c, Vector2(10, 10), Color(p.blocked), Color(p.fire), 20)
		counts[c + Vector2(0, 6)] = str(int(occupant.fuse))
	b.draw(self)
	for at: Vector2 in counts:
		Fx.text(self, at, counts[at], 15, Color(p.ui_text))
	Fx.text(self, Vector2(0, y - 2), str(occupant.hp), maxi(13, int(_size * 0.3)), Color(p.ui_text))
	if occupant.has("dir") and Stats.trait_value(occupant, "aggressive", Data.tables) == 0: # the rest turn to aim
		TokenPainter.draw_aim(self, _size, _row, angle)


func shard_colors() -> Array[Color]:
	return [Color(_row.palette.body), Color(_row.palette.light), Color(_row.palette.blade)]
