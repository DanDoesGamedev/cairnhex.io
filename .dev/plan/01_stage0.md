=== S0-1 | S0 Movement: hex math core (axial coords, directions, pixel conversion) | sim,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** S · **Depends on:** #{{F2}}

## Goal
`src/core/hex.gd`: a static helper for axial hex coordinates that every system and view uses.

## Why
Off-by-one hex bugs are the biggest risk in a hex game. One tested file stops five systems each doing their own maths.

## Do
- Axial coords as `Vector2i(q, r)` (hashable, so they work as Dictionary keys); `s = -q - r` is derived.
- Ported from `Cairnhex-original/src/Core/Grid/HexCoordinate.cs` (E, NE, NW, W, SW, SE order kept).
- Functions: `neighbor`, `opposite(dir)`, `distance`, `in_board(h, radius)`, `ring(radius)`, `all_in_radius(radius)`, `line(from, dir, radius)` (every hex on the axis through `from` along `dir`, clipped to the board), `to_pixel(h, size, pointy)`, `from_pixel` (with cube rounding, for tap input).
- Orientation from `tunables.hex_orientation` (`pointy` default; the mockups show pointy-top rows).
- Tests: the 6 neighbours of the origin, `distance`, `all_in_radius(3).size() == 37`, `from_pixel(to_pixel(h)) == h` for every hex in radius 4, and `line` length on and off axis.

## Done when
- [ ] Tests pass in CI.
- [ ] No other file does hex maths by itself (grep for `sqrt(3` outside `hex.gd` in review).

## Data or code?
- [x] Needs code

## Example
```gdscript
# src/core/hex.gd
class_name Hex
extends RefCounted

enum Dir { E, NE, NW, W, SW, SE }
const DIRS: Array[Vector2i] = [
	Vector2i(1, 0), Vector2i(1, -1), Vector2i(0, -1),
	Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(0, 1),
]

static func neighbor(h: Vector2i, dir: int) -> Vector2i:
	return h + DIRS[dir]

static func opposite(dir: int) -> int:
	return (dir + 3) % 6

static func distance(a: Vector2i, b: Vector2i) -> int:
	var d := a - b
	return (absi(d.x) + absi(d.y) + absi(d.x + d.y)) / 2

static func in_board(h: Vector2i, radius: int) -> bool:
	return distance(h, Vector2i.ZERO) <= radius

static func all_in_radius(radius: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for q in range(-radius, radius + 1):
		for r in range(maxi(-radius, -q - radius), mini(radius, -q + radius) + 1):
			out.append(Vector2i(q, r))
	return out

static func to_pixel(h: Vector2i, size: float, pointy := true) -> Vector2:
	if pointy:
		return size * Vector2(sqrt(3.0) * (h.x + h.y / 2.0), 1.5 * h.y)
	return size * Vector2(1.5 * h.x, sqrt(3.0) * (h.y + h.x / 2.0))
```

=== S0-2 | S0 Movement: board model + turn result as an event list | sim,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-1}}, #{{F5}}

## Goal
A pure-data `Board` (no nodes) plus a `TurnResult` that lists what happened as plain events. The view animates the events; tests assert on them.

