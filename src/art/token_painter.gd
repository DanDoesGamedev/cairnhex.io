# Draws tokens from their art.json rows. Origin is the hex centre; the feet sit just below it.
class_name TokenPainter
extends RefCounted


static func draw_ring(ci: CanvasItem, size: float, row: Dictionary) -> void:
	var b := TriBatch.new()
	var p: Dictionary = row.palette
	var c := Vector2(0, 0.34) * size
	var r := Vector2(0.66, 0.4) * size
	b.ellipse(c, r, Color(p.shadow), Color(p.shadow), 32)
	b.glow_ring(c, r, size * 0.24, Color(Color(p.glow), 0.75))
	b.glow_ring(c, r, maxf(size * 0.055, 1.6), Color(p.ring))
	b.draw(ci)


# A second, golden ring with four studs marks an elite.
static func draw_elite(ci: CanvasItem, size: float) -> void:
	var gold := Color(Data.art.palette.rare)
	var c := Vector2(0, 0.34) * size
	var r := Vector2(0.8, 0.5) * size
	var b := TriBatch.new()
	b.glow_ring(c, r, size * 0.12, Color(gold, 0.6))
	b.glow_ring(c, r, maxf(size * 0.05, 1.5), gold)
	for i in 4:
		b.ellipse(c + Vector2.from_angle(PI / 4.0 + PI / 2.0 * i) * r, Vector2.ONE * maxf(size * 0.08, 2.5), gold, Color.WHITE, 8)
	b.draw(ci)


# The hero in what they wear (`worn`: slot to item). An empty slot shows the base outfit: a hood, a leather
# jerkin, wrapped boots and the class's own weapon.
static func draw_hero(ci: CanvasItem, size: float, row: Dictionary, worn := {}) -> void:
	var p: Dictionary = row.palette
	var dark := Color(p.outline)
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(size, size), 0.0, Vector2.ZERO)
	var gear := {}
	for slot: String in worn:
		gear[slot] = Data.art.rows[Data.tables.items[worn[slot].base].art]
	# The cloak behind, torn at the hem.
	var cloak := PackedVector2Array([Vector2(0.15, -0.48), Vector2(0.31, -0.28), Vector2(0.36, 0.02), Vector2(0.42, 0.34), Vector2(0.27, 0.27), Vector2(0.14, 0.36),
		Vector2(-0.12, 0.29), Vector2(-0.25, 0.39), Vector2(-0.42, 0.32), Vector2(-0.36, 0.0), Vector2(-0.31, -0.28), Vector2(-0.15, -0.48)])
	b.polyline(t * cloak, size * 0.12, dark, true)
	b.shape(t * cloak, Color(p.cloak))
	b.shape(t * PackedVector2Array([Vector2(-0.12, 0.29), Vector2(-0.25, 0.39), Vector2(-0.42, 0.32), Vector2(-0.36, 0.0), Vector2(-0.31, -0.28), Vector2(-0.15, -0.48)]), Color(p.cloak_light))
	# Legs and boots.
	var boot := Color(gear.boots.palette.main if gear.has("boots") else p.leather)
	var boot_light := Color(gear.boots.palette.light) if gear.has("boots") else boot.lightened(0.12)
	for side: float in [-1.0, 1.0]:
		var at := t * Transform2D(0.0, Vector2(side, 1), 0.0, Vector2.ZERO)
		var leg := at * PackedVector2Array([Vector2(0.02, 0.05), Vector2(0.18, 0.05), Vector2(0.17, 0.3), Vector2(0.05, 0.3)])
		var foot := at * PackedVector2Array([Vector2(0.04, 0.21), Vector2(0.18, 0.21), Vector2(0.175, 0.36), Vector2(0.26, 0.43), Vector2(0.26, 0.49), Vector2(0.04, 0.49)])
		b.polyline(leg, size * 0.08, dark, true)
		b.polyline(foot, size * 0.08, dark, true)
		b.poly(leg, Color(p.cloth))
		b.shape(foot, boot)
		b.line(at * Vector2(0.075, 0.24), at * Vector2(0.075, 0.46), size * 0.05, boot_light)
		b.line(at * Vector2(0.035, 0.22), at * Vector2(0.185, 0.22), size * 0.045, boot_light if gear.has("boots") else Color(p.cloth))
	# The jerkin.
	var jerkin := t * PackedVector2Array([Vector2(-0.2, -0.36), Vector2(0.2, -0.36), Vector2(0.18, -0.04), Vector2(0.23, 0.17), Vector2(0.0, 0.21), Vector2(-0.23, 0.17), Vector2(-0.18, -0.04)])
	b.polyline(jerkin, size * 0.08, dark, true)
	b.shape(jerkin, Color(p.leather))
	b.shape(t * PackedVector2Array([Vector2(-0.2, -0.36), Vector2(-0.03, -0.36), Vector2(-0.05, 0.19), Vector2(-0.23, 0.17), Vector2(-0.18, -0.04)]), Color(p.leather).lightened(0.13))
	b.line(t * Vector2(0.0, -0.3), t * Vector2(0.0, 0.2), size * 0.025, dark)
	b.line(t * Vector2(-0.2, -0.01), t * Vector2(0.2, -0.01), size * 0.09, dark)
	b.line(t * Vector2(-0.19, -0.01), t * Vector2(0.19, -0.01), size * 0.045, Color(p.trim))
	# Arms, and the weapon between them.
	var arms: Array[PackedVector2Array] = [t * PackedVector2Array([Vector2(-0.24, -0.29), Vector2(-0.33, -0.09), Vector2(-0.28, 0.07)]), t * PackedVector2Array([Vector2(0.24, -0.29), Vector2(0.34, -0.12), Vector2(0.38, 0.02)])]
	for arm in arms:
		b.polyline(arm, size * 0.19, dark)
	for i in 2:
		b.polyline(arms[i], size * 0.11, Color(p.cloak_light) if i == 0 else Color(p.cloak).lightened(0.06))
	ItemPainter.held(b, t, size, gear.get("weapon", Data.art.rows[row.params.weapon]), Vector2(0.38, 0.03), -0.32, 0.92)
	for hand: Vector2 in [arms[0][2], arms[1][2]]:
		b.ellipse(hand, Vector2(0.085, 0.085) * size, dark, dark, 12)
		b.ellipse(hand, Vector2(0.055, 0.055) * size, Color(p.leather), Color(p.leather).lightened(0.2), 10)
	if gear.has("ring"):
		b.ellipse(arms[0][2], Vector2(0.03, 0.03) * size, Color(gear.ring.palette.gem), Color(gear.ring.palette.light), 8)
	_hero_head(b, t, size, p, gear.get("helm", {}))
	if gear.has("amulet"):
		b.polyline(t * PackedVector2Array([Vector2(-0.11, -0.34), Vector2(0.0, -0.21), Vector2(0.11, -0.34)]), size * 0.025, Color(gear.amulet.palette.light))
		b.ellipse(t * Vector2(0, -0.19), Vector2(0.06, 0.065) * size, dark, dark, 10)
		b.ellipse(t * Vector2(0, -0.19), Vector2(0.036, 0.042) * size, Color(gear.amulet.palette.gem), Color(gear.amulet.palette.gem).lightened(0.35), 8)
	b.draw(ci)