## Why
This is the architecture choice that saves the most later time:
- **Tests and replays:** same seed + same inputs = same events.
- **Mobile feel:** the view can speed up or skip animation without touching the rules.
- **Readability:** the combat log (#{{S1-8}}) and the tutorial read the same events.

## Do
- `src/core/board.gd`: `radius`, `cells: Dictionary[Vector2i -> Cell]`, `hero_at: Vector2i` (always `ZERO` in `slide_all`), `turn`, `threat`.
- `src/core/cell.gd`: `terrain: String`, `modifier: String`, `occupant: Dictionary` (empty, or `{kind, id, hp, ...}`), `uid: int` (so the view can follow a hex as it slides).
- `src/sim/turn.gd`: `static func resolve(board, action, ctx) -> Array[Dictionary]`. `ctx` holds data, rng and tunables. An `action` is `{type: "shift", dir}` or `{type: "hold"}`.
- Event shapes (add more per stage; document them in `specs/design.md` §2):
  `{type:"shift", dir, model}` · `{type:"move", uid, from, to}` · `{type:"spawn", uid, at}` · `{type:"despawn", uid, at}` · `{type:"blocked", at, reason}`.
- `Board.snapshot()` / `Board.from_snapshot()` (Dictionary) for save, undo in dev and tests.

## Done when
- [ ] Tests: an empty `hold` returns `[]`; a snapshot round-trip is identical.
- [ ] No `Node`, `Tween` or `Input` reference anywhere in `src/core` or `src/sim` (check in review).

## Data or code?
- [x] Needs code

## Example
```gdscript
# src/core/cell.gd
class_name Cell
extends RefCounted

static var _next_uid := 1
var uid: int
var terrain := "floor"
var modifier := ""
var occupant := {}

func _init(t := "floor") -> void:
	terrain = t
	uid = _next_uid
	_next_uid += 1

func blocks(data: Dictionary) -> bool:
	if not occupant.is_empty():
		return true
	return data.terrain.get(terrain, {}).get("blocks", false)
```

=== S0-3 | S0 Movement: edge hex generation from a spawn table (+ threat +1 per hex) | sim,content,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** S · **Depends on:** #{{S0-2}}

## Goal
`HexGen.make_cell(board, ctx)` builds each new edge hex from weighted rows in `data/spawn.json`, and adds `threat_per_hex` to `board.threat`.

## Why
Both movement models need it. Threat counts from day one, so pacing data exists before enemies do.

## Do
- `data/terrain.json`: `floor`, `forest`, `rock`, `water`, `mountain` (`mountain.blocks = true`). Each row has an `art` id → `art/art.json`.
- `data/spawn.json`: rows by `threat_min`; the highest row with `threat_min <= threat` wins. Weights per terrain (enemies and modifiers join in Stages 1–2).
- Uses `ctx.rng.stream("spawn")` only.
- Emits `{type:"threat", delta, total}` once per turn (sum over all new hexes).
- Tests: with a fixed seed, 1,000 generated hexes are within ±5% of the weights; threat after one `slide_all` shift on radius 3 = 4 (the leading edge of a radius-3 hexagon has 4 hexes).

## Done when
- [ ] Adding a terrain is a data row plus an art row, with no code change.
- [ ] Tests pass.

## Data or code?
- [x] Data only after this issue (new terrains are rows)

## Example
```json
// data/spawn.json
[
  { "threat_min": 0,  "weights": { "floor": 6, "forest": 5, "rock": 2, "water": 1, "mountain": 1 } },
  { "threat_min": 50, "weights": { "floor": 5, "forest": 5, "rock": 3, "water": 1, "mountain": 2 } }
]
```

=== S0-4 | S0 Movement: model A, whole board slides around a fixed centre hero (slide_all) | sim,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-2}}, #{{S0-3}}

## Goal
With `movement_model = "slide_all"`, a shift moves every hex one step; the hero stays at the centre; hexes leaving the board despawn; the empty edge fills from `HexGen`.

## Why
This is the model every mockup and devprompt 2 show ("The hero remains fixed at the center"). It's one of the two candidates for the core verb.

## Do
- `src/sim/move_slide_all.gd`.
- **Input sense** (`tunables.input_sense`) settles what a direction means:
  - `walk` (default): the hero walks toward `dir`; hexes slide by `opposite(dir)`; new hexes appear **ahead**.
  - `push` (the mockups: "All hexes slide that way"): hexes slide by `dir`; new hexes appear **behind**.
  - One line flips it: `var slide := dir if push else Hex.opposite(dir)`.
- **Blocked:** if the hex that would land on the centre `blocks()`, return `[{type:"blocked", ...}]` and change nothing. In Stage 1 this becomes a bump.
- Events: `shift`, one `move` per hex that stays, `despawn`, `spawn`, `threat`.
- Tests: after one shift on radius 3, there are 37 cells, 4 despawns and 4 spawns, the centre's `uid` came from the correct neighbour, and a blocked shift leaves the board snapshot unchanged.