# A hood, a cap over a hood, or a helm with an eye slit. The face stays in shadow.
static func _hero_head(b: TriBatch, t: Transform2D, size: float, p: Dictionary, helm: Dictionary) -> void:
	var dark := Color(p.outline)
	var hood := t * PackedVector2Array([Vector2(0.02, -0.86), Vector2(0.15, -0.7), Vector2(0.19, -0.5), Vector2(0.13, -0.34), Vector2(-0.13, -0.34), Vector2(-0.19, -0.5), Vector2(-0.15, -0.7)])
	var full: bool = not helm.is_empty() and helm.params.shape == "helm"
	if not full:
		b.polyline(hood, size * 0.1, dark, true)
		b.shape(hood, Color(p.cloak))
		b.shape(t * PackedVector2Array([Vector2(0.02, -0.86), Vector2(-0.05, -0.68), Vector2(-0.12, -0.52), Vector2(-0.06, -0.34), Vector2(-0.13, -0.34), Vector2(-0.19, -0.5), Vector2(-0.15, -0.7)]), Color(p.cloak_light))
		b.ellipse(t * Vector2(0.01, -0.52), Vector2(0.115, 0.15) * size, Color(p.face), Color(p.face), 14)
	if not helm.is_empty():
		var main := Color(helm.palette.main)
		var light := Color(helm.palette.light)
		var trim := Color(helm.palette.gem)
		if full:
			var steel := t * PackedVector2Array([Vector2(0, -0.86), Vector2(0.14, -0.78), Vector2(0.19, -0.6), Vector2(0.17, -0.36), Vector2(0.0, -0.29), Vector2(-0.17, -0.36), Vector2(-0.19, -0.6), Vector2(-0.14, -0.78)])
			b.polyline(steel, size * 0.1, dark, true)
			b.shape(steel, main)
			b.shape(t * PackedVector2Array([Vector2(0, -0.86), Vector2(-0.03, -0.31), Vector2(-0.17, -0.36), Vector2(-0.19, -0.6), Vector2(-0.14, -0.78)]), light)
			b.line(t * Vector2(-0.15, -0.55), t * Vector2(0.15, -0.55), size * 0.085, Color(p.face))
			b.line(t * Vector2(0, -0.5), t * Vector2(0, -0.32), size * 0.03, trim)
		else:
			var dome := t * PackedVector2Array([Vector2(-0.19, -0.6), Vector2(-0.16, -0.76), Vector2(0, -0.86), Vector2(0.16, -0.76), Vector2(0.19, -0.6)])
			b.polyline(dome, size * 0.09, dark, true)
			b.poly(dome, main)
			b.poly(t * PackedVector2Array([Vector2(-0.17, -0.62), Vector2(-0.14, -0.75), Vector2(-0.02, -0.83), Vector2(-0.04, -0.62)]), light)
			b.line(t * Vector2(-0.21, -0.61), t * Vector2(0.21, -0.61), size * 0.065, trim.lightened(0.1))
	for x: float in [-0.045, 0.065]:
		b.ellipse(t * Vector2(x, -0.54), Vector2(0.024, 0.018) * size, Color(p.eyes), Color(p.eyes), 6)


# Armour as riveted steel plates, on the same scale as the health bar it covers.
static func armour_band(b: TriBatch, from: float, to: float, y: float, width: float, armour: int, max_hp: int) -> void:
	var p: Dictionary = Data.art.palette
	var end := lerpf(from, to, minf(1.0, armour / float(max_hp)))
	b.line(Vector2(from - 1, y), Vector2(end + 1, y), width + 2, Color(p.bg))
	b.line(Vector2(from, y), Vector2(end, y), width, Color(p.armour))
	b.line(Vector2(from, y - width * 0.25), Vector2(end, y - width * 0.25), width * 0.3, Color(p.armour).lightened(0.5))
	for i in range(1, mini(armour, max_hp)):
		var x := lerpf(from, to, i / float(max_hp))
		b.line(Vector2(x, y - width / 2.0), Vector2(x, y + width / 2.0), 1, Color(p.bg))


# Steel shoulders and a breastplate over the hero, while there is armour left.
static func draw_plating(ci: CanvasItem, size: float) -> void:
	var steel := Color(Data.art.palette.armour)
	var dark := Color(Data.art.palette.bg)
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(size, size), 0.0, Vector2.ZERO)
	var chest := t * PackedVector2Array([Vector2(-0.2, -0.3), Vector2(0.0, -0.22), Vector2(0.2, -0.3), Vector2(0.22, -0.02), Vector2(0.0, 0.16), Vector2(-0.22, -0.02)])
	b.polyline(chest, size * 0.06, dark, true)
	b.shape(chest, steel.darkened(0.25))
	b.line(t * Vector2(0, -0.22), t * Vector2(0, 0.14), size * 0.035, steel.lightened(0.45))
	for side: float in [-1.0, 1.0]:
		var at := t * Vector2(side * 0.31, -0.24)
		b.ellipse(at, Vector2(0.17, 0.14) * size, dark, dark, 16)
		b.ellipse(at, Vector2(0.135, 0.105) * size, steel.darkened(0.2), steel.lightened(0.45), 16)
	b.draw(ci)