## Done when
- [ ] Tests pass for all 6 directions and both senses.
- [ ] The dev panel (#{{F6}}) can switch to this model live.

## Data or code?
- [x] Needs code

## Example
```gdscript
# src/sim/move_slide_all.gd
class_name MoveSlideAll
extends RefCounted

static func resolve(board: Board, dir: int, ctx: Dictionary) -> Array[Dictionary]:
	var t: Dictionary = ctx.tunables
	var slide := dir if t.input_sense == "push" else Hex.opposite(dir)
	var incoming := Hex.neighbor(Vector2i.ZERO, Hex.opposite(slide)) # the hex that lands on the hero
	if board.cells[incoming].blocks(ctx.data):
		return [{"type": "blocked", "at": incoming, "dir": dir}]
	var ev: Array[Dictionary] = [{"type": "shift", "dir": dir, "model": "slide_all"}]
	var next := {}
	for h: Vector2i in board.cells:
		var to := Hex.neighbor(h, slide)
		var c: Cell = board.cells[h]
		if Hex.in_board(to, board.radius):
			next[to] = c
			ev.append({"type": "move", "uid": c.uid, "from": h, "to": to})
		else:
			ev.append({"type": "despawn", "uid": c.uid, "at": h})
	for h in Hex.all_in_radius(board.radius):
		if not next.has(h):
			var c := HexGen.make_cell(board, ctx)
			next[h] = c
			ev.append({"type": "spawn", "uid": c.uid, "at": h})
	board.cells = next
	return ev
```

## Reference
![stage 0 board]({{IMG}}ui/s0_board.jpg)

=== S0-5 | S0 Movement: model B, hero moves and only its line shifts (line_shift) | sim,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-2}}, #{{S0-3}}

## Goal
With `movement_model = "line_shift"`, the hero steps one hex and only the line of hexes it moved along shifts. The front hex drops off; a new hex enters at the back. This is the original GDD rule.

## Why
It's the other candidate. It's closer to the source genre's "only the same row/column shifts". The original GDD noted one observed odd case (a different column shifting); **ignore that**, it's unconfirmed.

## Do
- `src/sim/move_line_shift.gd`. Here `board.hero_at` is not fixed.
- Steps for `dir`:
  1. `target = hero_at + DIRS[dir]`. If `target` is off the board → `blocked` (reason `edge`). If it `blocks()` → `blocked` (Stage 1 turns this into a bump).
  2. `line = Hex.line(hero_at, dir, radius)`: every hex on that axis, ordered back → front.
  3. Shift every cell on the line by `dir` (the hero rides its hex). The front cell despawns; a new cell spawns at the back.
  4. `hero_at = target`.
- **Assumptions to validate in the playtest, not to defend:** (a) the hero drifts toward edges, so the camera should follow it, or the board re-centres every N moves (tunable `recentre_every`, 0 = off); (b) whether enemies stay put or ride the line follows the `enemies_ride_board` tunable from #{{F7}} row 7.
- Tests: the hero moves one hex, exactly 1 despawn and 1 spawn, and hexes off the line are untouched.

## Done when
- [ ] Tests pass for all 6 directions.
- [ ] The dev panel can switch A ⇄ B mid-run (the board regenerates on switch).

## Data or code?
- [x] Needs code

=== S0-6 | S0 Movement: touch-first input (swipe, tap neighbour hex, keys) | ui,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-1}}, #{{F4}}

## Goal
Every way of choosing a direction ends in one signal: `direction_chosen(dir)`. Swipe and tap on phones, arrows/WASD/QWEASD on desktop, plus on-screen buttons.

## Why
Mobile-first: the main verb must feel right under a thumb before anything else is built on it. A hex grid has 6 directions, but the mockups show 4 arrows, so both are prototyped.