# Enemies and pickups: params.shape picks the figure, the palette row colours it. `angle` is where a
# shooter fires.
static func draw_figure(ci: CanvasItem, size: float, row: Dictionary, angle := 0.0) -> void:
	var p: Dictionary = row.palette
	var b := TriBatch.new()
	var t := Transform2D(0.0, Vector2(size, size), 0.0, Vector2.ZERO)
	match String(row.params.shape):
		"skeleton": _skeleton(b, t, size, p, false, Data.art.rows[row.params.weapon])
		"archer": _skeleton(b, t, size, p, true)
		"grub": _grub(b, t, size, p)
		"scrap": _scrap(b, t, size, p)
		"brute": _brute(b, t, size, p)
		"crawler": _crawler(b, t, size, p)
		"spitter": _spitter(b, size, angle, p)
		"rotling": _rotling(b, t, size, p)
		"ember": _ember(b, t, size, p)
		"coins": _coins(b, t, size, p)
		"herbs": _herbs(b, t, size, p)
		"whetstone": _whetstone(b, t, size, p)
		"chest": _chest(b, t, size, p)
	b.draw(ci)


# Thin and upright: skull, ribs, a raised blade or a bow.
static func _skeleton(b: TriBatch, t: Transform2D, size: float, p: Dictionary, bow := false, blade := {}) -> void:
	var bones: Array[PackedVector2Array] = [
		PackedVector2Array([Vector2(0, -0.4), Vector2(0, 0.1)]), # spine
		PackedVector2Array([Vector2(-0.17, -0.3), Vector2(0.17, -0.3)]),
		PackedVector2Array([Vector2(-0.14, -0.17), Vector2(0.14, -0.17)]),
		PackedVector2Array([Vector2(-0.1, -0.05), Vector2(0.1, -0.05)]),
		PackedVector2Array([Vector2(-0.17, -0.3), Vector2(-0.31, -0.08), Vector2(-0.24, 0.12)]), # arms
		PackedVector2Array([Vector2(0.17, -0.3), Vector2(0.32, -0.16), Vector2(0.38, -0.3)]),
		PackedVector2Array([Vector2(0, 0.1), Vector2(-0.13, 0.24), Vector2(-0.14, 0.42)]), # legs
		PackedVector2Array([Vector2(0, 0.1), Vector2(0.13, 0.24), Vector2(0.14, 0.42)])]
	for bone in bones:
		b.polyline(t * bone, size * 0.17, Color(p.outline))
	var limb := t * PackedVector2Array([Vector2(0.22, -0.84), Vector2(0.44, -0.66), Vector2(0.52, -0.34), Vector2(0.46, -0.02), Vector2(0.26, 0.18)])
	if bow:
		b.polyline(limb, size * 0.17, Color(p.outline))
	b.ellipse(t * Vector2(0, -0.58), Vector2(0.24, 0.25) * size, Color(p.outline), Color(p.outline), 18)
	if bow:
		b.line(limb[0], limb[-1], size * 0.03, Color(p.light))
		b.polyline(limb, size * 0.085, Color(p.blade))
	else:
		ItemPainter.held(b, t, size, blade, Vector2(0.38, -0.24), -0.55, 0.85)
	for bone in bones:
		b.polyline(t * bone, size * 0.075, Color(p.body))
	b.ellipse(t * Vector2(0, -0.6), Vector2(0.18, 0.17) * size, Color(p.body), Color(p.light), 18)
	b.poly(t * PackedVector2Array([Vector2(-0.09, -0.5), Vector2(0.09, -0.5), Vector2(0.07, -0.39), Vector2(-0.07, -0.39)]), Color(p.body))
	for x: float in [-0.075, 0.075]:
		b.ellipse(t * Vector2(x, -0.58), Vector2(0.05, 0.055) * size, Color(p.outline), Color(p.outline), 10)
		b.ellipse(t * Vector2(x, -0.58), Vector2(0.02, 0.02) * size, Color(p.eyes), Color(p.eyes), 6)