## Do
- `src/input/dir_input.gd` (one node in the run scene).
- **Swipe:** start → end vector; if length ≥ `swipe_min_px`, snap the angle to the nearest of the 6 hex directions (`directions = 6`), or to 4 (`directions = 4`, see below).
- **Tap:** tap a hex adjacent to the hero → that direction (`Hex.from_pixel`). Tap anywhere else on the board → the nearest direction by angle from the hero. In `walk` sense, tapping means "go there".
- **4-direction mode** (mockups): Left/Right = W/E; Up/Down **zig-zag** between NW/NE (and SW/SE) by the hero's row parity, so it looks like a straight column. This is a known compromise, and the playtest judges it (#{{S0-12}}).
- **Keys:** arrows + WASD (4-dir); Q/W/E/A/S/D map to NW/NE… for 6-dir. Space = Hold (locked in Stage 0).
- **On-screen pad** (the mockups' "Directional input" panel): 4 or 6 buttons around a centre Hold button, in the action bar. Hidden by default on touch (swipe is primary) behind a settings toggle; shown on desktop.
- **Input buffer:** one queued direction while an animation plays (#{{S0-7}}); later inputs are dropped.
- Haptics: `Input.vibrate_handheld(10)` on commit (Android web only; iOS ignores it).

## Done when
- [ ] On a real phone: 20 swipes in a row with 0 wrong directions in 6-dir mode.
- [ ] Taps on neighbour hexes always choose that hex.
- [ ] Desktop keys work; no page scroll or zoom gestures leak (`touch-action: none` on the canvas through `head_include`).
- [ ] Checked at 390×844 touch and on desktop.

## Data or code?
- [x] Needs code. `swipe_min_px`, `directions`, `input_sense` are tunables.

## Example
```gdscript
func _dir_from_vector(v: Vector2, directions: int) -> int:
	# Screen y points down. Hex dirs (pointy): E=0°, NE=-60°, NW=-120°, W=180°, SW=120°, SE=60°.
	var ang := fposmod(rad_to_deg(-v.angle()), 360.0) # 0 = east, CCW positive
	if directions == 6:
		return int(round(ang / 60.0)) % 6                # E, NE, NW, W, SW, SE
	var quad := int(round(ang / 90.0)) % 4               # 0 E, 1 N, 2 W, 3 S
	match quad:
		0: return Hex.Dir.E
		2: return Hex.Dir.W
		1: return Hex.Dir.NE if _zig_right() else Hex.Dir.NW
		_: return Hex.Dir.SE if _zig_right() else Hex.Dir.SW
```

## Reference
![directional input]({{IMG}}ui/s0_directional_input.jpg)

=== S0-7 | S0 Movement: board view, slide animation, input lock | ui,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** M · **Depends on:** #{{S0-4}}, #{{S0-6}}

## Goal
`BoardView` draws the board from `Board` and plays a turn's events as one smooth slide (about 140 ms), then accepts the next input.

## Why
The slide is the game's moment-to-moment feel. If it's laggy or unclear, nothing else matters.

## Do
- `src/view/board_view.gd` (`Node2D`) keeps `uid -> HexView` and creates and frees views on `spawn`/`despawn`.
- Playback: group events by phase (`move`/`spawn`/`despawn` all tween **in parallel**, one `Tween` with `set_parallel()`); new hexes slide in from outside the rim and fade in; despawned hexes slide out and fade.
- `shift_ms` from tunables; ease `TRANS_QUAD, EASE_OUT`.
- `blocked`: a quick 6 px nudge toward the blocker and back (about 90 ms), plus a red rim flash on the blocker.
- Input is locked while playing; one buffered input (#{{S0-6}}) fires on finish.
- Camera: `slide_all` = static; `line_shift` = lerp to `hero_at` (or re-centre).
- Each `HexView` draws itself once through the art painter (#{{S0-8}}) and redraws only when its cell changes.

## Done when
- [ ] 60 fps on a mid-range phone on the deployed build (FPS in the dev panel).
- [ ] Spamming swipes never desyncs view and board (dev check: after each turn, every `HexView` position == `Hex.to_pixel(cell pos)`).
- [ ] Checked at 390×844 touch and on desktop.

## Data or code?
- [x] Needs code

=== S0-8 | S0 Art: code-art hex tile painter (terrain placeholders in the mockup style) | art,P0 | S0 · Movement prototype
**Priority:** P0 · **Size:** L · **Depends on:** #{{S0-1}}, #{{F5}}

## Goal
`HexPainter` draws each terrain hex in code, close to the **simple stage mockups**: dark bevelled hex, a dense doodled interior (forest tufts, rocks, a mountain peak, rippled water), and a thin dark gap between hexes. No image files.

## Why
Placeholders that already match the target mood make playtests honest: people judge the game, not grey boxes. Code art can be swapped for painted art later through the `file` field in `art/art.json` (#{{R-6}}).

## Do
- `src/art/hex_painter.gd` with static `draw_tile(ci: CanvasItem, size, row, seed)`. A row comes from `art/art.json` (palette + params); **no colours in code** (CLAUDE.md art rule).
- Layers, back to front:
  1. Drop edge: a polygon at 1.04× size, near-black (gives the "chunky board-game tile" depth).
  2. Bevel ring: a polygon at 1.0×, darker than the face; top-left edge lighter, bottom-right darker (two half-polylines).
  3. Face: a polygon at 0.86×, base colour, plus a subtle radial darken (a `GradientTexture2D` radial, drawn with `draw_texture_rect`).
  4. Detail doodles, seeded by `cell.uid` so a hex looks the same as it slides: `forest` = 8–12 small triangle trees in 2 tones; `rock` = 4–6 rounded boulders (`draw_circle` + highlight); `mountain` = 1 big triangle + a white cap polygon; `water` = 3–4 wavy polylines; `floor` = cracks (2–3 jittered polylines).
  5. Rim: an anti-aliased polyline, 1.5 px, dark at 50% alpha.
- One `HexView` = one `Node2D` that calls the painter in `_draw()`.
- Performance: 37–61 hexes × about 20 draw calls is fine; if it isn't, bake each hex once into a `SubViewport` texture (only if profiling says so).

## Done when
- [ ] A side-by-side screenshot of a radius-3 board next to the `stage0_movement` mockup is posted in this issue and reads as "same family".
- [ ] Every terrain row is distinguishable in **greyscale** (shape, not just colour).
- [ ] Changing a colour in `art/art.json` changes the tile with no code edit.
- [ ] Checked at 390×844 (hex width ≥ 48 px).

## Data or code?
- [x] Needs code (painter). New terrains after this are art rows only.

## Example
```json
// art/art.json (excerpt)
{
  "palette": { "bg": "#0b0d0a", "gap": "#050604" },
  "rows": [
    { "id": "terrain_forest", "painter": "hex_tile",
      "palette": { "face": "#2f3a1c", "detail": "#5b7a2a", "detail2": "#3f5520", "bevel": "#1b2112", "edge": "#070905" },
      "params": { "doodle": "trees", "count": 10 } },
    { "id": "terrain_mountain", "painter": "hex_tile",
      "palette": { "face": "#262a30", "detail": "#4a4f58", "detail2": "#e8ecef", "bevel": "#16181c", "edge": "#060708" },
      "params": { "doodle": "peak", "count": 1 } }
  ]
}
```
```gdscript
# src/art/hex_painter.gd (core)
class_name HexPainter
extends RefCounted

static func corners(size: float, pointy := true) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 6:
		var a := deg_to_rad(60.0 * i - (30.0 if pointy else 0.0))
		pts.append(Vector2(cos(a), sin(a)) * size)
	return pts

static func draw_tile(ci: CanvasItem, size: float, row: Dictionary, seed: int) -> void:
	var p: Dictionary = row.palette
	ci.draw_colored_polygon(corners(size * 1.04), Color(p.edge))
	ci.draw_colored_polygon(corners(size), Color(p.bevel))
	ci.draw_colored_polygon(corners(size * 0.86), Color(p.face))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	match String(row.params.doodle):
		"trees":
			for i in int(row.params.count):
				var at := Vector2(rng.randf_range(-0.55, 0.55), rng.randf_range(-0.5, 0.5)) * size
				var h := size * rng.randf_range(0.10, 0.16)
				var c := Color(p.detail if i % 2 == 0 else p.detail2)
				ci.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -h), at + Vector2(h * 0.6, h * 0.45), at + Vector2(-h * 0.6, h * 0.45)]), c)
		"peak":
			var s := size * 0.55
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(s * 0.9, s * 0.6), Vector2(-s * 0.9, s * 0.6)]), Color(p.detail))
			ci.draw_colored_polygon(PackedVector2Array([Vector2(0, -s), Vector2(s * 0.3, -s * 0.45), Vector2(-s * 0.3, -s * 0.45)]), Color(p.detail2))
	var rim := corners(size * 0.86)
	rim.append(rim[0])
	ci.draw_polyline(rim, Color(0, 0, 0, 0.5), 1.5, true)
```

## Reference (the target is the simple boards, not the hi-fi render)
![board closeup]({{IMG}}ui/board_closeup.jpg)

=== S0-9 | S0 Art: code-art hero token + centre lock ring | art,P1 | S0 · Movement prototype
**Priority:** P1 · **Size:** M · **Depends on:** #{{S0-8}}

## Goal
A readable hero token drawn in code: a hooded figure silhouette on a glowing cyan ring, sitting on its hex, recognisable at 48 px.

## Why
The player must always find themselves in under 0.5 s. The mockups use a cyan ring + dark cloaked figure, and that contrast is the readability trick.

## Do
- `src/art/token_painter.gd` → `draw_hero(ci, size, row)`:
  - Ground shadow: a flattened ellipse (scaled `draw_circle` via `draw_set_transform`), black at 50%.
  - Ring: 2 concentric anti-aliased arcs in `hero_ring`, plus a fake glow (3 wider arcs at decreasing alpha, **or** a radial `GradientTexture2D` with an additive `CanvasItemMaterial`; WorldEnvironment glow isn't available on Compatibility/web).
  - Figure: a hood/cloak polygon (about 9 points), a face shadow, a blade line with a light edge.
- Idle: a slow 1.5 px bob (sin), and a ring pulse every 2 s; respect the reduced-motion setting once it exists (#{{M-5}}).
- Centre lock (slide_all): a faint gold hex outline under the hero ("centre hero indicator" in the mockups).
- Palette from `art/art.json` row `hero_bladebound`.

## Done when
- [ ] Visible at a glance on every terrain, including dark rock and forest (screenshot grid in this issue).
- [ ] Checked at 390×844 and on desktop.

## Data or code?
- [x] Needs code (painter); colours are data

## Reference
![stage 0 mockup]({{IMG}}stages/stage0_movement.jpg)

=== S0-10 | S0 Art: dungeon backdrop + gold-trim UI theme (code-built) | art,ui,P1 | S0 · Movement prototype
**Priority:** P1 · **Size:** M · **Depends on:** #{{F4}}, #{{F5}}

## Goal
A dark dungeon-stone backdrop with a vignette, and a Godot `Theme` built at boot from `art/art.json`, so every panel and button has the mockups' dark panel + thin gold border + small-caps serif look.

## Why
Every HUD issue in every stage uses the theme, so build it once. Building it from data means a palette tweak never touches scenes.

## Do
- Backdrop: a full-screen `ColorRect` with a `canvas_item` shader: two-octave value noise for stone texture + a radial vignette. Colours are shader uniforms filled from the palette. Keep it cheap (no loops > 4) for phones.
- `src/art/theme_builder.gd` → returns a `Theme`:
  - `Panel`/`PanelContainer`: `StyleBoxFlat` bg `ui_panel` (about 90% alpha), border 1–2 px `ui_gold`, corner radius 4, shadow 6 px.
  - `Button`: normal/hover/pressed/disabled boxes; the pressed state darkens and sinks 1 px; disabled uses 40% gold + a lock icon (from #{{S2-6}}'s icon painter).
  - Header font: **Cinzel** (OFL; commit `assets/fonts/Cinzel*.ttf` + `OFL.txt`); body: Godot default or **Alegreya Sans** (OFL). Font ids live in `art/art.json` too.
  - Sizes: body 15 px, headers 18 px in portrait. **No text under 12 px** (mobile rule).
- A "section header" helper: small-caps gold text with thin rules either side (as in "USER DESIGN DECISIONS" in the mockups).

## Done when
- [ ] One test screen shows panel, button (4 states), header and body text; the screenshot is posted here.
- [ ] Text is readable at 390×844 on a real phone.

## Data or code?
- [x] Needs code (builder + shader); every colour and font is data

## Reference
![character panel]({{IMG}}ui/character_panel.jpg)
![threat panel]({{IMG}}ui/threat_panel.jpg)

=== S0-11 | S0 UI: Stage 0 HUD (portrait + landscape) | ui,P1 | S0 · Movement prototype
**Priority:** P1 · **Size:** M · **Depends on:** #{{S0-10}}, #{{S0-6}}, #{{F4}}

## Goal
The minimum HUD that frames the movement prototype: hero card (name, HP, energy stub), stage label, a "how it works" one-liner, the direction pad, and a **locked** Hold/Attack button.

## Why
A playtester needs to see where they are and what the controls are. Everything else waits for its stage.

## Do
- Portrait: top bar = hero mini-card (portrait circle placeholder + name + HP bar) · threat (stub `0`) · menu ☰. Event strip = "Swipe to shift the dungeon. You stay in the centre." Action bar = locked Hold/Attack + optional pad (#{{S0-6}}).
- Landscape: left column = hero card + run progress + relics (locked, 3 slots); centre = board; bottom = pad + locked Hold/Attack; right = empty "Inventory" placeholder.
- Hero portrait placeholder: code-drawn (circle bg + the same hooded silhouette as #{{S0-9}}, larger).
- All values bind to `Board`/run state through signals; no polling every frame.

## Done when
- [ ] Matches the Stage 0 mockup's information (not its exact layout) in both orientations.
- [ ] Thumb reach: the Hold/Attack and pad centres sit in the bottom 40% of the screen in portrait.
- [ ] Checked at 390×844 touch and on desktop.

## Data or code?
- [x] Needs code

## Reference
![stage 0]({{IMG}}stages/stage0_movement.jpg)
![hold attack locked]({{IMG}}ui/s0_hold_attack_locked.jpg)

=== S0-12 | PLAYTEST + DECISION: movement model, directions, input sense, board size | decision,playtest,P0 | S0 · Movement prototype
**Priority:** P0 (**gate**: Stage 1 doesn't start until this closes) · **Size:** S dev / about 1 h of Dan's time · **Depends on:** #{{S0-4}}, #{{S0-5}}, #{{S0-6}}, #{{S0-7}}, #{{S0-8}}

## Goal
Pick, by playing, the movement rules everything else builds on, and log them in `specs/decisions.md`.

## Why
This is the **kill-if** test for the whole game: *"If neither model is fun to shift around for 5 minutes with no enemies or loot, stop or rethink."*

## Do
Play the deployed build on a phone (and briefly on desktop) using the dev panel toggles. Spend about 5 minutes on each cell of the matrix that matters:

| Variable | Options | Watch for |
|---|---|---|
| `movement_model` | `slide_all` / `line_shift` | Do I feel I'm *exploring* or *rearranging*? Can I predict the result? |
| `input_sense` | `walk` / `push` | Do I ever swipe the "wrong" way after 2 minutes? |
| `directions` | 6 / 4 (zig-zag) | Mis-swipes per minute; does 4-dir "up" feel crooked? |
| `board_radius` | 2 / 3 / 4 | Hex width on the phone vs. room to plan |
| `hex_orientation` | pointy / flat | Which reads better as rows/columns on portrait? |

Record for each: fun (1–5), predictability (1–5), mis-inputs per minute (the dev panel counts reversals).

## Done when
- [ ] The results table is posted as a comment.
- [ ] Decision appended to `specs/decisions.md`; losing variants are **left in as tunables** if cheap, else deleted in a follow-up.
- [ ] The Epic's kill-if is checked or rewritten.

## Data or code?
- [x] Decision (Dan)