# Wide: horns, heavy shoulders, a club.
static func _brute(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var body := t * PackedVector2Array([Vector2(-0.2, -0.46), Vector2(0.2, -0.46), Vector2(0.5, -0.3), Vector2(0.54, 0.02),
		Vector2(0.36, 0.1), Vector2(0.3, 0.42), Vector2(0.06, 0.42), Vector2(0, 0.26), Vector2(-0.06, 0.42),
		Vector2(-0.3, 0.42), Vector2(-0.36, 0.1), Vector2(-0.54, 0.02), Vector2(-0.5, -0.3)])
	var club := t * PackedVector2Array([Vector2(-0.4, 0.12), Vector2(-0.49, 0.14), Vector2(-0.78, -0.42), Vector2(-0.74, -0.62), Vector2(-0.58, -0.66), Vector2(-0.5, -0.48)])
	b.polyline(club, size * 0.1, Color(p.outline), true)
	b.shape(club, Color(p.blade).darkened(0.35))
	b.shape(t * PackedVector2Array([Vector2(-0.49, 0.14), Vector2(-0.78, -0.42), Vector2(-0.74, -0.62), Vector2(-0.67, -0.5)]), Color(p.blade))
	for stud: Vector2 in [Vector2(-0.6, -0.56), Vector2(-0.68, -0.42), Vector2(-0.56, -0.38)]:
		b.ellipse(t * stud, Vector2(0.035, 0.035) * size, Color(p.outline), Color(p.blade).lightened(0.35), 8)
	b.polyline(body, size * 0.12, Color(p.outline), true)
	b.shape(body, Color(p.body))
	b.poly(t * PackedVector2Array([Vector2(-0.2, -0.42), Vector2(0.02, -0.42), Vector2(-0.06, 0.02), Vector2(-0.44, -0.02), Vector2(-0.44, -0.28)]), Color(p.light))
	b.line(t * Vector2(-0.34, 0.08), t * Vector2(0.34, 0.08), size * 0.09, Color(p.outline))
	for side: float in [-1.0, 1.0]:
		var horn := t * PackedVector2Array([Vector2(side * 0.12, -0.6), Vector2(side * 0.36, -0.86), Vector2(side * 0.2, -0.48)])
		b.polyline(horn, size * 0.08, Color(p.outline), true)
		b.poly(horn, Color(p.blade).lightened(0.3))
	b.ellipse(t * Vector2(0, -0.5), Vector2(0.21, 0.2) * size, Color(p.outline), Color(p.outline), 16)
	b.ellipse(t * Vector2(0, -0.5), Vector2(0.165, 0.155) * size, Color(p.body), Color(p.light), 16)
	for x: float in [-0.065, 0.065]:
		b.ellipse(t * Vector2(x, -0.51), Vector2(0.034, 0.024) * size, Color(p.eyes), Color(p.eyes), 6)


# Low and wide: six bent legs under a shell.
static func _crawler(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var legs: Array[PackedVector2Array] = []
	for side: float in [-1.0, 1.0]:
		for i in 3:
			var x := 0.14 + i * 0.05
			var out := [0.34, 0.54, 0.6][i] as float
			legs.append(PackedVector2Array([Vector2(side * x, 0.12), Vector2(side * out, -0.16 + i * 0.08), Vector2(side * (out + 0.08), 0.42 - i * 0.05)]))
	for leg in legs:
		b.polyline(t * leg, size * 0.14, Color(p.outline))
	for leg in legs:
		b.polyline(t * leg, size * 0.06, Color(p.body))
	b.ellipse(t * Vector2(0, 0.04), Vector2(0.38, 0.29) * size, Color(p.outline), Color(p.outline), 22)
	b.ellipse(t * Vector2(0, 0.02), Vector2(0.32, 0.23) * size, Color(p.body), Color(p.light), 22)
	b.line(t * Vector2(0, -0.2), t * Vector2(0, 0.12), size * 0.035, Color(p.outline))
	for x: float in [-0.1, 0.1]:
		b.ellipse(t * Vector2(x, 0.17), Vector2(0.045, 0.045) * size, Color(p.eyes), Color(p.eyes), 8)


# A fat glowing caterpillar.
static func _grub(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var parts: Array[Vector3] = [Vector3(-0.38, 0.14, 0.2), Vector3(-0.16, 0.0, 0.25), Vector3(0.1, 0.04, 0.26), Vector3(0.34, -0.12, 0.24)]
	b.glow_ring(t * Vector2(-0.38, 0.14), Vector2(0.2, 0.2) * size, size * 0.22, Color(Color(p.blade), 0.6), 20)
	for part in parts:
		b.ellipse(t * Vector2(part.x, part.y), Vector2.ONE * (part.z + 0.06) * size, Color(p.outline), Color(p.outline), 18)
	for i in parts.size():
		var part := parts[i]
		b.ellipse(t * Vector2(part.x, part.y), Vector2.ONE * part.z * size, Color(p.body), Color(p.blade if i == 0 else p.light), 18)
	for x: float in [0.28, 0.42]:
		b.line(t * Vector2(x, -0.32), t * Vector2(x + 0.05, -0.5), size * 0.05, Color(p.outline))
		b.ellipse(t * Vector2(x, -0.14), Vector2(0.04, 0.055) * size, Color(p.eyes), Color(p.eyes), 10)


# A sagging heap of rot with one arm out, dripping.
static func _rotling(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var body := t * PackedVector2Array([Vector2(-0.1, -0.62), Vector2(0.14, -0.6), Vector2(0.28, -0.4), Vector2(0.34, -0.06), Vector2(0.58, 0.04), Vector2(0.54, 0.18), Vector2(0.36, 0.16),
		Vector2(0.46, 0.4), Vector2(0.2, 0.32), Vector2(0.02, 0.44), Vector2(-0.18, 0.32), Vector2(-0.46, 0.4), Vector2(-0.34, -0.1), Vector2(-0.3, -0.46)])
	b.polyline(body, size * 0.12, Color(p.outline), true)
	b.shape(body, Color(p.body))
	b.poly(t * PackedVector2Array([Vector2(-0.1, -0.56), Vector2(0.06, -0.54), Vector2(-0.04, 0.0), Vector2(-0.3, 0.26), Vector2(-0.28, -0.4)]), Color(p.light))
	for spot: Vector3 in [Vector3(0.12, 0.06, 0.09), Vector3(-0.14, 0.18, 0.06), Vector3(0.24, 0.24, 0.05), Vector3(0.54, 0.28, 0.045)]:
		b.ellipse(t * Vector2(spot.x, spot.y), Vector2.ONE * spot.z * size, Color(p.blade), Color(p.eyes), 10)
	b.ellipse(t * Vector2(-0.08, -0.36), Vector2(0.07, 0.08) * size, Color(p.outline), Color(p.outline), 10)
	b.ellipse(t * Vector2(0.13, -0.34), Vector2(0.05, 0.06) * size, Color(p.outline), Color(p.outline), 10)
	b.ellipse(t * Vector2(-0.08, -0.36), Vector2(0.03, 0.03) * size, Color(p.eyes), Color(p.eyes), 6)
	b.ellipse(t * Vector2(0.13, -0.34), Vector2(0.022, 0.022) * size, Color(p.eyes), Color(p.eyes), 6)


# A cracked, glowing ball on short legs with a fuse on top.
static func _ember(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	for x: float in [-0.2, 0.2]:
		b.line(t * Vector2(x, 0.2), t * Vector2(x * 1.4, 0.44), size * 0.18, Color(p.outline))
		b.line(t * Vector2(x, 0.2), t * Vector2(x * 1.4, 0.41), size * 0.09, Color(p.body))
	b.glow_ring(t * Vector2(0, -0.08), Vector2(0.4, 0.4) * size, size * 0.2, Color(Color(p.blade), 0.5), 24)
	b.ellipse(t * Vector2(0, -0.08), Vector2(0.42, 0.4) * size, Color(p.outline), Color(p.outline), 24)
	b.ellipse(t * Vector2(0, -0.08), Vector2(0.35, 0.33) * size, Color(p.body), Color(p.light), 24)
	for crack: PackedVector2Array in [PackedVector2Array([Vector2(-0.32, -0.12), Vector2(-0.16, 0.04), Vector2(-0.2, 0.2)]),
			PackedVector2Array([Vector2(0.3, -0.18), Vector2(0.18, 0.02), Vector2(0.26, 0.14)]), PackedVector2Array([Vector2(-0.16, 0.04), Vector2(0.02, 0.12), Vector2(0.18, 0.02)])]:
		b.polyline(t * crack, size * 0.055, Color(p.blade))
	b.polyline(t * PackedVector2Array([Vector2(0, -0.44), Vector2(0.05, -0.6), Vector2(0.18, -0.66)]), size * 0.07, Color(p.light))
	b.ellipse(t * Vector2(0.2, -0.67), Vector2(0.08, 0.08) * size, Color(p.blade), Color(p.eyes), 10)
	for x: float in [-0.12, 0.12]:
		b.ellipse(t * Vector2(x, -0.16), Vector2(0.055, 0.045) * size, Color(p.eyes), Color(p.eyes), 8)


static func _coins(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	for coin: Vector2 in [Vector2(-0.24, 0.16), Vector2(0.24, 0.16), Vector2(0.0, 0.24), Vector2(-0.12, 0.02), Vector2(0.13, 0.03), Vector2(0.01, -0.14)]:
		b.ellipse(t * (coin + Vector2(0, 0.04)), Vector2(0.23, 0.15) * size, Color(p.outline), Color(p.outline), 18)
		b.ellipse(t * (coin + Vector2(0, 0.03)), Vector2(0.19, 0.115) * size, Color(p.blade), Color(p.blade), 18)
		b.ellipse(t * coin, Vector2(0.19, 0.115) * size, Color(p.body), Color(p.light), 18)


# A dented breastplate.
static func _scrap(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var plate := t * PackedVector2Array([Vector2(-0.4, -0.5), Vector2(-0.16, -0.56), Vector2(0, -0.42), Vector2(0.16, -0.56), Vector2(0.4, -0.5),
		Vector2(0.34, -0.14), Vector2(0.3, 0.2), Vector2(0, 0.36), Vector2(-0.3, 0.2), Vector2(-0.34, -0.14)])
	b.polyline(plate, size * 0.13, Color(p.outline), true)
	b.shape(plate, Color(p.body))
	b.shape(t * PackedVector2Array([Vector2(-0.4, -0.5), Vector2(-0.16, -0.56), Vector2(0, -0.42), Vector2(0, 0.36), Vector2(-0.3, 0.2), Vector2(-0.34, -0.14)]), Color(p.light))
	b.line(t * Vector2(-0.33, -0.12), t * Vector2(0.33, -0.12), size * 0.06, Color(p.blade))
	b.line(t * Vector2(0.12, 0.02), t * Vector2(0.24, 0.14), size * 0.04, Color(p.outline))
	b.line(t * Vector2(-0.24, -0.4), t * Vector2(-0.2, -0.24), size * 0.05, Color(p.eyes))


# An arrowhead on the side a shooter fires. Drawn last so the hp bar can't cover it.
static func draw_aim(ci: CanvasItem, size: float, row: Dictionary, angle: float) -> void:
	var b := TriBatch.new()
	var t := Transform2D(angle, Vector2(size, size), 0.0, Vector2(0, -0.06) * size)
	var head := t * PackedVector2Array([Vector2(1.0, 0), Vector2(0.76, 0.18), Vector2(0.76, -0.18)])
	b.polyline(head, size * 0.1, Color(row.palette.outline), true)
	b.poly(head, Color(row.palette.blade))
	b.draw(ci)


# A round pod with one eye and a wide muzzle that points along its line of fire.
static func _spitter(b: TriBatch, size: float, angle: float, p: Dictionary) -> void:
	var c := Vector2(0, -0.06) * size
	var t := Transform2D(angle, Vector2(size, size), 0.0, c)
	var muzzle := t * PackedVector2Array([Vector2(0.1, -0.15), Vector2(0.56, -0.23), Vector2(0.56, 0.23), Vector2(0.1, 0.15)])
	for x: float in [-0.24, 0.0, 0.24]: # stubby feet
		b.line(Vector2(x, 0.2) * size, Vector2(x * 1.3, 0.42) * size, size * 0.17, Color(p.outline))
		b.line(Vector2(x, 0.2) * size, Vector2(x * 1.3, 0.39) * size, size * 0.08, Color(p.body))
	b.polyline(muzzle, size * 0.12, Color(p.outline), true)
	b.ellipse(c, Vector2(0.4, 0.38) * size, Color(p.outline), Color(p.outline), 24)
	b.poly(muzzle, Color(p.body))
	b.ellipse(c, Vector2(0.34, 0.32) * size, Color(p.body), Color(p.light), 24)
	b.line(t * Vector2(0.57, -0.17), t * Vector2(0.57, 0.17), size * 0.1, Color(p.blade)) # lip
	b.ellipse(c + Vector2(0, -0.1) * size, Vector2(0.12, 0.12) * size, Color(p.outline), Color(p.outline), 14)
	b.ellipse(c + Vector2(0, -0.1) * size, Vector2(0.075, 0.075) * size, Color(p.eyes), Color(p.eyes), 12)


static func _herbs(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	for pass_no in 2:
		for leaf: Vector3 in [Vector3(-0.34, -0.16, -0.9), Vector3(0.34, -0.16, 0.9), Vector3(-0.22, -0.44, -0.4), Vector3(0.22, -0.44, 0.4), Vector3(0, -0.6, 0)]:
			var tip := Vector2(leaf.x, leaf.y)
			var root := Vector2(0, 0.22)
			var side := (tip - root).normalized().orthogonal() * 0.12
			var mid := root.lerp(tip, 0.62)
			var shape := t * PackedVector2Array([root, mid + side, tip, mid - side])
			if pass_no == 0:
				b.polyline(shape, size * 0.09, Color(p.outline), true)
			else:
				b.poly(shape, Color(p.body), Color(p.light))
	b.line(t * Vector2(-0.14, 0.2), t * Vector2(0.14, 0.2), size * 0.16, Color(p.outline))
	b.line(t * Vector2(-0.12, 0.2), t * Vector2(0.12, 0.2), size * 0.08, Color(p.blade))


static func _chest(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var lid := t * PackedVector2Array([Vector2(-0.46, -0.1), Vector2(-0.42, -0.34), Vector2(-0.26, -0.46), Vector2(0.26, -0.46), Vector2(0.42, -0.34), Vector2(0.46, -0.1)])
	var body := t * PackedVector2Array([Vector2(-0.44, -0.08), Vector2(0.44, -0.08), Vector2(0.4, 0.34), Vector2(-0.4, 0.34)])
	for part: PackedVector2Array in [lid, body]:
		b.polyline(part, size * 0.12, Color(p.outline), true)
	b.poly(body, Color(p.body))
	b.poly(lid, Color(p.body), Color(p.light))
	b.line(t * Vector2(-0.46, -0.09), t * Vector2(0.46, -0.09), size * 0.05, Color(p.eyes)) # light under the lid
	for x: float in [-0.28, 0.28]:
		b.line(t * Vector2(x, -0.42), t * Vector2(x * 0.96, 0.32), size * 0.07, Color(p.blade))
	b.poly(t * PackedVector2Array([Vector2(-0.09, -0.16), Vector2(0.09, -0.16), Vector2(0.09, 0.06), Vector2(0, 0.12), Vector2(-0.09, 0.06)]), Color(p.blade), Color(p.eyes))


static func _whetstone(b: TriBatch, t: Transform2D, size: float, p: Dictionary) -> void:
	var stone := t * PackedVector2Array([Vector2(-0.42, 0.02), Vector2(0.26, -0.14), Vector2(0.44, 0.0), Vector2(0.42, 0.18), Vector2(-0.26, 0.36), Vector2(-0.44, 0.22)])
	b.polyline(stone, size * 0.1, Color(p.outline), true)
	b.poly(stone, Color(p.body))
	b.poly(t * PackedVector2Array([Vector2(-0.42, 0.02), Vector2(0.26, -0.14), Vector2(0.44, 0.0), Vector2(-0.26, 0.18)]), Color(p.light))
	ItemPainter.held(b, t, size, Data.art.rows.held_longsword, Vector2(-0.26, -0.12), 0.0, 0.85)
